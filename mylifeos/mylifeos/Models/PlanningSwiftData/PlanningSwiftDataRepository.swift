import Foundation
import SwiftData

protocol PlanningMigrationImporting: Sendable {
  func importValidatedAggregate(_ request: PlanningSwiftDataImportRequest) async throws
    -> PlanningSwiftDataImportReceipt
  func verifyPreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  func completePreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  func discardPreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  func currentMigrationLedger() async throws -> PlanningSwiftDataMigrationLedger?
  func recordFailedImport(_ request: PlanningSwiftDataFailedImportRequest) async throws
    -> PlanningSwiftDataMigrationLedger
  func recordCompletedSourceConflict(
    _ request: PlanningSwiftDataCompletedSourceConflictRequest
  ) async throws -> PlanningSwiftDataMigrationLedger
}

@ModelActor
actor PlanningSwiftDataRepository: PlanningAggregateRepository, PlanningMigrationImporting {
  typealias SaveFailureHook = @Sendable () throws -> Void

  private var saveFailureHook: SaveFailureHook = {}
  private var verifiedImports: [String: String] = [:]
  private var governanceAudit: any GovernanceAuditRecording { GovernanceAuditComposition.live }

  func setSaveFailureHook(_ hook: @escaping SaveFailureHook) {
    saveFailureHook = hook
  }

  func recordDataDeletionProof(
    actorReference: String,
    deletedReference: String,
    outputVersion: Int
  ) async throws {
    let now = ISO8601DateFormatter().string(from: Date())
    _ = try await governanceAudit.record(GovernanceAuditDraft(
      eventId: UUID().uuidString, eventType: .dataDeletion, occurredAt: now,
      actorType: .human, actorReference: actorReference,
      sessionId: "planning-persistence", requestId: UUID().uuidString,
      correlationId: deletedReference, causationId: nil,
      inputVersion: nil, outputVersion: outputVersion,
      resultStatus: .deleted, reasonCode: "data_deleted",
      source: "planning_swiftdata_repository",
      metadata: [
        "entityType": "planning_data",
        "entityReference": deletedReference,
        "redactionResult": "not_required",
      ]
    ))
  }

  func importValidatedAggregate(_ request: PlanningSwiftDataImportRequest) async throws
    -> PlanningSwiftDataImportReceipt
  {
    do {
      var receipt: PlanningSwiftDataImportReceipt?
      try modelContext.transaction {
        try validateImportRequest(request)
        if let record = try currentMigrationRecord() {
          let ledger = try decodeLedger(record)
          guard ledger.migrationId == request.migrationId,
            ledger.selectedGoalId == request.aggregate.id,
            ledger.sourceFingerprint == request.source.sourceFingerprint,
            ledger.destinationFingerprint == request.expectedDestinationFingerprint,
            ledger.candidateSetFingerprint == request.source.candidateSetFingerprint
          else { throw repositoryError(.integrityMismatch, goalId: request.aggregate.id) }
          if ledger.status == .started {
            receipt = preparedReceipt(ledger)
            return
          }
          if ledger.status == .completed {
            receipt = completedReceipt(ledger)
            return
          }
          throw repositoryError(.integrityMismatch, goalId: request.aggregate.id)
        }

        try validateSingleMainline(request.aggregate)
        let incoming = try PlanningSwiftDataCodec.encode(
          request.aggregate, migrationId: request.migrationId)
        let fingerprint = try PlanningSwiftDataCodec.fingerprint(incoming)
        guard fingerprint == request.expectedDestinationFingerprint else {
          throw repositoryError(.integrityMismatch, goalId: request.aggregate.id)
        }
        try validateImportDestinationEmpty(incoming)
        let owned = ownedRecordIDs(incoming)
        let timestamp = request.aggregate.goal.updatedAt
        let ledger = PlanningSwiftDataMigrationLedger(
          schemaVersion: request.schemaVersion,
          migrationId: request.migrationId,
          status: .started,
          sourceFingerprint: request.source.sourceFingerprint,
          destinationFingerprint: fingerprint,
          selectedGoalId: request.aggregate.id,
          candidateSetFingerprint: request.source.candidateSetFingerprint,
          ownedRecordIds: owned,
          preparedAt: timestamp,
          verifiedAt: nil,
          completedAt: nil,
          failure: nil,
          conflict: nil)
        let migration = try makeMigrationRecord(ledger)
        insertCurrentRows(incoming)
        for record in incoming.roadmapVersions { modelContext.insert(record) }
        for record in incoming.events { modelContext.insert(record) }
        modelContext.insert(migration)
        try saveFailureHook()
        try commitContext()
        receipt = preparedReceipt(ledger)
      }
      guard let receipt else { throw repositoryError(.ioOperationFailed) }
      return receipt
    } catch let error as PlanningPersistenceError {
      modelContext.rollback()
      throw error
    } catch is PlanningSwiftDataImmutableCollisionError {
      modelContext.rollback()
      throw repositoryError(.integrityMismatch, goalId: request.aggregate.id)
    } catch is PlanningSwiftDataCodecError {
      modelContext.rollback()
      throw repositoryError(.aggregateInvalid, goalId: request.aggregate.id)
    } catch {
      modelContext.rollback()
      throw repositoryError(.ioOperationFailed, goalId: request.aggregate.id)
    }
  }

  func verifyPreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  {
    do {
      guard let record = try currentMigrationRecord() else {
        throw repositoryError(.goalNotFound)
      }
      let ledger = try decodeLedger(record)
      guard ledger.migrationId == migrationId else {
        throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId)
      }
      guard ledger.status == .started else {
        if ledger.status == .completed { return completedReceipt(ledger) }
        throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId)
      }
      guard let readback = try PlanningSwiftDataFreshVerifier.recordSet(
        modelContainer: modelContainer, goalId: ledger.selectedGoalId)
      else { throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId) }
      _ = try PlanningSwiftDataCodec.decode(readback)
      let fingerprint = try PlanningSwiftDataCodec.fingerprint(readback)
      guard fingerprint == ledger.destinationFingerprint else {
        throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId)
      }
      verifiedImports[migrationId] = fingerprint
      return PlanningSwiftDataImportReceipt(
        kind: "verified", migrationId: migrationId, destinationFingerprint: nil,
        ownedRecordIds: nil, verifiedFingerprint: fingerprint,
        verificationContext: "fresh_context", completedFingerprint: nil,
        discardedOwnedRecordIds: nil, retryAllowed: nil)
    } catch let error as PlanningPersistenceError {
      throw error
    } catch {
      throw repositoryError(.integrityMismatch)
    }
  }

  func completePreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  {
    do {
      var receipt: PlanningSwiftDataImportReceipt?
      try modelContext.transaction {
        guard let record = try currentMigrationRecord() else {
          throw repositoryError(.goalNotFound)
        }
        let ledger = try decodeLedger(record)
        guard ledger.migrationId == migrationId else {
          throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId)
        }
        if ledger.status == .completed {
          receipt = completedReceipt(ledger)
          return
        }
        guard ledger.status == .started,
          verifiedImports[migrationId] == ledger.destinationFingerprint
        else { throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId) }
        let completed = PlanningSwiftDataMigrationLedger(
          schemaVersion: ledger.schemaVersion, migrationId: ledger.migrationId,
          status: .completed, sourceFingerprint: ledger.sourceFingerprint,
          destinationFingerprint: ledger.destinationFingerprint,
          selectedGoalId: ledger.selectedGoalId,
          candidateSetFingerprint: ledger.candidateSetFingerprint,
          ownedRecordIds: ledger.ownedRecordIds,
          preparedAt: ledger.preparedAt,
          verifiedAt: ledger.preparedAt,
          completedAt: ledger.preparedAt,
          failure: nil, conflict: nil)
        record.status = PlanningSwiftDataMigrationStatus.completed.rawValue
        record.updatedAt = ledger.preparedAt
        record.payload = try encodeLedger(completed)
        try saveFailureHook()
        try commitContext()
        receipt = completedReceipt(completed)
      }
      guard let receipt else { throw repositoryError(.ioOperationFailed) }
      verifiedImports.removeValue(forKey: migrationId)
      return receipt
    } catch let error as PlanningPersistenceError {
      modelContext.rollback()
      throw error
    } catch {
      modelContext.rollback()
      throw repositoryError(.ioOperationFailed)
    }
  }

  func discardPreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  {
    do {
      var discarded: [String] = []
      try modelContext.transaction {
        guard let ledgerRecord = try currentMigrationRecord() else { return }
        let ledger = try decodeLedger(ledgerRecord)
        guard ledger.migrationId == migrationId else {
          throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId)
        }
        switch ledger.status {
        case .started:
          discarded = try deleteAggregateRowsOwned(by: migrationId)
          if !discarded.isEmpty {
            try saveFailureHook()
            try commitContext()
          }
        case .failed:
          if ledger.ownedRecordIds.isEmpty {
            guard try !hasRowsOwned(
              by: migrationId, ignoringMigrationRecordID: ledgerRecord.id)
            else { throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId) }
            modelContext.delete(ledgerRecord)
          } else {
            discarded = try deleteAggregateRowsOwned(by: migrationId)
            guard discarded.count == ledger.ownedRecordIds.count,
              Set(discarded) == Set(ledger.ownedRecordIds)
            else { throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId) }
            let cleaned = PlanningSwiftDataMigrationLedger(
              schemaVersion: ledger.schemaVersion,
              migrationId: ledger.migrationId,
              status: .failed,
              sourceFingerprint: ledger.sourceFingerprint,
              destinationFingerprint: ledger.destinationFingerprint,
              selectedGoalId: ledger.selectedGoalId,
              candidateSetFingerprint: ledger.candidateSetFingerprint,
              ownedRecordIds: [],
              preparedAt: ledger.preparedAt,
              verifiedAt: ledger.verifiedAt,
              completedAt: ledger.completedAt,
              failure: ledger.failure,
              conflict: ledger.conflict)
            ledgerRecord.payload = try encodeLedger(cleaned)
          }
          try saveFailureHook()
          try commitContext()
        case .completed, .conflict:
          throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId)
        }
      }
      verifiedImports.removeValue(forKey: migrationId)
      return PlanningSwiftDataImportReceipt(
        kind: "discarded", migrationId: migrationId, destinationFingerprint: nil,
        ownedRecordIds: nil, verifiedFingerprint: nil, verificationContext: nil,
        completedFingerprint: nil, discardedOwnedRecordIds: discarded, retryAllowed: true)
    } catch let error as PlanningPersistenceError {
      try rollbackAndRefetchCurrentMigrationRecord()
      throw error
    } catch {
      try rollbackAndRefetchCurrentMigrationRecord()
      throw repositoryError(.ioOperationFailed)
    }
  }

  func currentMigrationLedger() async throws -> PlanningSwiftDataMigrationLedger? {
    do {
      guard let record = try currentMigrationRecord() else { return nil }
      return try decodeLedger(record)
    } catch let error as PlanningPersistenceError {
      throw error
    } catch {
      throw repositoryError(.storeCorrupted)
    }
  }

  func recordFailedImport(_ request: PlanningSwiftDataFailedImportRequest) async throws
    -> PlanningSwiftDataMigrationLedger
  {
    do {
      var result: PlanningSwiftDataMigrationLedger?
      try modelContext.transaction {
        guard PlanningSwiftDataMigrationContractValidator.validateFailedImportRequest(request).ok
        else { throw repositoryError(.aggregateInvalid, goalId: request.selectedGoalId) }
        let failed = PlanningSwiftDataMigrationLedger(
          schemaVersion: request.schemaVersion, migrationId: request.migrationId,
          status: .failed, sourceFingerprint: request.sourceFingerprint,
          destinationFingerprint: request.destinationFingerprint,
          selectedGoalId: request.selectedGoalId,
          candidateSetFingerprint: request.candidateSetFingerprint,
          ownedRecordIds: [], preparedAt: request.preparedAt,
          verifiedAt: nil, completedAt: nil, failure: request.failure, conflict: nil)
        if let record = try currentMigrationRecord() {
          let stored = try decodeLedger(record)
          guard stored.migrationId == request.migrationId,
            stored.schemaVersion == request.schemaVersion,
            stored.sourceFingerprint == request.sourceFingerprint,
            stored.destinationFingerprint == request.destinationFingerprint,
            stored.selectedGoalId == request.selectedGoalId,
            stored.candidateSetFingerprint == request.candidateSetFingerprint,
            stored.preparedAt == request.preparedAt
          else {
            throw repositoryError(.integrityMismatch, goalId: request.selectedGoalId)
          }
          guard try !hasRowsOwned(
            by: request.migrationId, ignoringMigrationRecordID: record.id)
          else { throw repositoryError(.integrityMismatch, goalId: request.selectedGoalId) }
          switch stored.status {
          case .started:
            record.status = PlanningSwiftDataMigrationStatus.failed.rawValue
            record.updatedAt = failed.preparedAt
            record.payload = try encodeLedger(failed)
            try saveFailureHook()
            try commitContext()
            result = failed
            return
          case .failed:
            guard stored == failed else {
              throw repositoryError(.integrityMismatch, goalId: request.selectedGoalId)
            }
            result = stored
            return
          case .completed, .conflict:
            throw repositoryError(.integrityMismatch, goalId: request.selectedGoalId)
          }
        }
        guard try !hasRowsOwned(by: request.migrationId) else {
          throw repositoryError(.integrityMismatch, goalId: request.selectedGoalId)
        }
        modelContext.insert(try makeMigrationRecord(failed))
        try saveFailureHook()
        try commitContext()
        result = failed
      }
      guard let result else { throw repositoryError(.ioOperationFailed) }
      return result
    } catch let error as PlanningPersistenceError {
      modelContext.rollback()
      throw error
    } catch {
      modelContext.rollback()
      throw repositoryError(.ioOperationFailed, goalId: request.selectedGoalId)
    }
  }

  func recordCompletedSourceConflict(
    _ request: PlanningSwiftDataCompletedSourceConflictRequest
  ) async throws -> PlanningSwiftDataMigrationLedger {
    do {
      var result: PlanningSwiftDataMigrationLedger?
      try modelContext.transaction {
        guard PlanningSwiftDataMigrationContractValidator
          .validateCompletedSourceConflictRequest(request).ok
        else { throw repositoryError(.aggregateInvalid) }
        guard let record = try currentMigrationRecord() else {
          throw repositoryError(.goalNotFound)
        }
        let stored = try decodeLedger(record)
        guard stored.migrationId == request.migrationId else {
          throw repositoryError(.integrityMismatch, goalId: stored.selectedGoalId)
        }
        guard stored.status == .completed || stored.status == .conflict else {
          throw repositoryError(.integrityMismatch, goalId: stored.selectedGoalId)
        }
        try validateFreshCompletedImportIntegrity(stored)
        if stored.status == .conflict {
          guard stored.conflict?.observedSourceFingerprint
            == request.observedSourceFingerprint
          else {
            throw repositoryError(.integrityMismatch, goalId: stored.selectedGoalId)
          }
          result = stored
          return
        }
        guard request.observedSourceFingerprint != stored.sourceFingerprint,
          let completedAt = stored.completedAt
        else {
          throw repositoryError(.aggregateInvalid, goalId: stored.selectedGoalId)
        }
        let sourceConflict = PlanningSwiftDataMigrationSourceConflict(
          migrationId: stored.migrationId,
          selectedGoalId: stored.selectedGoalId,
          completedAt: completedAt,
          completedSourceFingerprint: stored.sourceFingerprint,
          observedSourceFingerprint: request.observedSourceFingerprint,
          candidateSetFingerprint: stored.candidateSetFingerprint,
          blocking: true,
          readOnly: true,
          overwriteAllowed: false)
        let conflict = PlanningSwiftDataMigrationLedger(
          schemaVersion: stored.schemaVersion,
          migrationId: stored.migrationId,
          status: .conflict,
          sourceFingerprint: stored.sourceFingerprint,
          destinationFingerprint: stored.destinationFingerprint,
          selectedGoalId: stored.selectedGoalId,
          candidateSetFingerprint: stored.candidateSetFingerprint,
          ownedRecordIds: stored.ownedRecordIds,
          preparedAt: stored.preparedAt,
          verifiedAt: stored.verifiedAt,
          completedAt: completedAt,
          failure: nil,
          conflict: sourceConflict)
        guard PlanningSwiftDataMigrationContractValidator
          .validateMigrationLedger(conflict).ok
        else { throw repositoryError(.storeCorrupted, goalId: stored.selectedGoalId) }
        record.status = PlanningSwiftDataMigrationStatus.conflict.rawValue
        record.updatedAt = completedAt
        record.payload = try encodeLedger(conflict)
        try saveFailureHook()
        try commitContext()
        result = conflict
      }
      guard let result else { throw repositoryError(.ioOperationFailed) }
      return result
    } catch let error as PlanningPersistenceError {
      modelContext.rollback()
      throw error
    } catch {
      modelContext.rollback()
      throw repositoryError(.ioOperationFailed)
    }
  }

  private func validateFreshCompletedImportIntegrity(
    _ ledger: PlanningSwiftDataMigrationLedger
  ) throws {
    do {
      let actualOwnedIDs = try PlanningSwiftDataFreshVerifier.ownedRecordIDs(
        modelContainer: modelContainer,
        migrationId: ledger.migrationId,
        excludingMigrationRecordID: ledger.migrationId)
      guard actualOwnedIDs.count == ledger.ownedRecordIds.count,
        Set(actualOwnedIDs) == Set(ledger.ownedRecordIds)
      else {
        throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId)
      }
      guard let records = try PlanningSwiftDataFreshVerifier.recordSet(
        modelContainer: modelContainer,
        goalId: ledger.selectedGoalId)
      else { throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId) }
      _ = try PlanningSwiftDataCodec.decode(records)
      let fingerprint = try PlanningSwiftDataCodec.fingerprint(records)
      guard fingerprint == ledger.destinationFingerprint else {
        throw repositoryError(.integrityMismatch, goalId: ledger.selectedGoalId)
      }
    } catch let error as PlanningPersistenceError {
      throw error
    } catch is PlanningSwiftDataCodecError {
      throw repositoryError(.storeCorrupted, goalId: ledger.selectedGoalId)
    } catch {
      throw repositoryError(.storeCorrupted, goalId: ledger.selectedGoalId)
    }
  }

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    do {
      var receipt: PlanningCommitReceipt?
      try modelContext.transaction {
        try validateSingleMainline(request.aggregate)
        try validateMigrationAllowsOrdinarySave(goalId: request.aggregate.id)
        let storedRecords = try validatedStoredRecords(goalId: request.aggregate.id)
        let storedVersion = storedRecords?.root.aggregateVersion ?? 0
        let storedFingerprint = try storedRecords.map(PlanningSwiftDataCodec.fingerprint)
        if storedRecords != nil, let replay = try processedCommandReceipt(request) {
          receipt = replay
          return
        }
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

        var incoming = try PlanningSwiftDataCodec.encode(request.aggregate, migrationId: nil)
        guard try PlanningSwiftDataCodec.decode(incoming) == request.aggregate else {
          throw repositoryError(.integrityMismatch, goalId: request.aggregate.id)
        }
        let immutable = try immutablePreflight(incoming, goalId: request.aggregate.id)
        incoming.roadmapVersions = immutable.roadmapVersionsForFingerprint
        incoming.events = immutable.eventsForFingerprint
        let fingerprint = try PlanningSwiftDataCodec.fingerprint(incoming)
        try PlanningSwiftDataCodec.bindCurrentCheckpoint(in: incoming, to: fingerprint)
        incoming.events.first(where: {
          PlanningSwiftDataCodec.isCheckpoint($0)
            && $0.aggregateVersion == request.aggregate.aggregateVersion
        })?.updatedAt = request.savedAt

        if let storedRecords { deleteCurrentRows(storedRecords) }
        insertCurrentRows(incoming)
        for record in immutable.roadmapVersionsToInsert { modelContext.insert(record) }
        for record in immutable.eventsToInsert { modelContext.insert(record) }
        try saveFailureHook()
        try commitContext()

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
      try await recordGovernanceAudit(
        .versionCommit, goalId: request.aggregate.id,
        inputVersion: max(0, request.aggregate.aggregateVersion - 1),
        outputVersion: receipt.storedVersion, status: .succeeded,
        reason: "version_committed",
        causationId: request.aggregate.processedCommandIds.last ?? request.aggregate.id)
      return receipt
    } catch let error as PlanningPersistenceError {
      modelContext.rollback()
      await recordPersistenceFailure(goalId: request.aggregate.id, reason: error.code.rawValue)
      throw error
    } catch is PlanningSwiftDataCodecError {
      modelContext.rollback()
      throw repositoryError(.aggregateInvalid, goalId: request.aggregate.id)
    } catch is PlanningSwiftDataImmutableCollisionError {
      modelContext.rollback()
      throw repositoryError(.integrityMismatch, goalId: request.aggregate.id)
    } catch {
      modelContext.rollback()
      await recordPersistenceFailure(goalId: request.aggregate.id, reason: "io_operation_failed")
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

  func list() async throws -> [PlanningStoredGoalSummary] {
    do {
      let goals = try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>())
      var summaries: [PlanningStoredGoalSummary] = []
      summaries.reserveCapacity(goals.count)
      for goal in goals {
        guard let records = try recordSet(goalId: goal.id) else {
          throw repositoryError(.storeCorrupted, goalId: goal.id)
        }
        let aggregate = try PlanningSwiftDataCodec.decode(records)
        summaries.append(
          PlanningStoredGoalSummary(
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
    do {
      var result: PlanningRecoveryResult?
      try modelContext.transaction {
        let goals = try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>()).filter {
          $0.id == goalId
        }
        guard goals.count <= 1 else { throw repositoryError(.storeCorrupted, goalId: goalId) }
        let checkpoints = try modelContext.fetch(FetchDescriptor<PlanningEventRecord>())
          .filter { $0.aggregateId == goalId && PlanningSwiftDataCodec.isCheckpointRecord($0) }
          .sorted { $0.aggregateVersion > $1.aggregateVersion }
        guard let recovered = checkpoints.lazy.compactMap({ checkpoint -> (
          PlanningSwiftDataRecordSet, PlanningEventRecord
        )? in
          guard let records = try? self.validatedCheckpointRecordSet(checkpoint) else {
            return nil
          }
          return (records, checkpoint)
        }).first else { throw repositoryError(.storeCorrupted, goalId: goalId) }
        try deleteCurrentRowsForGoal(goalId)
        insertCurrentRows(recovered.0)
        try saveFailureHook()
        try commitContext()
        result = PlanningRecoveryResult(
          goalId: goalId,
          restoredVersion: recovered.0.root.aggregateVersion,
          quarantinedArtifactIds: [],
          indexRebuilt: false,
          warnings: [
            PlanningPersistenceWarning(
              code: .recoveredFromHistoricalCommit,
              context: PlanningPersistenceSafeContext(
                goalId: goalId, artifactId: nil, expectedVersion: nil, actualVersion: nil,
                recoveredFromVersion: recovered.0.root.aggregateVersion))
          ])
      }
      guard let result else { throw repositoryError(.storeCorrupted, goalId: goalId) }
      try await recordGovernanceAudit(
        .recovery, goalId: goalId, inputVersion: nil,
        outputVersion: result.restoredVersion, status: .recovered,
        reason: "recovery_succeeded")
      return result
    } catch let error as PlanningPersistenceError {
      modelContext.rollback()
      throw error
    } catch {
      modelContext.rollback()
      throw repositoryError(.storeCorrupted, goalId: goalId)
    }
  }

  private func recordSet(goalId: String) throws -> PlanningSwiftDataRecordSet? {
    let goals = try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>()).filter {
      $0.id == goalId
    }
    guard goals.count <= 1 else { throw repositoryError(.storeCorrupted, goalId: goalId) }
    guard let goal = goals.first else { return nil }
    let root = try JSONDecoder().decode(
      PlanningSwiftDataGoalPayloadEnvelope.self, from: goal.payload
    ).root

    let allRoadmapVersions = try modelContext.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())
      .filter { $0.goalId == goalId }
    let roadmaps = try modelContext.fetch(FetchDescriptor<PlanningRoadmapRecord>()).filter {
      $0.goalId == goalId
    }
    let roadmapVersions = visibleRoadmapVersions(
      allRoadmapVersions, rootVersionIds: root.roadmapVersionIds,
      roadmaps: roadmaps, activeVersionId: goal.activeRoadmapVersionId)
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
        && (PlanningSwiftDataCodec.isCheckpointRecord($0)
          ? $0.aggregateVersion == root.aggregateVersion
          : $0.aggregateVersion <= root.aggregateVersion)
    }
    let corrections = try modelContext.fetch(FetchDescriptor<PlanningUserCorrectionRecord>())
      .filter { $0.goalId == goalId }
    let links = try modelContext.fetch(FetchDescriptor<PlanningTodayActionLinkRecord>()).filter {
      stepIDs.contains($0.stepId)
    }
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
    eventsToInsert: [PlanningEventRecord],
    roadmapVersionsForFingerprint: [PlanningRoadmapVersionRecord],
    eventsForFingerprint: [PlanningEventRecord]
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
    var versionsForFingerprint: [PlanningRoadmapVersionRecord] = []
    var eventsForFingerprint: [PlanningEventRecord] = []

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
        versionsForFingerprint.append(stored)
      } else {
        versionsToInsert.append(record)
        versionsForFingerprint.append(record)
      }
    }
    for record in incoming.events {
      if let stored = eventByID[record.id] {
        guard eventEqual(stored, record) else {
          throw PlanningSwiftDataImmutableCollisionError.eventID(record.id)
        }
        eventsForFingerprint.append(stored)
      } else {
        eventsToInsert.append(record)
        eventsForFingerprint.append(record)
      }
    }
    return (
      versionsToInsert, eventsToInsert, versionsForFingerprint, eventsForFingerprint)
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

  private func validateMigrationAllowsOrdinarySave(goalId: String) throws {
    do {
      guard let record = try currentMigrationRecord() else { return }
      let ledger = try decodeLedger(record)
      guard ledger.selectedGoalId == goalId, ledger.status == .completed else {
        throw repositoryError(.integrityMismatch, goalId: goalId)
      }
    } catch let error as PlanningPersistenceError {
      throw error
    } catch {
      throw repositoryError(.storeCorrupted, goalId: goalId)
    }
  }

  private func validateImportRequest(_ request: PlanningSwiftDataImportRequest) throws {
    let validation = PlanningSwiftDataMigrationContractValidator.validateImportRequest(request)
    guard validation.ok else {
      throw repositoryError(.aggregateInvalid, goalId: request.aggregate.id)
    }
  }

  private func validateImportDestinationEmpty(_ incoming: PlanningSwiftDataRecordSet) throws {
    var storedIDs = Set(try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningRoadmapRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningStageRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningQuestRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningMilestoneRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningStepRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningPositioningSessionRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningAIGenerationRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningEventRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningUserCorrectionRecord>()).map(\.id))
    storedIDs.formUnion(try modelContext.fetch(FetchDescriptor<PlanningTodayActionLinkRecord>()).map(\.id))
    guard Set(ownedRecordIDs(incoming)).isDisjoint(with: storedIDs)
    else { throw repositoryError(.integrityMismatch, goalId: incoming.root.id) }
  }

  private func visibleRoadmapVersions(
    _ versions: [PlanningRoadmapVersionRecord],
    rootVersionIds: [String]?,
    roadmaps: [PlanningRoadmapRecord],
    activeVersionId: String?
  ) -> [PlanningRoadmapVersionRecord] {
    if let rootVersionIds { return versions.filter { Set(rootVersionIds).contains($0.id) } }
    let byID = Dictionary(uniqueKeysWithValues: versions.map { ($0.id, $0) })
    var visible = Set(roadmaps.map(\.versionId))
    if let activeVersionId { visible.insert(activeVersionId) }
    var pending = Array(visible)
    while let id = pending.popLast() {
      guard let parent = byID[id]?.parentVersionId, !visible.contains(parent) else { continue }
      visible.insert(parent)
      pending.append(parent)
    }
    return versions.filter { visible.contains($0.id) }
  }

  private func currentMigrationRecord() throws -> PlanningMigrationRecord? {
    let records = try modelContext.fetch(FetchDescriptor<PlanningMigrationRecord>())
    guard records.count <= 1 else { throw repositoryError(.storeCorrupted) }
    return records.first
  }

  private func rollbackAndRefetchCurrentMigrationRecord() throws {
    modelContext.rollback()
    do {
      _ = try currentMigrationRecord()
    } catch {
      throw repositoryError(.storeCorrupted)
    }
  }

  private func makeMigrationRecord(_ ledger: PlanningSwiftDataMigrationLedger) throws
    -> PlanningMigrationRecord
  {
    try PlanningMigrationRecord(
      id: ledger.migrationId,
      metadata: PlanningSwiftDataRecordMetadataValues(
        schemaVersion: ledger.schemaVersion, entityVersion: 1,
        createdAt: ledger.preparedAt, updatedAt: ledger.preparedAt,
        migrationId: ledger.migrationId),
      selectedGoalId: ledger.selectedGoalId,
      status: ledger.status.rawValue,
      sourceFingerprint: ledger.sourceFingerprint,
      destinationFingerprint: ledger.destinationFingerprint,
      candidateSetFingerprint: ledger.candidateSetFingerprint,
      payload: try encodeLedger(ledger))
  }

  private func encodeLedger(_ ledger: PlanningSwiftDataMigrationLedger) throws -> Data {
    guard var object = try JSONSerialization.jsonObject(
      with: JSONEncoder().encode(ledger)) as? [String: Any]
    else { throw repositoryError(.ioOperationFailed, goalId: ledger.selectedGoalId) }
    for key in ["verifiedAt", "completedAt", "failure", "conflict"]
    where object[key] == nil { object[key] = NSNull() }
    return try JSONSerialization.data(
      withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
  }

  private func decodeLedger(_ record: PlanningMigrationRecord) throws
    -> PlanningSwiftDataMigrationLedger
  {
    do {
      guard var object = try JSONSerialization.jsonObject(with: record.payload)
        as? [String: Any]
      else { throw repositoryError(.storeCorrupted, goalId: record.selectedGoalId) }
      guard object["contractType"] == nil else {
        throw repositoryError(.storeCorrupted, goalId: record.selectedGoalId)
      }
      object["contractType"] = "migrationLedger"
      let rawValidation = PlanningSwiftDataMigrationContractValidator.validatePayload(object)
      guard rawValidation.ok else {
        throw repositoryError(.storeCorrupted, goalId: record.selectedGoalId)
      }
      let ledger = try JSONDecoder().decode(
        PlanningSwiftDataMigrationLedger.self, from: record.payload)
      let validation = PlanningSwiftDataMigrationContractValidator.validateMigrationLedger(ledger)
      let expectedUpdatedAt: String?
      switch ledger.status {
      case .started, .failed: expectedUpdatedAt = ledger.preparedAt
      case .completed, .conflict: expectedUpdatedAt = ledger.completedAt
      }
      guard validation.ok,
        ledger.migrationId == record.id,
        record.migrationId == ledger.migrationId,
        record.schemaVersion == ledger.schemaVersion,
        record.entityVersion == 1,
        record.createdAt == ledger.preparedAt,
        record.updatedAt == expectedUpdatedAt,
        ledger.selectedGoalId == record.selectedGoalId,
        ledger.status.rawValue == record.status,
        ledger.sourceFingerprint == record.sourceFingerprint,
        ledger.destinationFingerprint == record.destinationFingerprint,
        ledger.candidateSetFingerprint == record.candidateSetFingerprint
      else { throw repositoryError(.storeCorrupted, goalId: record.selectedGoalId) }
      return ledger
    } catch let error as PlanningPersistenceError {
      throw error
    } catch {
      throw repositoryError(.storeCorrupted, goalId: record.selectedGoalId)
    }
  }

  private func preparedReceipt(_ ledger: PlanningSwiftDataMigrationLedger)
    -> PlanningSwiftDataImportReceipt
  {
    PlanningSwiftDataImportReceipt(
      kind: "prepared", migrationId: ledger.migrationId,
      destinationFingerprint: ledger.destinationFingerprint,
      ownedRecordIds: ledger.ownedRecordIds, verifiedFingerprint: nil,
      verificationContext: nil, completedFingerprint: nil,
      discardedOwnedRecordIds: nil, retryAllowed: nil)
  }

  private func completedReceipt(_ ledger: PlanningSwiftDataMigrationLedger)
    -> PlanningSwiftDataImportReceipt
  {
    PlanningSwiftDataImportReceipt(
      kind: "completed", migrationId: ledger.migrationId,
      destinationFingerprint: nil, ownedRecordIds: nil,
      verifiedFingerprint: ledger.destinationFingerprint,
      verificationContext: nil,
      completedFingerprint: ledger.destinationFingerprint,
      discardedOwnedRecordIds: nil, retryAllowed: nil)
  }

  private func ownedRecordIDs(_ records: PlanningSwiftDataRecordSet) -> [String] {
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
    return ids.sorted(by: codepointLess)
  }

  private func deleteAggregateRowsOwned(by migrationId: String) throws -> [String] {
    var ids: [String] = []
    for record in try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningRoadmapRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningStageRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningQuestRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningMilestoneRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningStepRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningPositioningSessionRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningAIGenerationRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningEventRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningUserCorrectionRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningTodayActionLinkRecord>())
    where record.migrationId == migrationId { ids.append(record.id); modelContext.delete(record) }
    return ids.sorted(by: codepointLess)
  }

  private func hasRowsOwned(
    by migrationId: String,
    ignoringMigrationRecordID: String? = nil
  ) throws -> Bool {
    try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningRoadmapRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningStageRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningQuestRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningMilestoneRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningStepRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningPositioningSessionRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningAIGenerationRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningEventRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningUserCorrectionRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningTodayActionLinkRecord>()).contains { $0.migrationId == migrationId }
      || modelContext.fetch(FetchDescriptor<PlanningMigrationRecord>()).contains {
        $0.migrationId == migrationId && $0.id != ignoringMigrationRecordID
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

  private func deleteCurrentRowsForGoal(_ goalId: String) throws {
    let goals = try modelContext.fetch(FetchDescriptor<PlanningGoalRecord>()).filter {
      $0.id == goalId
    }
    let roadmaps = try modelContext.fetch(FetchDescriptor<PlanningRoadmapRecord>()).filter {
      $0.goalId == goalId
    }
    let roadmapIDs = Set(roadmaps.map(\.id))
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
    for record in goals { modelContext.delete(record) }
    for record in roadmaps { modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningStageRecord>()).filter({
      roadmapIDs.contains($0.roadmapId)
    }) { modelContext.delete(record) }
    for record in quests { modelContext.delete(record) }
    for record in milestones { modelContext.delete(record) }
    for record in steps { modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningPositioningSessionRecord>())
      .filter({ $0.goalId == goalId }) { modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningAIGenerationRecord>()).filter({
      $0.goalId == goalId
    }) { modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningUserCorrectionRecord>()).filter({
      $0.goalId == goalId
    }) { modelContext.delete(record) }
    for record in try modelContext.fetch(FetchDescriptor<PlanningTodayActionLinkRecord>()).filter({
      stepIDs.contains($0.stepId)
    }) { modelContext.delete(record) }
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
      && lhs.updatedAt == rhs.updatedAt
  }

  private func eventAggregateVersion(_ value: PlanningJSONValue) -> Int? {
    guard case .object(let object) = value, case .number(let raw)? = object["aggregateVersion"],
      raw.isFinite, raw.rounded() == raw
    else { return nil }
    return Int(raw)
  }

  private func terminalCommandIDs(_ aggregate: PlanningContractAggregate) -> Set<String> {
    Set(aggregate.events.compactMap { value in
      guard case .object(let object) = value,
        eventAggregateVersion(value) == aggregate.aggregateVersion,
        case .string(let commandId)? = object["commandId"]
      else { return nil }
      return commandId
    })
  }

  private func processedCommandReceipt(_ request: PlanningSaveRequest) throws
    -> PlanningCommitReceipt?
  {
    let commands = terminalCommandIDs(request.aggregate)
    guard !commands.isEmpty else { return nil }
    let checkpoints = try modelContext.fetch(FetchDescriptor<PlanningEventRecord>()).filter {
      $0.aggregateId == request.aggregate.id && PlanningSwiftDataCodec.isCheckpointRecord($0)
    }
    var commandWasProcessed = false
    for checkpoint in checkpoints {
      guard let contents = try? PlanningSwiftDataCodec.checkpointContents(checkpoint) else {
        continue
      }
      let aggregate = contents.aggregate
      if !commands.isDisjoint(with: aggregate.processedCommandIds) {
        commandWasProcessed = true
      }
      guard aggregate == request.aggregate else { continue }
      do {
        let persisted = try validatedCheckpointRecordSet(checkpoint)
        guard try PlanningSwiftDataCodec.fingerprint(persisted) == contents.recordFingerprint else {
          throw repositoryError(.storeCorrupted, goalId: request.aggregate.id)
        }
      } catch let error as PlanningPersistenceError {
        throw error
      } catch {
        throw repositoryError(.storeCorrupted, goalId: request.aggregate.id)
      }
      return PlanningCommitReceipt(
        goalId: aggregate.id,
        storedVersion: aggregate.aggregateVersion,
        commitHash: contents.recordFingerprint,
        committedAt: checkpoint.updatedAt,
        warnings: [])
    }
    if commandWasProcessed {
      throw repositoryError(.integrityMismatch, goalId: request.aggregate.id)
    }
    return nil
  }

  private func validatedCheckpointRecordSet(_ checkpoint: PlanningEventRecord) throws
    -> PlanningSwiftDataRecordSet
  {
    let contents = try PlanningSwiftDataCodec.checkpointContents(checkpoint)
    var records = try PlanningSwiftDataCodec.encode(
      contents.aggregate, migrationId: checkpoint.migrationId)
    let storedVersions = Dictionary(
      uniqueKeysWithValues: try modelContext.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())
        .map { ($0.id, $0) })
    let storedEvents = Dictionary(
      uniqueKeysWithValues: try modelContext.fetch(FetchDescriptor<PlanningEventRecord>())
        .map { ($0.id, $0) })
    records.roadmapVersions = try records.roadmapVersions.map { record in
      guard let stored = storedVersions[record.id] else {
        throw PlanningSwiftDataCodecError.danglingReference
      }
      return stored
    }
    records.events = try records.events.map { record in
      if PlanningSwiftDataCodec.isCheckpointRecord(record) { return checkpoint }
      guard let stored = storedEvents[record.id] else {
        throw PlanningSwiftDataCodecError.danglingReference
      }
      return stored
    }
    guard try PlanningSwiftDataCodec.decode(records) == contents.aggregate,
      try PlanningSwiftDataCodec.fingerprint(records) == contents.recordFingerprint
    else { throw PlanningSwiftDataCodecError.checkpointMismatch }
    return records
  }

  private func commitContext() throws {
    try modelContext.save()
  }

  private func recordPersistenceFailure(goalId: String, reason: String) async {
    do {
      try await recordGovernanceAudit(
        .persistenceFailure, goalId: goalId, inputVersion: nil,
        outputVersion: nil, status: .failed, reason: reason)
    } catch {
      // The business operation has already failed. Audit unavailability is not
      // converted into a successful result or an automatic retry.
    }
  }

  private func recordGovernanceAudit(
    _ eventType: GovernanceAuditEventType,
    goalId: String,
    inputVersion: Int?,
    outputVersion: Int?,
    status: GovernanceAuditResultStatus,
    reason: String,
    causationId: String? = nil
  ) async throws {
    let now = ISO8601DateFormatter().string(from: Date())
    _ = try await governanceAudit.record(GovernanceAuditDraft(
      eventId: UUID().uuidString, eventType: eventType, occurredAt: now,
      actorType: .system, actorReference: "planning-repository",
      sessionId: "planning-persistence", requestId: UUID().uuidString,
      correlationId: goalId, causationId: causationId,
      inputVersion: inputVersion, outputVersion: outputVersion,
      resultStatus: status, reasonCode: reason, source: "planning_swiftdata_repository",
      metadata: ["entityType": "planning_goal", "entityReference": goalId]
    ))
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
