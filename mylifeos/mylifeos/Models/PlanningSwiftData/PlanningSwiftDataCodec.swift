import CryptoKit
import Foundation

nonisolated struct PlanningSwiftDataAggregateRootMetadata: Codable, Equatable, Sendable {
  let id: String
  let schemaVersion: String
  let aggregateVersion: Int
  let processedCommandIds: [String]
  let roadmapVersionIds: [String]?

  init(
    id: String,
    schemaVersion: String,
    aggregateVersion: Int,
    processedCommandIds: [String],
    roadmapVersionIds: [String]? = nil
  ) {
    self.id = id
    self.schemaVersion = schemaVersion
    self.aggregateVersion = aggregateVersion
    self.processedCommandIds = processedCommandIds
    self.roadmapVersionIds = roadmapVersionIds
  }
}

nonisolated struct PlanningSwiftDataGoalPayloadEnvelope: Codable, Equatable, Sendable {
  let goal: PlanningContractGoal
  let root: PlanningSwiftDataAggregateRootMetadata
}

nonisolated struct PlanningSwiftDataCheckpointEnvelope: Codable, Equatable, Sendable {
  let marker: String
  let nonAuthoritative: Bool
  let aggregateVersion: Int
  let recordFingerprint: String
  let aggregateCheckpoint: Data
}

nonisolated struct PlanningSwiftDataCheckpointContents: Equatable, Sendable {
  let aggregate: PlanningContractAggregate
  let recordFingerprint: String
}

nonisolated enum PlanningSwiftDataRecordKind: String, CaseIterable, Sendable {
  case goal, roadmapVersion, roadmap, stage, quest, milestone, step, positioning
  case aiGeneration, event, userCorrection, todayActionLink, migration
}

nonisolated struct PlanningSwiftDataRecordSet {
  var root: PlanningSwiftDataAggregateRootMetadata
  var goal: PlanningGoalRecord
  var roadmapVersions: [PlanningRoadmapVersionRecord]
  var roadmaps: [PlanningRoadmapRecord]
  var stages: [PlanningStageRecord]
  var quests: [PlanningQuestRecord]
  var milestones: [PlanningMilestoneRecord]
  var steps: [PlanningStepRecord]
  var positioningSessions: [PlanningPositioningSessionRecord]
  var aiGenerations: [PlanningAIGenerationRecord]
  var events: [PlanningEventRecord]
  var userCorrections: [PlanningUserCorrectionRecord]
  var todayActionLinks: [PlanningTodayActionLinkRecord]
  var migrations: [PlanningMigrationRecord]

  var mappedRecordKindCount: Int { PlanningSwiftDataRecordKind.allCases.count }
  var checkpointCount: Int { events.filter { PlanningSwiftDataCodec.isCheckpoint($0) }.count }

  mutating func reversePhysicalOrder() {
    roadmapVersions.reverse()
    roadmaps.reverse()
    stages.reverse()
    quests.reverse()
    milestones.reverse()
    steps.reverse()
    positioningSessions.reverse()
    aiGenerations.reverse()
    events.reverse()
    userCorrections.reverse()
    todayActionLinks.reverse()
    migrations.reverse()
  }
}

nonisolated enum PlanningSwiftDataCodecError: Error, Equatable {
  case invalidAggregate
  case duplicateID
  case danglingReference
  case invalidOrder
  case indexedPayloadMismatch
  case missingCheckpoint
  case checkpointMismatch
}

nonisolated enum PlanningSwiftDataCodec {
  private static let checkpointMarker = "planning.aggregate.checkpoint.v1"
  private static let checkpointCommandID = "__planning_checkpoint__"
  private static let checkpointSchemaVersion = "planning.adapter.checkpoint.v1"
  private static var encoder: JSONEncoder {
    let value = JSONEncoder()
    value.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return value
  }

  private static var decoder: JSONDecoder { JSONDecoder() }

  static func encode(_ aggregate: PlanningContractAggregate, migrationId: String?) throws
    -> PlanningSwiftDataRecordSet
  {
    try validateAggregateBoundary(aggregate)
    let root = PlanningSwiftDataAggregateRootMetadata(
      id: aggregate.id,
      schemaVersion: aggregate.schemaVersion,
      aggregateVersion: aggregate.aggregateVersion,
      processedCommandIds: aggregate.processedCommandIds,
      roadmapVersionIds: aggregate.roadmapVersions.map(\.id).sorted()
    )
    func metadata(
      _ id: String, _ schema: String, _ version: Int, _ created: String, _ updated: String
    ) -> PlanningSwiftDataRecordMetadataValues {
      _ = id
      return .init(
        schemaVersion: schema, entityVersion: version, createdAt: created, updatedAt: updated,
        migrationId: migrationId)
    }
    let goal = try PlanningGoalRecord(
      id: aggregate.goal.id,
      metadata: metadata(
        aggregate.goal.id, aggregate.goal.schemaVersion, aggregate.goal.entityVersion,
        aggregate.goal.createdAt, aggregate.goal.updatedAt),
      aggregateVersion: aggregate.aggregateVersion, status: aggregate.goal.status.rawValue,
      activeRoadmapVersionId: aggregate.goal.activeRoadmapVersionId,
      payload: try encodeValue(
        PlanningSwiftDataGoalPayloadEnvelope(goal: aggregate.goal, root: root))
    )
    let roadmapVersions = try aggregate.roadmapVersions.map { value in
      try PlanningRoadmapVersionRecord(
        id: value.id,
        metadata: metadata(
          value.id, value.schemaVersion, value.entityVersion, value.createdAt, value.updatedAt),
        goalId: value.goalId, roadmapId: value.roadmapId, parentVersionId: value.parentVersionId,
        payload: encodeValue(value))
    }
    let roadmaps = try aggregate.roadmaps.map { value in
      try PlanningRoadmapRecord(
        id: value.id,
        metadata: metadata(
          value.id, value.schemaVersion, value.entityVersion, value.createdAt, value.updatedAt),
        goalId: value.goalId, versionId: value.versionId, activeStageId: value.activeStageId,
        loopFromStageId: value.loop?.fromStageId, loopToStageId: value.loop?.toStageId,
        trackStageIds: value.tracks.flatMap(\.stageIds), status: value.status.rawValue,
        payload: encodeValue(value))
    }
    let stages = try aggregate.stages.map { value in
      try PlanningStageRecord(
        id: value.id,
        metadata: metadata(
          value.id, value.schemaVersion, value.entityVersion, value.createdAt, value.updatedAt),
        roadmapId: value.roadmapId, dependencyIds: value.dependencyIds,
        parallelStageIds: value.parallelStageIds, order: value.order, status: value.status.rawValue,
        payload: encodeValue(value))
    }
    let quests = try aggregate.quests.map { value in
      try PlanningQuestRecord(
        id: value.id,
        metadata: metadata(
          value.id, value.schemaVersion, value.entityVersion, value.createdAt, value.updatedAt),
        goalId: value.goalId, roadmapVersionId: value.roadmapVersionId, stageId: value.stageId,
        generationId: value.generationId, status: value.status.rawValue, payload: encodeValue(value)
      )
    }
    let milestones = try aggregate.milestones.map { value in
      try PlanningMilestoneRecord(
        id: value.id,
        metadata: metadata(
          value.id, value.schemaVersion, value.entityVersion, value.createdAt, value.updatedAt),
        questId: value.questId, dependencyIds: value.dependencyIds,
        generationId: value.generationId, order: value.order, status: value.status.rawValue,
        payload: encodeValue(value))
    }
    let steps = try aggregate.steps.map { value in
      try PlanningStepRecord(
        id: value.id,
        metadata: metadata(
          value.id, value.schemaVersion, value.entityVersion, value.createdAt, value.updatedAt),
        milestoneId: value.milestoneId, generationId: value.generationId, order: value.order,
        status: value.status.rawValue, payload: encodeValue(value))
    }
    let positioning = try aggregate.positioningSessions.map { value in
      try PlanningPositioningSessionRecord(
        id: value.id,
        metadata: metadata(
          value.id, value.schemaVersion, value.entityVersion, value.createdAt, value.updatedAt),
        goalId: value.goalId, roadmapVersionId: value.roadmapVersionId,
        primarySelectionStageId: value.primarySelectionStageId,
        answerQuestionIds: value.answers.map(\.questionId),
        answerOptionIds: value.answers.map(\.optionId), completedStageIds: value.completedStageIds,
        currentStageId: value.currentStageId, upcomingStageIds: value.upcomingStageIds,
        status: value.status.rawValue, payload: encodeValue(value))
    }
    let ai = try aggregate.aiGenerations.map { try makeAI($0, migrationId: migrationId) }
    let events = try aggregate.events.map { try makeEvent($0, migrationId: migrationId) }
    let corrections = try aggregate.userCorrections.map {
      try makeCorrection($0, migrationId: migrationId)
    }
    let links = try aggregate.todayActionLinks.map { try makeLink($0, migrationId: migrationId) }
    var set = PlanningSwiftDataRecordSet(
      root: root,
      goal: goal, roadmapVersions: roadmapVersions, roadmaps: roadmaps, stages: stages,
      quests: quests,
      milestones: milestones, steps: steps, positioningSessions: positioning, aiGenerations: ai,
      events: events, userCorrections: corrections, todayActionLinks: links, migrations: []
    )
    let recordFingerprint = try fingerprint(set)
    let envelope = PlanningSwiftDataCheckpointEnvelope(
      marker: checkpointMarker, nonAuthoritative: true,
      aggregateVersion: aggregate.aggregateVersion,
      recordFingerprint: recordFingerprint,
      aggregateCheckpoint: try canonicalAggregateData(aggregate)
    )
    let checkpointIDBase = "checkpoint:\(aggregate.id):\(aggregate.aggregateVersion)"
    let sourceIDs = Set(
      [aggregate.goal.id] + aggregate.roadmapVersions.map(\.id) + aggregate.roadmaps.map(\.id)
        + aggregate.stages.map(\.id) + aggregate.quests.map(\.id) + aggregate.milestones.map(\.id)
        + aggregate.steps.map(\.id) + aggregate.positioningSessions.map(\.id)
        + dynamicIDs(
          aggregate.aiGenerations + aggregate.events + aggregate.userCorrections
            + aggregate.todayActionLinks))
    var checkpointID = checkpointIDBase
    var checkpointIDSuffix = 1
    while sourceIDs.contains(checkpointID) {
      checkpointID = "\(checkpointIDBase):\(checkpointIDSuffix)"
      checkpointIDSuffix += 1
    }
    let checkpoint = try PlanningEventRecord(
      id: checkpointID,
      metadata: .init(
        schemaVersion: checkpointSchemaVersion, entityVersion: 1,
        createdAt: aggregate.goal.updatedAt, updatedAt: aggregate.goal.updatedAt,
        migrationId: migrationId),
      aggregateId: aggregate.id, aggregateVersion: aggregate.aggregateVersion,
      commandId: checkpointCommandID,
      entityId: aggregate.id, payload: encodeValue(envelope)
    )
    set.events.append(checkpoint)
    return set
  }

  static func decode(_ records: PlanningSwiftDataRecordSet) throws -> PlanningContractAggregate {
    try rejectDuplicates(records)
    let allCheckpoints = records.events.filter { isCheckpoint($0) }
    guard !allCheckpoints.isEmpty else { throw PlanningSwiftDataCodecError.missingCheckpoint }
    let checkpoints = allCheckpoints.filter { $0.aggregateVersion == records.root.aggregateVersion }
    guard checkpoints.count == 1,
      checkpoints[0].aggregateId == records.root.id,
      checkpoints[0].entityId == records.root.id,
      let envelope = try? decoder.decode(
        PlanningSwiftDataCheckpointEnvelope.self, from: checkpoints[0].payload),
      envelope.marker == checkpointMarker, envelope.nonAuthoritative,
      envelope.aggregateVersion == records.root.aggregateVersion
    else { throw PlanningSwiftDataCodecError.checkpointMismatch }
    do { try verifyIndexedPayloads(records) } catch let error as PlanningSwiftDataCodecError {
      throw error
    } catch { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    let goalEnvelope: PlanningSwiftDataGoalPayloadEnvelope
    do {
      goalEnvelope = try decoder.decode(
        PlanningSwiftDataGoalPayloadEnvelope.self, from: records.goal.payload)
    } catch { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    guard goalEnvelope.root == records.root else {
      throw PlanningSwiftDataCodecError.indexedPayloadMismatch
    }
    let aggregate = PlanningContractAggregate(
      id: records.root.id, schemaVersion: records.root.schemaVersion,
      aggregateVersion: records.root.aggregateVersion,
      goal: goalEnvelope.goal,
      roadmapVersions: try records.roadmapVersions.map {
        try decoder.decode(PlanningContractRoadmapVersion.self, from: $0.payload)
      }.sorted { $0.id < $1.id },
      roadmaps: try records.roadmaps.map {
        try decoder.decode(PlanningContractRoadmap.self, from: $0.payload)
      }.sorted { $0.id < $1.id },
      stages: try records.stages.map {
        try decoder.decode(PlanningContractStage.self, from: $0.payload)
      }.sorted { stageOrder($0, $1) },
      quests: try records.quests.map {
        try decoder.decode(PlanningContractQuest.self, from: $0.payload)
      }.sorted { $0.id < $1.id },
      milestones: try records.milestones.map {
        try decoder.decode(PlanningContractMilestone.self, from: $0.payload)
      }.sorted { milestoneOrder($0, $1) },
      steps: try records.steps.map {
        try decoder.decode(PlanningContractStep.self, from: $0.payload)
      }.sorted { stepOrder($0, $1) },
      positioningSessions: try records.positioningSessions.map {
        try decoder.decode(PlanningContractPositioningSession.self, from: $0.payload)
      }.sorted { $0.id < $1.id },
      aiGenerations: try records.aiGenerations.map {
        try decoder.decode(PlanningJSONValue.self, from: $0.payload)
      }.sorted { jsonIDOrder($0, $1) },
      userCorrections: try records.userCorrections.map {
        try decoder.decode(PlanningJSONValue.self, from: $0.payload)
      }.sorted { jsonIDOrder($0, $1) },
      events: try records.events.filter { !isCheckpoint($0) }.map {
        try decoder.decode(PlanningJSONValue.self, from: $0.payload)
      }.sorted { jsonIDOrder($0, $1) },
      todayActionLinks: try records.todayActionLinks.map {
        try decoder.decode(PlanningJSONValue.self, from: $0.payload)
      }.sorted { jsonIDOrder($0, $1) },
      processedCommandIds: records.root.processedCommandIds
    )
    try validateAggregateBoundary(aggregate)
    guard try fingerprint(records) == envelope.recordFingerprint,
      let checkpointAggregate = try? decoder.decode(
        PlanningContractAggregate.self, from: envelope.aggregateCheckpoint),
      try canonicalAggregateData(checkpointAggregate) == canonicalAggregateData(aggregate)
    else { throw PlanningSwiftDataCodecError.checkpointMismatch }
    return aggregate
  }

  static func isCheckpoint(_ event: PlanningEventRecord) -> Bool {
    guard isCheckpointRecord(event),
      let envelope = try? decoder.decode(
        PlanningSwiftDataCheckpointEnvelope.self, from: event.payload)
    else { return false }
    return envelope.marker == checkpointMarker && envelope.nonAuthoritative
  }

  static func isCheckpointRecord(_ event: PlanningEventRecord) -> Bool {
    event.schemaVersion == checkpointSchemaVersion && event.commandId == checkpointCommandID
  }

  static func checkpointContents(_ event: PlanningEventRecord) throws
    -> PlanningSwiftDataCheckpointContents
  {
    guard isCheckpointRecord(event),
      let envelope = try? decoder.decode(
        PlanningSwiftDataCheckpointEnvelope.self, from: event.payload),
      envelope.marker == checkpointMarker, envelope.nonAuthoritative,
      envelope.aggregateVersion == event.aggregateVersion,
      let aggregate = try? decoder.decode(
        PlanningContractAggregate.self, from: envelope.aggregateCheckpoint),
      aggregate.id == event.aggregateId, aggregate.id == event.entityId,
      aggregate.aggregateVersion == event.aggregateVersion
    else { throw PlanningSwiftDataCodecError.checkpointMismatch }
    try validateAggregateBoundary(aggregate)
    guard envelope.recordFingerprint.count == 64,
      envelope.recordFingerprint.allSatisfy({ $0.isHexDigit && !$0.isUppercase })
    else {
      throw PlanningSwiftDataCodecError.checkpointMismatch
    }
    return PlanningSwiftDataCheckpointContents(
      aggregate: aggregate, recordFingerprint: envelope.recordFingerprint)
  }

  static func bindCurrentCheckpoint(
    in records: PlanningSwiftDataRecordSet,
    to recordFingerprint: String
  ) throws {
    let checkpoints = records.events.filter {
      isCheckpointRecord($0) && $0.aggregateVersion == records.root.aggregateVersion
    }
    guard checkpoints.count == 1,
      let envelope = try? decoder.decode(
        PlanningSwiftDataCheckpointEnvelope.self, from: checkpoints[0].payload)
    else { throw PlanningSwiftDataCodecError.checkpointMismatch }
    checkpoints[0].payload = try encodeValue(
      PlanningSwiftDataCheckpointEnvelope(
        marker: envelope.marker, nonAuthoritative: envelope.nonAuthoritative,
        aggregateVersion: envelope.aggregateVersion,
        recordFingerprint: recordFingerprint,
        aggregateCheckpoint: envelope.aggregateCheckpoint))
  }

  static func fingerprint(_ records: PlanningSwiftDataRecordSet) throws -> String {
    try rejectDuplicates(records)
    let digest = SHA256.hash(data: try canonicalRecordData(records))
    return digest.map { String(format: "%02x", $0) }.joined()
  }

  static func canonicalRecordData(_ records: PlanningSwiftDataRecordSet) throws -> Data {
    var rows: [CanonicalRow] = []
    func add(_ kind: String, _ values: [any PlanningSwiftDataPayloadRecord]) throws {
      for value in values {
        rows.append(
          .init(
            kind: kind,
            id: value.id,
            schemaVersion: value.schemaVersion,
            entityVersion: value.entityVersion,
            createdAt: value.createdAt,
            updatedAt: value.updatedAt,
            migrationId: value.migrationId,
            indexedColumns: try canonicalColumns(value),
            payload: value.payload.base64EncodedString()
          ))
      }
    }
    try add("goal", [records.goal])
    try add("roadmapVersion", records.roadmapVersions)
    try add("roadmap", records.roadmaps)
    try add("stage", records.stages)
    try add("quest", records.quests)
    try add("milestone", records.milestones)
    try add("step", records.steps)
    try add("positioning", records.positioningSessions)
    try add("ai", records.aiGenerations)
    try add("event", records.events.filter { !isCheckpoint($0) })
    try add("correction", records.userCorrections)
    try add("link", records.todayActionLinks)
    try add("migration", records.migrations)
    rows.sort { ($0.kind, $0.indexedColumns, $0.id) < ($1.kind, $1.indexedColumns, $1.id) }
    return try encoder.encode(CanonicalSet(root: records.root, rows: rows))
  }

  static func canonicalAggregateData(_ aggregate: PlanningContractAggregate) throws -> Data {
    let canonical = PlanningContractAggregate(
      id: aggregate.id,
      schemaVersion: aggregate.schemaVersion,
      aggregateVersion: aggregate.aggregateVersion,
      goal: aggregate.goal,
      roadmapVersions: aggregate.roadmapVersions.sorted { $0.id < $1.id },
      roadmaps: aggregate.roadmaps.sorted { $0.id < $1.id },
      stages: aggregate.stages.sorted { stageOrder($0, $1) },
      quests: aggregate.quests.sorted { $0.id < $1.id },
      milestones: aggregate.milestones.sorted { milestoneOrder($0, $1) },
      steps: aggregate.steps.sorted { stepOrder($0, $1) },
      positioningSessions: aggregate.positioningSessions.sorted { $0.id < $1.id },
      aiGenerations: aggregate.aiGenerations.sorted { jsonIDOrder($0, $1) },
      userCorrections: aggregate.userCorrections.sorted { jsonIDOrder($0, $1) },
      events: aggregate.events.sorted { jsonIDOrder($0, $1) },
      todayActionLinks: aggregate.todayActionLinks.sorted { jsonIDOrder($0, $1) },
      processedCommandIds: aggregate.processedCommandIds.sorted()
    )
    return try encodeValue(canonical)
  }

  static func validateAggregateBoundary(_ aggregate: PlanningContractAggregate) throws {
    guard nonblank(aggregate.id), nonblank(aggregate.schemaVersion),
      aggregate.aggregateVersion >= 1,
      aggregate.id == aggregate.goal.id, aggregate.goal.schemaVersion == aggregate.schemaVersion,
      metadataValid(
        aggregate.goal.id, aggregate.goal.schemaVersion, aggregate.goal.entityVersion,
        aggregate.goal.createdAt, aggregate.goal.updatedAt),
      [
        aggregate.goal.originalText, aggregate.goal.normalizedText,
        aggregate.goal.successDefinition, aggregate.goal.deadline,
      ].allSatisfy({ nonblank($0) }),
      aggregate.processedCommandIds.allSatisfy({ nonblank($0) }),
      Set(aggregate.processedCommandIds).count == aggregate.processedCommandIds.count
    else { throw PlanningSwiftDataCodecError.invalidAggregate }
    let typed: [(String, String, Int, String, String)] =
      aggregate.roadmapVersions.map {
        ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt)
      }
      + aggregate.roadmaps.map {
        ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt)
      }
      + aggregate.stages.map {
        ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt)
      }
      + aggregate.quests.map {
        ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt)
      }
      + aggregate.milestones.map {
        ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt)
      }
      + aggregate.steps.map {
        ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt)
      }
      + aggregate.positioningSessions.map {
        ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt)
      }
    guard
      typed.allSatisfy({
        $0.1 == aggregate.schemaVersion && metadataValid($0.0, $0.1, $0.2, $0.3, $0.4)
      })
    else {
      throw PlanningSwiftDataCodecError.invalidAggregate
    }
    var ids = [aggregate.goal.id] + typed.map(\.0)
    for value in aggregate.aiGenerations + aggregate.userCorrections + aggregate.events
      + aggregate.todayActionLinks
    {
      guard let object = object(value), let id = string(object["id"]),
        let schema = string(object["schemaVersion"]),
        let version = integer(object["entityVersion"]), let created = string(object["createdAt"]),
        let updated = string(object["updatedAt"]),
        schema == aggregate.schemaVersion, metadataValid(id, schema, version, created, updated)
      else { throw PlanningSwiftDataCodecError.invalidAggregate }
      ids.append(id)
    }
    guard Set(ids).count == ids.count else { throw PlanningSwiftDataCodecError.duplicateID }
    let allIDs = Set(ids)
    let roadmapIDs = Set(aggregate.roadmaps.map(\.id))
    let versionIDs = Set(aggregate.roadmapVersions.map(\.id))
    let stageIDs = Set(aggregate.stages.map(\.id))
    let questIDs = Set(aggregate.quests.map(\.id))
    let milestoneIDs = Set(aggregate.milestones.map(\.id))
    let stepIDs = Set(aggregate.steps.map(\.id))
    guard aggregate.goal.activeRoadmapVersionId.map({ versionIDs.contains($0) }) ?? true,
      aggregate.roadmapVersions.allSatisfy({
        $0.goalId == aggregate.id && roadmapIDs.contains($0.roadmapId)
          && ($0.parentVersionId.map({ versionIDs.contains($0) }) ?? true)
      }),
      aggregate.roadmaps.allSatisfy({
        $0.goalId == aggregate.id && versionIDs.contains($0.versionId)
          && ($0.activeStageId.map({ stageIDs.contains($0) }) ?? true)
          && $0.tracks.flatMap(\.stageIds).allSatisfy({ stageIDs.contains($0) })
          && ($0.loop.map({ stageIDs.contains($0.fromStageId) && stageIDs.contains($0.toStageId) })
            ?? true)
      }),
      aggregate.stages.allSatisfy({
        roadmapIDs.contains($0.roadmapId)
          && ($0.dependencyIds + $0.parallelStageIds).allSatisfy({ stageIDs.contains($0) })
      }),
      aggregate.quests.allSatisfy({
        $0.goalId == aggregate.id && versionIDs.contains($0.roadmapVersionId)
          && stageIDs.contains($0.stageId)
      }),
      aggregate.milestones.allSatisfy({
        questIDs.contains($0.questId) && $0.dependencyIds.allSatisfy({ milestoneIDs.contains($0) })
      }),
      aggregate.steps.allSatisfy({ milestoneIDs.contains($0.milestoneId) }),
      aggregate.positioningSessions.allSatisfy({
        $0.goalId == aggregate.id && versionIDs.contains($0.roadmapVersionId)
          && ($0.completedStageIds + $0.upcomingStageIds
            + [$0.primarySelectionStageId, $0.currentStageId].compactMap({ $0 })).allSatisfy({
              stageIDs.contains($0)
            })
      }),
      aggregate.aiGenerations.allSatisfy({ value in
        object(value).map({
          string($0["goalId"]) == aggregate.id
            && (string($0["targetId"]).map({ allIDs.contains($0) }) ?? false)
        }) ?? false
      }),
      aggregate.userCorrections.allSatisfy({ value in
        object(value).map({
          string($0["goalId"]) == aggregate.id
            && (string($0["targetId"]).map({ allIDs.contains($0) }) ?? false)
            && (string($0["resultingVersionId"]).map({ versionIDs.contains($0) }) ?? false)
        }) ?? false
      }),
      aggregate.events.allSatisfy({ value in
        object(value).map({
          string($0["aggregateId"]) == aggregate.id
            && (string($0["entityId"]).map({ allIDs.contains($0) }) ?? false)
            && (integer($0["aggregateVersion"]).map({ $0 >= 1 && $0 <= aggregate.aggregateVersion })
              ?? false)
        }) ?? false
      }),
      aggregate.todayActionLinks.allSatisfy({ value in
        object(value).flatMap { string($0["stepId"]) }.map({ stepIDs.contains($0) }) ?? false
      })
    else { throw PlanningSwiftDataCodecError.danglingReference }
    guard groupedContiguous(aggregate.stages.map { ($0.roadmapId, $0.order) }),
      groupedContiguous(aggregate.milestones.map { ($0.questId, $0.order) }),
      groupedContiguous(aggregate.steps.map { ($0.milestoneId, $0.order) })
    else { throw PlanningSwiftDataCodecError.invalidOrder }
  }

  private static func verifyIndexedPayloads(_ records: PlanningSwiftDataRecordSet) throws {
    let goal = try decoder.decode(
      PlanningSwiftDataGoalPayloadEnvelope.self, from: records.goal.payload
    ).goal
    guard
      metadataMatches(
        records.goal, id: goal.id, schemaVersion: goal.schemaVersion,
        entityVersion: goal.entityVersion, createdAt: goal.createdAt, updatedAt: goal.updatedAt),
      records.goal.aggregateVersion == records.root.aggregateVersion,
      goal.status.rawValue == records.goal.status,
      goal.activeRoadmapVersionId == records.goal.activeRoadmapVersionId
    else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    for record in records.roadmapVersions {
      let v = try decoder.decode(PlanningContractRoadmapVersion.self, from: record.payload)
      guard
        metadataMatches(
          record, id: v.id, schemaVersion: v.schemaVersion, entityVersion: v.entityVersion,
          createdAt: v.createdAt, updatedAt: v.updatedAt) && v.goalId == record.goalId
          && v.roadmapId == record.roadmapId && v.parentVersionId == record.parentVersionId
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
    for record in records.roadmaps {
      let v = try decoder.decode(PlanningContractRoadmap.self, from: record.payload)
      guard
        metadataMatches(
          record, id: v.id, schemaVersion: v.schemaVersion, entityVersion: v.entityVersion,
          createdAt: v.createdAt, updatedAt: v.updatedAt) && v.goalId == record.goalId
          && v.versionId == record.versionId && v.activeStageId == record.activeStageId
          && v.loop?.fromStageId == record.loopFromStageId
          && v.loop?.toStageId == record.loopToStageId
          && v.tracks.flatMap(\.stageIds) == record.trackStageIds
          && v.status.rawValue == record.status
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
    for record in records.stages {
      let v = try decoder.decode(PlanningContractStage.self, from: record.payload)
      guard
        metadataMatches(
          record, id: v.id, schemaVersion: v.schemaVersion, entityVersion: v.entityVersion,
          createdAt: v.createdAt, updatedAt: v.updatedAt) && v.roadmapId == record.roadmapId
          && v.order == record.order && v.status.rawValue == record.status
          && v.dependencyIds == record.dependencyIds
          && v.parallelStageIds == record.parallelStageIds
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
    for record in records.quests {
      let v = try decoder.decode(PlanningContractQuest.self, from: record.payload)
      guard
        metadataMatches(
          record, id: v.id, schemaVersion: v.schemaVersion, entityVersion: v.entityVersion,
          createdAt: v.createdAt, updatedAt: v.updatedAt) && v.goalId == record.goalId
          && v.roadmapVersionId == record.roadmapVersionId && v.stageId == record.stageId
          && v.generationId == record.generationId && v.status.rawValue == record.status
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
    for record in records.milestones {
      let v = try decoder.decode(PlanningContractMilestone.self, from: record.payload)
      guard
        metadataMatches(
          record, id: v.id, schemaVersion: v.schemaVersion, entityVersion: v.entityVersion,
          createdAt: v.createdAt, updatedAt: v.updatedAt) && v.questId == record.questId
          && v.order == record.order && v.dependencyIds == record.dependencyIds
          && v.generationId == record.generationId && v.status.rawValue == record.status
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
    for record in records.steps {
      let v = try decoder.decode(PlanningContractStep.self, from: record.payload)
      guard
        metadataMatches(
          record, id: v.id, schemaVersion: v.schemaVersion, entityVersion: v.entityVersion,
          createdAt: v.createdAt, updatedAt: v.updatedAt) && v.milestoneId == record.milestoneId
          && v.order == record.order && v.generationId == record.generationId
          && v.status.rawValue == record.status
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
    for record in records.positioningSessions {
      let v = try decoder.decode(PlanningContractPositioningSession.self, from: record.payload)
      guard
        metadataMatches(
          record, id: v.id, schemaVersion: v.schemaVersion, entityVersion: v.entityVersion,
          createdAt: v.createdAt, updatedAt: v.updatedAt) && v.goalId == record.goalId
          && v.roadmapVersionId == record.roadmapVersionId
          && v.primarySelectionStageId == record.primarySelectionStageId
          && v.answers.map(\.questionId) == record.answerQuestionIds
          && v.answers.map(\.optionId) == record.answerOptionIds
          && v.completedStageIds == record.completedStageIds
          && v.currentStageId == record.currentStageId
          && v.upcomingStageIds == record.upcomingStageIds && v.status.rawValue == record.status
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
    try verifyAI(records.aiGenerations)
    try verifyEvents(records.events.filter { !isCheckpoint($0) })
    try verifyCorrections(records.userCorrections)
    try verifyLinks(records.todayActionLinks)
  }

  private static func verifyAI(_ records: [PlanningAIGenerationRecord]) throws {
    for r in records {
      let o = object(try decoder.decode(PlanningJSONValue.self, from: r.payload))
      guard
        dynamicMetadataMatches(r, o) && o.flatMap({ string($0["goalId"]) }) == r.goalId
          && o.flatMap({ string($0["targetId"]) }) == r.targetId
          && o.flatMap({ string($0["status"]) }) == r.status
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
  }
  private static func verifyEvents(_ records: [PlanningEventRecord]) throws {
    for r in records {
      let o = object(try decoder.decode(PlanningJSONValue.self, from: r.payload))
      guard
        dynamicMetadataMatches(r, o) && o.flatMap({ string($0["aggregateId"]) }) == r.aggregateId
          && o.flatMap({ integer($0["aggregateVersion"]) }) == r.aggregateVersion
          && o.flatMap({ string($0["commandId"]) }) == r.commandId
          && o.flatMap({ string($0["entityId"]) }) == r.entityId
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
  }
  private static func verifyCorrections(_ records: [PlanningUserCorrectionRecord]) throws {
    for r in records {
      let o = object(try decoder.decode(PlanningJSONValue.self, from: r.payload))
      guard
        dynamicMetadataMatches(r, o) && o.flatMap({ string($0["goalId"]) }) == r.goalId
          && o.flatMap({ string($0["targetId"]) }) == r.targetId
          && o.flatMap({ string($0["resultingVersionId"]) }) == r.resultingVersionId
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
  }
  private static func verifyLinks(_ records: [PlanningTodayActionLinkRecord]) throws {
    for r in records {
      let o = object(try decoder.decode(PlanningJSONValue.self, from: r.payload))
      guard
        dynamicMetadataMatches(r, o) && o.flatMap({ string($0["stepId"]) }) == r.stepId
          && o.flatMap({ string($0["taskItemId"]) }) == r.taskItemId
      else { throw PlanningSwiftDataCodecError.indexedPayloadMismatch }
    }
  }

  private static func metadataMatches(
    _ record: any PlanningSwiftDataRecordMetadata, id: String, schemaVersion: String,
    entityVersion: Int, createdAt: String, updatedAt: String
  ) -> Bool {
    record.id == id && record.schemaVersion == schemaVersion
      && record.entityVersion == entityVersion && record.createdAt == createdAt
      && record.updatedAt == updatedAt
  }

  private static func dynamicMetadataMatches(
    _ record: any PlanningSwiftDataRecordMetadata, _ object: [String: PlanningJSONValue]?
  ) -> Bool {
    guard let object, let id = string(object["id"]),
      let schemaVersion = string(object["schemaVersion"]),
      let entityVersion = integer(object["entityVersion"]),
      let createdAt = string(object["createdAt"]), let updatedAt = string(object["updatedAt"])
    else { return false }
    return metadataMatches(
      record, id: id, schemaVersion: schemaVersion, entityVersion: entityVersion,
      createdAt: createdAt, updatedAt: updatedAt)
  }

  private static func rejectDuplicates(_ records: PlanningSwiftDataRecordSet) throws {
    var ids = [records.goal.id]
    ids.append(contentsOf: records.roadmapVersions.map(\.id))
    ids.append(contentsOf: records.roadmaps.map(\.id))
    ids.append(contentsOf: records.stages.map(\.id))
    ids.append(contentsOf: records.quests.map(\.id))
    ids.append(contentsOf: records.milestones.map(\.id))
    ids.append(contentsOf: records.steps.map(\.id))
    ids.append(contentsOf: records.positioningSessions.map(\.id))
    ids.append(contentsOf: records.aiGenerations.map(\.id))
    ids.append(contentsOf: records.events.map(\.id))
    ids.append(contentsOf: records.userCorrections.map(\.id))
    ids.append(contentsOf: records.todayActionLinks.map(\.id))
    ids.append(contentsOf: records.migrations.map(\.id))
    guard Set(ids).count == ids.count else { throw PlanningSwiftDataCodecError.duplicateID }
  }

  private static func makeAI(_ value: PlanningJSONValue, migrationId: String?) throws
    -> PlanningAIGenerationRecord
  {
    let object = try requiredObject(value)
    return try PlanningAIGenerationRecord(
      id: requiredString(object, "id"), metadata: dynamicMetadata(object, migrationId),
      goalId: requiredString(object, "goalId"), targetId: requiredString(object, "targetId"),
      status: requiredString(object, "status"), payload: encodeValue(value))
  }
  private static func makeEvent(_ value: PlanningJSONValue, migrationId: String?) throws
    -> PlanningEventRecord
  {
    let object = try requiredObject(value)
    return try PlanningEventRecord(
      id: requiredString(object, "id"), metadata: dynamicMetadata(object, migrationId),
      aggregateId: requiredString(object, "aggregateId"),
      aggregateVersion: requiredInt(object, "aggregateVersion"),
      commandId: requiredString(object, "commandId"), entityId: requiredString(object, "entityId"),
      payload: encodeValue(value))
  }
  private static func makeCorrection(_ value: PlanningJSONValue, migrationId: String?) throws
    -> PlanningUserCorrectionRecord
  {
    let object = try requiredObject(value)
    return try PlanningUserCorrectionRecord(
      id: requiredString(object, "id"), metadata: dynamicMetadata(object, migrationId),
      goalId: requiredString(object, "goalId"), targetId: requiredString(object, "targetId"),
      resultingVersionId: requiredString(object, "resultingVersionId"), payload: encodeValue(value))
  }
  private static func makeLink(_ value: PlanningJSONValue, migrationId: String?) throws
    -> PlanningTodayActionLinkRecord
  {
    let object = try requiredObject(value)
    return try PlanningTodayActionLinkRecord(
      id: requiredString(object, "id"), metadata: dynamicMetadata(object, migrationId),
      stepId: requiredString(object, "stepId"), taskItemId: requiredString(object, "taskItemId"),
      payload: encodeValue(value))
  }
  private static func dynamicMetadata(_ object: [String: PlanningJSONValue], _ migrationId: String?)
    throws -> PlanningSwiftDataRecordMetadataValues
  {
    .init(
      schemaVersion: try requiredString(object, "schemaVersion"),
      entityVersion: try requiredInt(object, "entityVersion"),
      createdAt: try requiredString(object, "createdAt"),
      updatedAt: try requiredString(object, "updatedAt"), migrationId: migrationId)
  }
  private static func requiredObject(_ value: PlanningJSONValue) throws -> [String:
    PlanningJSONValue]
  {
    guard let o = object(value) else { throw PlanningSwiftDataCodecError.invalidAggregate }
    return o
  }
  private static func requiredString(_ o: [String: PlanningJSONValue], _ key: String) throws
    -> String
  {
    guard let v = string(o[key]), nonblank(v) else {
      throw PlanningSwiftDataCodecError.invalidAggregate
    }
    return v
  }
  private static func requiredInt(_ o: [String: PlanningJSONValue], _ key: String) throws -> Int {
    guard let v = integer(o[key]) else { throw PlanningSwiftDataCodecError.invalidAggregate }
    return v
  }
  private static func dynamicIDs(_ values: [PlanningJSONValue]) -> [String] {
    values.compactMap { object($0).flatMap { string($0["id"]) } }
  }
  private static func object(_ value: PlanningJSONValue) -> [String: PlanningJSONValue]? {
    if case .object(let v) = value { return v }
    return nil
  }
  private static func string(_ value: PlanningJSONValue?) -> String? {
    if case .string(let v)? = value { return v }
    return nil
  }
  private static func integer(_ value: PlanningJSONValue?) -> Int? {
    if case .number(let v)? = value, v.rounded() == v { return Int(v) }
    return nil
  }
  private static func nonblank(_ value: String) -> Bool {
    !value.isEmpty && value.trimmingCharacters(in: .whitespacesAndNewlines) == value
  }
  private static func canonicalTimestamp(_ value: String) -> Bool {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return value.range(
      of: #"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$"#,
      options: .regularExpression) != nil && formatter.date(from: value) != nil
  }
  private static func metadataValid(
    _ id: String, _ schema: String, _ version: Int, _ created: String, _ updated: String
  ) -> Bool {
    nonblank(id) && nonblank(schema) && version >= 1 && canonicalTimestamp(created)
      && canonicalTimestamp(updated)
  }
  private static func groupedContiguous(_ values: [(String, Int)]) -> Bool {
    Dictionary(grouping: values, by: \.0).values.allSatisfy {
      $0.map(\.1).sorted() == Array(1...$0.count)
    }
  }
  private static func encodeValue<T: Encodable>(_ value: T) throws -> Data {
    try encoder.encode(value)
  }
  private static func jsonIDOrder(_ a: PlanningJSONValue, _ b: PlanningJSONValue) -> Bool {
    (object(a).flatMap { string($0["id"]) } ?? "") < (object(b).flatMap { string($0["id"]) } ?? "")
  }
  private static func stageOrder(_ a: PlanningContractStage, _ b: PlanningContractStage) -> Bool {
    (a.roadmapId, a.order, a.id) < (b.roadmapId, b.order, b.id)
  }
  private static func milestoneOrder(_ a: PlanningContractMilestone, _ b: PlanningContractMilestone)
    -> Bool
  { (a.questId, a.order, a.id) < (b.questId, b.order, b.id) }
  private static func stepOrder(_ a: PlanningContractStep, _ b: PlanningContractStep) -> Bool {
    (a.milestoneId, a.order, a.id) < (b.milestoneId, b.order, b.id)
  }
  private static func canonicalColumns(_ value: any PlanningSwiftDataPayloadRecord) throws -> String
  {
    var columns: [String: String] = [:]
    func optional(_ value: String?) -> String { value ?? "<null>" }
    func array(_ value: [String]) throws -> String {
      String(decoding: try encoder.encode(value), as: UTF8.self)
    }
    switch value {
    case let value as PlanningGoalRecord:
      columns = [
        "aggregateVersion": "\(value.aggregateVersion)", "status": value.status,
        "activeRoadmapVersionId": optional(value.activeRoadmapVersionId),
      ]
    case let value as PlanningRoadmapVersionRecord:
      columns = [
        "goalId": value.goalId, "roadmapId": value.roadmapId,
        "parentVersionId": optional(value.parentVersionId),
      ]
    case let value as PlanningRoadmapRecord:
      columns = [
        "goalId": value.goalId, "versionId": value.versionId,
        "activeStageId": optional(value.activeStageId),
        "loopFromStageId": optional(value.loopFromStageId),
        "loopToStageId": optional(value.loopToStageId),
        "trackStageIds": try array(value.trackStageIds), "status": value.status,
      ]
    case let value as PlanningStageRecord:
      columns = [
        "roadmapId": value.roadmapId, "dependencyIds": try array(value.dependencyIds),
        "parallelStageIds": try array(value.parallelStageIds), "order": "\(value.order)",
        "status": value.status,
      ]
    case let value as PlanningQuestRecord:
      columns = [
        "goalId": value.goalId, "roadmapVersionId": value.roadmapVersionId,
        "stageId": value.stageId, "generationId": value.generationId, "status": value.status,
      ]
    case let value as PlanningMilestoneRecord:
      columns = [
        "questId": value.questId, "dependencyIds": try array(value.dependencyIds),
        "generationId": value.generationId, "order": "\(value.order)", "status": value.status,
      ]
    case let value as PlanningStepRecord:
      columns = [
        "milestoneId": value.milestoneId, "generationId": value.generationId,
        "order": "\(value.order)", "status": value.status,
      ]
    case let value as PlanningPositioningSessionRecord:
      columns = [
        "goalId": value.goalId, "roadmapVersionId": value.roadmapVersionId,
        "primarySelectionStageId": optional(value.primarySelectionStageId),
        "answerQuestionIds": try array(value.answerQuestionIds),
        "answerOptionIds": try array(value.answerOptionIds),
        "completedStageIds": try array(value.completedStageIds),
        "currentStageId": optional(value.currentStageId),
        "upcomingStageIds": try array(value.upcomingStageIds), "status": value.status,
      ]
    case let value as PlanningAIGenerationRecord:
      columns = ["goalId": value.goalId, "targetId": value.targetId, "status": value.status]
    case let value as PlanningEventRecord:
      columns = [
        "aggregateId": value.aggregateId, "aggregateVersion": "\(value.aggregateVersion)",
        "commandId": value.commandId, "entityId": value.entityId,
      ]
    case let value as PlanningUserCorrectionRecord:
      columns = [
        "goalId": value.goalId, "targetId": value.targetId,
        "resultingVersionId": value.resultingVersionId,
      ]
    case let value as PlanningTodayActionLinkRecord:
      columns = ["stepId": value.stepId, "taskItemId": value.taskItemId]
    case let value as PlanningMigrationRecord:
      columns = [
        "selectedGoalId": value.selectedGoalId, "status": value.status,
        "sourceFingerprint": value.sourceFingerprint,
        "destinationFingerprint": value.destinationFingerprint,
        "candidateSetFingerprint": value.candidateSetFingerprint,
      ]
    default: throw PlanningSwiftDataCodecError.invalidAggregate
    }
    return String(decoding: try encoder.encode(columns), as: UTF8.self)
  }
  private struct CanonicalRow: Codable {
    let kind: String
    let id: String
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let migrationId: String?
    let indexedColumns: String
    let payload: String
  }
  private struct CanonicalSet: Codable {
    let root: PlanningSwiftDataAggregateRootMetadata
    let rows: [CanonicalRow]
  }
}
