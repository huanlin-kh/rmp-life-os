import Foundation
import SwiftData

@ModelActor
actor PlanningSwiftDataRepository: PlanningAggregateRepository {
  typealias SaveFailureHook = @Sendable () throws -> Void

  private var saveFailureHook: SaveFailureHook = {}

  func setSaveFailureHook(_ hook: @escaping SaveFailureHook) {
    saveFailureHook = hook
  }

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    do {
      var receipt: PlanningCommitReceipt?
      try modelContext.transaction {
        try validateSingleMainline(request.aggregate)
        let storedRecords = try validatedStoredRecords(goalId: request.aggregate.id)
        let storedVersion = storedRecords?.root.aggregateVersion ?? 0
        let storedFingerprint = try storedRecords.map(PlanningSwiftDataCodec.fingerprint)
        let storedHead = try storedFingerprint.map {
          PlanningPersistenceHead(
            storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion,
            goalId: request.aggregate.id,
            aggregateVersion: storedVersion,
            commitDirectory: try PlanningPersistenceEncoding.commitDirectory(for: storedVersion),
            commitHash: $0)
        }
        let encodedAggregate = try PlanningPersistenceEncoding.encodeAggregate(request.aggregate)
        let eventDelta = request.aggregate.events.filter {
          eventAggregateVersion($0).map { $0 > storedVersion } ?? false
        }
        let encodedEventDelta =
          eventDelta.isEmpty ? Data() : try PlanningPersistenceEncoding.encodeEventDelta(eventDelta)
        _ = try PlanningPersistenceEngine.makeCommitPlan(
          request: request,
          storedHead: storedHead,
          encodedAggregate: encodedAggregate,
          encodedEventDelta: encodedEventDelta)

        let incoming = try PlanningSwiftDataCodec.encode(request.aggregate, migrationId: nil)
        guard try PlanningSwiftDataCodec.decode(incoming) == request.aggregate else {
          throw repositoryError(.integrityMismatch, goalId: request.aggregate.id)
        }
        let fingerprint = try PlanningSwiftDataCodec.fingerprint(incoming)
        let immutable = try immutablePreflight(incoming, goalId: request.aggregate.id)

        if let storedRecords { deleteCurrentRows(storedRecords) }
        insertCurrentRows(incoming)
        for record in immutable.roadmapVersionsToInsert { modelContext.insert(record) }
        for record in immutable.eventsToInsert { modelContext.insert(record) }
        try saveFailureHook()
        try modelContext.save()

        // SwiftData receipts use the canonical persisted RecordSet fingerprint. The frozen
        // FileRepository layout commit hash remains an Engine validation detail, not adapter state.
        receipt = PlanningCommitReceipt(
          goalId: request.aggregate.id,
          storedVersion: request.aggregate.aggregateVersion,
          commitHash: fingerprint,
          committedAt: request.savedAt,
          warnings: [])
      }
      guard let receipt else { throw repositoryError(.ioOperationFailed, goalId: request.aggregate.id) }
      return receipt
    } catch let error as PlanningPersistenceError {
      modelContext.rollback()
      throw error
    } catch is PlanningSwiftDataCodecError {
      modelContext.rollback()
      throw repositoryError(.aggregateInvalid, goalId: request.aggregate.id)
    } catch is PlanningSwiftDataImmutableCollisionError {
      modelContext.rollback()
      throw repositoryError(.integrityMismatch, goalId: request.aggregate.id)
    } catch {
      modelContext.rollback()
      throw repositoryError(.ioOperationFailed, goalId: request.aggregate.id)
    }
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    do {
      guard let records = try recordSet(goalId: goalId) else {
        throw repositoryError(.goalNotFound, goalId: goalId)
      }
      return PlanningLoadResult(
        aggregate: try PlanningSwiftDataCodec.decode(records),
        source: .primary,
        recoveredFromVersion: nil,
        warnings: [])
    } catch let error as PlanningPersistenceError {
      throw error
    } catch {
      throw repositoryError(.storeCorrupted, goalId: goalId)
    }
  }

  func list() async throws -> [PlanningGoalSummary] {
    do {
      let goals = try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>())
      var summaries: [PlanningGoalSummary] = []
      summaries.reserveCapacity(goals.count)
      for goal in goals {
        guard let records = try recordSet(goalId: goal.id) else {
          throw repositoryError(.storeCorrupted, goalId: goal.id)
        }
        let aggregate = try PlanningSwiftDataCodec.decode(records)
        summaries.append(
          PlanningGoalSummary(
            goalId: aggregate.id,
            aggregateVersion: aggregate.aggregateVersion,
            normalizedText: aggregate.goal.normalizedText,
            goalStatus: aggregate.goal.status,
            updatedAt: aggregate.goal.updatedAt))
      }
      return summaries.sorted { codepointLess($0.goalId, $1.goalId) }
    } catch let error as PlanningPersistenceError {
      throw error
    } catch {
      throw repositoryError(.storeCorrupted)
    }
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    throw repositoryError(.storeCorrupted, goalId: goalId)
  }

  private func recordSet(goalId: String) throws -> PlanningSwiftDataRecordSet? {
    let goals = try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>()).filter {
      $0.id == goalId
    }
    guard goals.count <= 1 else { throw repositoryError(.storeCorrupted, goalId: goalId) }
    guard let goal = goals.first else { return nil }

    let roadmapVersions = try modelContext.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())
      .filter { $0.goalId == goalId }
    let roadmaps = try modelContext.fetch(FetchDescriptor<PlanningRoadmapRecord>()).filter {
      $0.goalId == goalId
    }
    let roadmapIDs = Set(roadmaps.map(\.id))
    let stages = try modelContext.fetch(FetchDescriptor<PlanningStageRecord>()).filter {
      roadmapIDs.contains($0.roadmapId)
    }
    let quests = try modelContext.fetch(FetchDescriptor<PlanningQuestRecord>()).filter {
      $0.goalId == goalId
    }
    let questIDs = Set(quests.map(\.id))
    let milestones = try modelContext.fetch(FetchDescriptor<PlanningMilestoneRecord>()).filter {
      questIDs.contains($0.questId)
    }
    let milestoneIDs = Set(milestones.map(\.id))
    let steps = try modelContext.fetch(FetchDescriptor<PlanningStepRecord>()).filter {
      milestoneIDs.contains($0.milestoneId)
    }
    let stepIDs = Set(steps.map(\.id))
    let positioning = try modelContext.fetch(FetchDescriptor<PlanningPositioningSessionRecord>())
      .filter { $0.goalId == goalId }
    let ai = try modelContext.fetch(FetchDescriptor<PlanningAIGenerationRecord>()).filter {
      $0.goalId == goalId
    }
    let events = try modelContext.fetch(FetchDescriptor<PlanningEventRecord>()).filter {
      $0.aggregateId == goalId
    }
    let corrections = try modelContext.fetch(FetchDescriptor<PlanningUserCorrectionRecord>())
      .filter { $0.goalId == goalId }
    let links = try modelContext.fetch(FetchDescriptor<PlanningTodayActionLinkRecord>()).filter {
      stepIDs.contains($0.stepId)
    }
    let root = try JSONDecoder().decode(
      PlanningSwiftDataGoalPayloadEnvelope.self, from: goal.payload
    ).root

    return PlanningSwiftDataRecordSet(
      root: root,
      goal: goal,
      roadmapVersions: roadmapVersions,
      roadmaps: roadmaps,
      stages: stages,
      quests: quests,
      milestones: milestones,
      steps: steps,
      positioningSessions: positioning,
      aiGenerations: ai,
      events: events,
      userCorrections: corrections,
      todayActionLinks: links,
      migrations: [])
  }

  private func validatedStoredRecords(goalId: String) throws -> PlanningSwiftDataRecordSet? {
    do {
      guard let records = try recordSet(goalId: goalId) else { return nil }
      _ = try PlanningSwiftDataCodec.fingerprint(records)
      _ = try PlanningSwiftDataCodec.decode(records)
      return records
    } catch {
      throw repositoryError(.storeCorrupted, goalId: goalId)
    }
  }

  private func immutablePreflight(
    _ incoming: PlanningSwiftDataRecordSet,
    goalId: String
  ) throws -> (
    roadmapVersionsToInsert: [PlanningRoadmapVersionRecord],
    eventsToInsert: [PlanningEventRecord]
  ) {
    let storedVersions = try modelContext.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())
    let storedEvents = try modelContext.fetch(FetchDescriptor<PlanningEventRecord>())
    guard Set(storedVersions.map(\.id)).count == storedVersions.count,
      Set(storedEvents.map(\.id)).count == storedEvents.count
    else { throw repositoryError(.storeCorrupted, goalId: goalId) }
    let versionByID = Dictionary(uniqueKeysWithValues: storedVersions.map { ($0.id, $0) })
    let eventByID = Dictionary(uniqueKeysWithValues: storedEvents.map { ($0.id, $0) })
    let incomingVersionByID = Dictionary(
      uniqueKeysWithValues: incoming.roadmapVersions.map { ($0.id, $0) })
    let incomingDomainEventByID = Dictionary(
      uniqueKeysWithValues: incoming.events.filter { !PlanningSwiftDataCodec.isCheckpoint($0) }
        .map { ($0.id, $0) })
    var versionsToInsert: [PlanningRoadmapVersionRecord] = []
    var eventsToInsert: [PlanningEventRecord] = []

    for stored in storedVersions where stored.goalId == goalId {
      guard let candidate = incomingVersionByID[stored.id], roadmapVersionEqual(stored, candidate)
      else { throw PlanningSwiftDataImmutableCollisionError.roadmapVersionID(stored.id) }
    }
    for stored in storedEvents
    where stored.aggregateId == goalId && !PlanningSwiftDataCodec.isCheckpoint(stored) {
      guard let candidate = incomingDomainEventByID[stored.id], eventEqual(stored, candidate)
      else { throw PlanningSwiftDataImmutableCollisionError.eventID(stored.id) }
    }

    for record in incoming.roadmapVersions {
      if let stored = versionByID[record.id] {
        guard roadmapVersionEqual(stored, record) else {
          throw PlanningSwiftDataImmutableCollisionError.roadmapVersionID(record.id)
        }
      } else {
        versionsToInsert.append(record)
      }
    }
    for record in incoming.events {
      if let stored = eventByID[record.id] {
        guard eventEqual(stored, record) else {
          throw PlanningSwiftDataImmutableCollisionError.eventID(record.id)
        }
      } else {
        eventsToInsert.append(record)
      }
    }
    return (versionsToInsert, eventsToInsert)
  }

  private func validateSingleMainline(_ aggregate: PlanningContractAggregate) throws {
    guard aggregate.goal.status != .completed else { return }
    let goals = try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>())
    guard !goals.contains(where: {
      $0.id != aggregate.id && $0.status != PlanningGoalStatus.completed.rawValue
    }) else {
      throw repositoryError(.aggregateInvalid, goalId: aggregate.id)
    }
  }

  private func deleteCurrentRows(_ records: PlanningSwiftDataRecordSet) {
    modelContext.delete(records.goal)
    for record in records.roadmaps { modelContext.delete(record) }
    for record in records.stages { modelContext.delete(record) }
    for record in records.quests { modelContext.delete(record) }
    for record in records.milestones { modelContext.delete(record) }
    for record in records.steps { modelContext.delete(record) }
    for record in records.positioningSessions { modelContext.delete(record) }
    for record in records.aiGenerations { modelContext.delete(record) }
    for record in records.userCorrections { modelContext.delete(record) }
    for record in records.todayActionLinks { modelContext.delete(record) }
  }

  private func insertCurrentRows(_ records: PlanningSwiftDataRecordSet) {
    modelContext.insert(records.goal)
    for record in records.roadmaps { modelContext.insert(record) }
    for record in records.stages { modelContext.insert(record) }
    for record in records.quests { modelContext.insert(record) }
    for record in records.milestones { modelContext.insert(record) }
    for record in records.steps { modelContext.insert(record) }
    for record in records.positioningSessions { modelContext.insert(record) }
    for record in records.aiGenerations { modelContext.insert(record) }
    for record in records.userCorrections { modelContext.insert(record) }
    for record in records.todayActionLinks { modelContext.insert(record) }
  }

  private func roadmapVersionEqual(
    _ lhs: PlanningRoadmapVersionRecord,
    _ rhs: PlanningRoadmapVersionRecord
  ) -> Bool {
    commonEqual(lhs, rhs) && lhs.goalId == rhs.goalId && lhs.roadmapId == rhs.roadmapId
      && lhs.parentVersionId == rhs.parentVersionId && lhs.payload == rhs.payload
  }

  private func eventEqual(_ lhs: PlanningEventRecord, _ rhs: PlanningEventRecord) -> Bool {
    commonEqual(lhs, rhs) && lhs.aggregateId == rhs.aggregateId
      && lhs.aggregateVersion == rhs.aggregateVersion && lhs.commandId == rhs.commandId
      && lhs.entityId == rhs.entityId && lhs.payload == rhs.payload
  }

  private func commonEqual(
    _ lhs: any PlanningSwiftDataRecordMetadata,
    _ rhs: any PlanningSwiftDataRecordMetadata
  ) -> Bool {
    lhs.id == rhs.id && lhs.schemaVersion == rhs.schemaVersion
      && lhs.entityVersion == rhs.entityVersion && lhs.createdAt == rhs.createdAt
      && lhs.updatedAt == rhs.updatedAt && lhs.migrationId == rhs.migrationId
  }

  private func eventAggregateVersion(_ value: PlanningJSONValue) -> Int? {
    guard case .object(let object) = value, case .number(let raw)? = object["aggregateVersion"],
      raw.isFinite, raw.rounded() == raw
    else { return nil }
    return Int(raw)
  }

  private func codepointLess(_ lhs: String, _ rhs: String) -> Bool {
    lhs.unicodeScalars.lexicographicallyPrecedes(rhs.unicodeScalars)
  }

  private func repositoryError(
    _ code: PlanningPersistenceErrorCode,
    goalId: String? = nil
  ) -> PlanningPersistenceError {
    PlanningPersistenceError(
      code: code,
      context: goalId.map {
        PlanningPersistenceSafeContext(
          goalId: $0.isEmpty ? nil : $0,
          artifactId: nil,
          expectedVersion: nil,
          actualVersion: nil,
          recoveredFromVersion: nil)
      })
  }
}
