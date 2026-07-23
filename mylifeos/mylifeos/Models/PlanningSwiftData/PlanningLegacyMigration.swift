import CryptoKit
import Foundation

protocol PlanningLegacyFileSourcePort: Sendable {
  func scan(
    legacySemanticIdentity: PlanningSwiftDataSemanticIdentity?,
    persistedSelection: PlanningLegacyFilePersistedSelection?
  ) async throws -> PlanningLegacyFileSelection
  func fallbackRepository() async -> any PlanningAggregateRepository
}

extension PlanningLegacyFileSource: PlanningLegacyFileSourcePort {}

protocol PlanningLegacyUserDefaultsSourcePort: Sendable {
  @MainActor func scan() async -> PlanningLegacyUserDefaultsMapping
}

extension PlanningLegacyUserDefaultsSource: PlanningLegacyUserDefaultsSourcePort {}

protocol PlanningLegacyMigrationRunning: Sendable {
  @MainActor func runForBootstrap() async throws -> PlanningLegacyMigrationBootstrapRun
}

protocol PlanningLegacyMigrationPlanning: Sendable {
  func makeImportRequest(
    source: PlanningSwiftDataSourceDescriptor,
    aggregate: PlanningContractAggregate,
    migrationId: String,
    migrationEventId: String,
    timestamp: String
  ) throws -> PlanningSwiftDataImportRequest
  func planTransition(
    ledger: PlanningSwiftDataMigrationLedger?,
    request: PlanningSwiftDataImportRequest
  ) -> PlanningLegacyMigrationTransitionPlan
}

protocol PlanningLegacyMigrationClock: Sendable {
  func now() -> String
}

protocol PlanningLegacyMigrationIDProviding: Sendable {
  func migrationId(for source: PlanningSwiftDataSourceDescriptor) -> String
  func migrationEventId(migrationId: String, goalId: String) -> String
}

nonisolated enum PlanningLegacyMigrationInterruptionPoint: String, Equatable, Sendable {
  case beforeTransactionA = "before_transaction_a"
  case afterTransactionA = "after_transaction_a"
  case duringFreshVerification = "during_fresh_context_verification"
  case beforeTransactionB = "before_transaction_b"
  case afterTransactionB = "after_transaction_b"
  case afterFailureLedger = "after_failure_ledger"
}

nonisolated struct PlanningLegacyMigrationInterruption: Error, Equatable, Sendable {
  let point: PlanningLegacyMigrationInterruptionPoint
}

nonisolated struct PlanningLegacyMigrationConflict: Equatable, Sendable {
  let code: String
  let migrationId: String?
  let selectedGoalId: String?
  let candidateSourceIds: [String]
  let candidateSetFingerprint: String?
  let observedSourceFingerprint: String?
  let blocking: Bool
  let readOnly: Bool
  let overwriteAllowed: Bool
}

nonisolated struct PlanningLegacyReconciliationWarning: Equatable, Sendable {
  let code: String
  let selectedSourceId: String
  let legacySourceId: String
  let blocking: Bool
  let retainedReadOnly: Bool
}

nonisolated enum PlanningLegacyMigrationOutcome: Equatable, Sendable {
  case completed(
    migrationId: String,
    selectedGoalId: String,
    sourceKind: PlanningSwiftDataLegacySourceKind,
    legacyReconciliationWarning: PlanningLegacyReconciliationWarning?
  )
  case alreadyCompleted(
    migrationId: String,
    selectedGoalId: String,
    sourceKind: PlanningSwiftDataLegacySourceKind,
    legacyReconciliationWarning: PlanningLegacyReconciliationWarning?
  )
  case noEligibleSource(completedFileGoalIds: [String])
  case sourceConflict(PlanningLegacyMigrationConflict)
  case sourceUnavailable(PlanningSwiftDataRedactedError)
  case failed(PlanningSwiftDataRedactedError)
}

nonisolated enum PlanningLegacySelectedFallbackEvidence: Sendable {
  case file(
    descriptor: PlanningSwiftDataSourceDescriptor,
    repository: any PlanningAggregateRepository
  )
  case userDefaults(
    descriptor: PlanningSwiftDataSourceDescriptor,
    repository: any PlanningAggregateRepository
  )
}

nonisolated enum PlanningLegacyReadOnlyRecoveryEvidence: Sendable {
  case priorSource(repository: PlanningLegacyReadOnlyRepository)
}

nonisolated struct PlanningLegacyMigrationBootstrapRun: Sendable {
  let outcome: PlanningLegacyMigrationOutcome
  let selectedFallbackEvidence: PlanningLegacySelectedFallbackEvidence?
  let readOnlyRecoveryEvidence: PlanningLegacyReadOnlyRecoveryEvidence?
}

nonisolated enum PlanningLegacyMigrationPlanningError: Error, Equatable, Sendable {
  case unsupportedSource
  case invalidUserDefaultsBaseline
  case invalidTimestamp
  case contractRejected([String])
}

nonisolated enum PlanningLegacyMigrationTransitionPlan: Equatable, Sendable {
  case start
  case candidateSetDrift
  case completedNoOp
  case recordCompletedSourceConflict
  case conflictNoOp
  case resumeFailedCleanup
  case retryFailed
  case restartChangedStarted
  case resumeStarted
  case contractRejected(String)

  var actionName: String {
    switch self {
    case .start: return "start"
    case .candidateSetDrift: return "candidateSetDrift"
    case .completedNoOp: return "completedNoOp"
    case .recordCompletedSourceConflict: return "recordCompletedSourceConflict"
    case .conflictNoOp: return "conflictNoOp"
    case .resumeFailedCleanup: return "resumeFailedCleanup"
    case .retryFailed: return "retryFailed"
    case .restartChangedStarted: return "restartChangedStarted"
    case .resumeStarted: return "resumeStarted"
    case .contractRejected: return "contractRejected"
    }
  }
}

nonisolated struct PlanningLegacyMigrationPlanner: PlanningLegacyMigrationPlanning {
  func makeImportRequest(
    source: PlanningSwiftDataSourceDescriptor,
    aggregate: PlanningContractAggregate,
    migrationId: String,
    migrationEventId: String,
    timestamp: String
  ) throws -> PlanningSwiftDataImportRequest {
    guard validTimestamp(timestamp) else {
      throw PlanningLegacyMigrationPlanningError.invalidTimestamp
    }
    let prepared: (source: PlanningSwiftDataSourceDescriptor, aggregate: PlanningContractAggregate)
    switch source.sourceKind {
    case .fileRepository:
      prepared = (source, aggregate)
    case .userDefaultsExpedition:
      guard aggregate.aggregateVersion == 1, aggregate.events.isEmpty else {
        throw PlanningLegacyMigrationPlanningError.invalidUserDefaultsBaseline
      }
      let event = migrationEvent(
        id: migrationEventId,
        migrationId: migrationId,
        aggregate: aggregate,
        timestamp: timestamp)
      let migrated = copy(
        aggregate,
        goal: copyGoal(aggregate.goal, updatedAt: timestamp),
        events: [event])
      let eventHistoryFingerprint = sha256(
        try canonicalEncoder.encode(migrated.events))
      prepared = (
        PlanningSwiftDataSourceDescriptor(
          schemaVersion: source.schemaVersion,
          sourceKind: source.sourceKind,
          sourceId: source.sourceId,
          sourceFingerprint: source.sourceFingerprint,
          candidateSetFingerprint: source.candidateSetFingerprint,
          eventHistoryFingerprint: eventHistoryFingerprint,
          eventCount: 1,
          lastEventAggregateVersion: 1,
          goalId: source.goalId,
          goalStatus: source.goalStatus,
          aggregateVersion: source.aggregateVersion,
          validity: source.validity,
          semanticIdentity: source.semanticIdentity),
        migrated)
    case .verifiedSwiftData:
      throw PlanningLegacyMigrationPlanningError.unsupportedSource
    }

    let destination = try PlanningSwiftDataCodec.fingerprint(
      PlanningSwiftDataCodec.encode(prepared.aggregate, migrationId: migrationId))
    let request = PlanningSwiftDataImportRequest(
      schemaVersion: "1.0.0",
      migrationId: migrationId,
      source: prepared.source,
      aggregate: prepared.aggregate,
      expectedDestinationFingerprint: destination,
      rowOwnershipField: "migrationId")
    let validation = PlanningSwiftDataMigrationContractValidator.validateImportRequest(request)
    guard validation.ok else {
      throw PlanningLegacyMigrationPlanningError.contractRejected(validation.errors)
    }
    return request
  }

  func planTransition(
    ledger: PlanningSwiftDataMigrationLedger?,
    request: PlanningSwiftDataImportRequest
  ) -> PlanningLegacyMigrationTransitionPlan {
    guard PlanningSwiftDataMigrationContractValidator.validateImportRequest(request).ok else {
      return .contractRejected("IMPORT_REQUEST_INVALID")
    }
    guard let ledger else { return .start }
    guard PlanningSwiftDataMigrationContractValidator.validateMigrationLedger(ledger).ok else {
      return .contractRejected("MIGRATION_LEDGER_INVALID")
    }
    guard ledger.migrationId == request.migrationId,
      ledger.selectedGoalId == request.aggregate.id
    else {
      return .contractRejected("MIGRATION_LEDGER_BINDING_MISMATCH")
    }
    if ledger.candidateSetFingerprint != request.source.candidateSetFingerprint {
      return .candidateSetDrift
    }
    switch ledger.status {
    case .completed:
      if ledger.sourceFingerprint != request.source.sourceFingerprint {
        return .recordCompletedSourceConflict
      }
      return ledger.destinationFingerprint == request.expectedDestinationFingerprint
        ? .completedNoOp : .contractRejected("MIGRATION_LEDGER_BINDING_MISMATCH")
    case .conflict:
      return .conflictNoOp
    case .failed:
      return ledger.ownedRecordIds.isEmpty ? .retryFailed : .resumeFailedCleanup
    case .started:
      if ledger.sourceFingerprint != request.source.sourceFingerprint {
        return .restartChangedStarted
      }
      return ledger.destinationFingerprint == request.expectedDestinationFingerprint
        ? .resumeStarted : .contractRejected("MIGRATION_LEDGER_BINDING_MISMATCH")
    }
  }

  private func copy(
    _ value: PlanningContractAggregate,
    goal: PlanningContractGoal? = nil,
    events: [PlanningJSONValue]
  ) -> PlanningContractAggregate {
    PlanningContractAggregate(
      id: value.id,
      schemaVersion: value.schemaVersion,
      aggregateVersion: value.aggregateVersion,
      goal: goal ?? value.goal,
      roadmapVersions: value.roadmapVersions,
      roadmaps: value.roadmaps,
      stages: value.stages,
      quests: value.quests,
      milestones: value.milestones,
      steps: value.steps,
      positioningSessions: value.positioningSessions,
      aiGenerations: value.aiGenerations,
      userCorrections: value.userCorrections,
      events: events,
      todayActionLinks: value.todayActionLinks,
      processedCommandIds: value.processedCommandIds)
  }

  private func copyGoal(
    _ value: PlanningContractGoal,
    updatedAt: String
  ) -> PlanningContractGoal {
    PlanningContractGoal(
      id: value.id, schemaVersion: value.schemaVersion,
      entityVersion: value.entityVersion, createdAt: value.createdAt,
      updatedAt: updatedAt, originalText: value.originalText,
      normalizedText: value.normalizedText,
      successDefinition: value.successDefinition, deadline: value.deadline,
      optionalContext: value.optionalContext, status: value.status,
      activeRoadmapVersionId: value.activeRoadmapVersionId)
  }

  private func migrationEvent(
    id: String,
    migrationId: String,
    aggregate: PlanningContractAggregate,
    timestamp: String
  ) -> PlanningJSONValue {
    .object([
      "id": .string(id),
      "schemaVersion": .string("1.0.0"),
      "entityVersion": .number(1),
      "createdAt": .string(timestamp),
      "updatedAt": .string(timestamp),
      "aggregateId": .string(aggregate.id),
      "aggregateVersion": .number(1),
      "commandId": .string(migrationId),
      "actor": .string("system"),
      "eventType": .string("legacy_planning_migrated"),
      "entityType": .string("goal"),
      "entityId": .string(aggregate.id),
      "fromStatus": .null,
      "toStatus": .string(aggregate.goal.status.rawValue),
      "payload": .object([
        "migrationId": .string(migrationId),
        "sourceKind": .string(PlanningSwiftDataLegacySourceKind.userDefaultsExpedition.rawValue),
      ]),
      "occurredAt": .string(timestamp),
    ])
  }

  private var canonicalEncoder: JSONEncoder {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return encoder
  }

  private func sha256(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
  }

  private func validTimestamp(_ value: String) -> Bool {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    guard let date = formatter.date(from: value) else { return false }
    return formatter.string(from: date) == value
  }
}

nonisolated struct PlanningLegacySystemMigrationClock: PlanningLegacyMigrationClock {
  func now() -> String {
    ISO8601DateFormatter.string(
      from: Date(),
      timeZone: TimeZone(secondsFromGMT: 0)!,
      formatOptions: [.withInternetDateTime, .withFractionalSeconds])
  }
}

nonisolated struct PlanningLegacyStableMigrationIDs: PlanningLegacyMigrationIDProviding {
  func migrationId(for source: PlanningSwiftDataSourceDescriptor) -> String {
    "planning-legacy-\(hash(source.sourceId))"
  }

  func migrationEventId(migrationId: String, goalId: String) -> String {
    "planning-migration-event-\(hash("\(migrationId):\(goalId)"))"
  }

  private func hash(_ value: String) -> String {
    SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
  }
}

struct PlanningLegacyMigrationOrchestrator: PlanningLegacyMigrationRunning {
  private enum DiscardOutcome {
    case valid
    case invalidReceipt
    case storeCorrupted
    case operationFailed
  }

  private enum LedgerReadOutcome {
    case loaded(PlanningSwiftDataMigrationLedger?)
    case invalid
    case storeCorrupted
    case operationFailed
  }

  private let fileSource: any PlanningLegacyFileSourcePort
  private let userDefaultsSource: any PlanningLegacyUserDefaultsSourcePort
  private let planner: any PlanningLegacyMigrationPlanning
  private let importer: any PlanningMigrationImporting
  private let clock: any PlanningLegacyMigrationClock
  private let idProvider: any PlanningLegacyMigrationIDProviding

  init(
    fileSource: any PlanningLegacyFileSourcePort,
    userDefaultsSource: any PlanningLegacyUserDefaultsSourcePort,
    planner: any PlanningLegacyMigrationPlanning,
    importer: any PlanningMigrationImporting,
    clock: any PlanningLegacyMigrationClock,
    idProvider: any PlanningLegacyMigrationIDProviding
  ) {
    self.fileSource = fileSource
    self.userDefaultsSource = userDefaultsSource
    self.planner = planner
    self.importer = importer
    self.clock = clock
    self.idProvider = idProvider
  }

  @MainActor
  func run() async throws -> PlanningLegacyMigrationOutcome {
    try await execute().outcome
  }

  @MainActor
  func runForBootstrap() async throws -> PlanningLegacyMigrationBootstrapRun {
    try await execute()
  }

  @MainActor
  private func execute() async throws -> PlanningLegacyMigrationBootstrapRun {
    let ledger: PlanningSwiftDataMigrationLedger?
    switch try await readLedger() {
    case let .loaded(value):
      ledger = value
    case .invalid:
      return bootstrapRun(storeCorrupted())
    case .storeCorrupted:
      return bootstrapRun(.failed(redacted(
        code: "MIGRATION_STORE_CORRUPTED",
        messageKey: "planning.migration.store_corrupted",
        retryable: false)))
    case .operationFailed:
      return bootstrapRun(.failed(redacted(
        code: "MIGRATION_LEDGER_READ_FAILED",
        messageKey: "planning.migration.ledger_read_failed",
        retryable: false)))
    }

    let userDefaultsMapping = await userDefaultsSource.scan()
    let userDefaultsDescriptor: PlanningSwiftDataSourceDescriptor?
    if case let .mapped(descriptor, _) = userDefaultsMapping {
      userDefaultsDescriptor = descriptor
    } else {
      userDefaultsDescriptor = nil
    }
    let persistedSelection: PlanningLegacyFilePersistedSelection?
    let userDefaultsMigrationId = userDefaultsDescriptor.map(idProvider.migrationId)
    if let ledger,
      ledger.status == .started || ledger.status == .failed,
      ledger.migrationId != userDefaultsMigrationId
    {
      persistedSelection = PlanningLegacyFilePersistedSelection(
        selectedGoalId: ledger.selectedGoalId,
        candidateSetFingerprint: ledger.candidateSetFingerprint)
    } else {
      persistedSelection = nil
    }

    let fileSelection: PlanningLegacyFileSelection
    do {
      fileSelection = try await fileSource.scan(
        legacySemanticIdentity: userDefaultsDescriptor?.semanticIdentity,
        persistedSelection: persistedSelection)
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch let interruption as PlanningLegacyMigrationInterruption {
      throw interruption
    } catch let error as PlanningPersistenceError where error.code == .storeCorrupted {
      return bootstrapRun(storeCorrupted())
    } catch {
      return bootstrapRun(.sourceUnavailable(redacted(
        code: "FILE_SOURCE_UNAVAILABLE",
        messageKey: "planning.migration.file_source_unavailable")))
    }

    switch fileSelection {
    case let .selected(descriptor, aggregate, _):
      let warning = reconciliationWarning(
        selected: descriptor, userDefaultsDescriptor: userDefaultsDescriptor)
      let outcome = try await migrate(
        descriptor: descriptor, aggregate: aggregate, ledger: ledger, warning: warning)
      let repository = await fileSource.fallbackRepository()
      return bootstrapRun(
        outcome,
        evidence: .file(
          descriptor: descriptor,
          repository: repository),
        recoveryEvidence: recoveryEvidence(for: outcome, repository: repository))
    case let .selectionConflict(candidateSourceIds, candidateSetFingerprint, _):
      let outcome = PlanningLegacyMigrationOutcome.sourceConflict(selectionConflict(
        code: "SOURCE_SELECTION_CONFLICT", ledger: ledger,
        candidateSourceIds: candidateSourceIds,
        candidateSetFingerprint: candidateSetFingerprint))
      return bootstrapRun(
        outcome,
        recoveryEvidence: .priorSource(
          repository: PlanningLegacyReadOnlyRepository(
            repository: await fileSource.fallbackRepository())))
    case let .candidateSetDrift(
      persistedSelectedGoalId, _, observedCandidateSetFingerprint, candidateSourceIds):
      let outcome = PlanningLegacyMigrationOutcome.sourceConflict(
        PlanningLegacyMigrationConflict(
          code: "CANDIDATE_SET_DRIFT",
          migrationId: ledger?.migrationId,
          selectedGoalId: persistedSelectedGoalId,
          candidateSourceIds: candidateSourceIds,
          candidateSetFingerprint: observedCandidateSetFingerprint,
          observedSourceFingerprint: nil,
          blocking: true, readOnly: true, overwriteAllowed: false))
      return bootstrapRun(
        outcome,
        recoveryEvidence: .priorSource(
          repository: PlanningLegacyReadOnlyRepository(
            repository: await fileSource.fallbackRepository())))
    case let .noEligible(completedGoalIds):
      switch userDefaultsMapping {
      case let .mapped(descriptor, aggregate):
        let outcome = try await migrate(
          descriptor: descriptor, aggregate: aggregate, ledger: ledger, warning: nil)
        let repository = PlanningLegacyReadOnlyRepository(mapping: userDefaultsMapping)
        return bootstrapRun(
          outcome,
          evidence: .userDefaults(
            descriptor: descriptor,
            repository: repository),
          recoveryEvidence: recoveryEvidence(for: outcome, repository: repository))
      case .conflict:
        return bootstrapRun(.sourceConflict(selectionConflict(
          code: "USER_DEFAULTS_MAPPING_CONFLICT", ledger: ledger,
          candidateSourceIds: [], candidateSetFingerprint: nil)))
      case .unavailable:
        return bootstrapRun(.sourceUnavailable(redacted(
          code: "USER_DEFAULTS_SOURCE_UNAVAILABLE",
          messageKey: "planning.migration.source_unavailable")))
      case .absent:
        if let ledger {
          if ledger.status == .conflict {
            return bootstrapRun(.sourceConflict(conflictOutcome(ledger)))
          }
          return bootstrapRun(.sourceConflict(selectionConflict(
            code: "MIGRATION_SOURCE_MISSING", ledger: ledger,
            candidateSourceIds: [], candidateSetFingerprint: nil)))
        }
        return bootstrapRun(.noEligibleSource(completedFileGoalIds: completedGoalIds))
      }
    }
  }

  private func bootstrapRun(
    _ outcome: PlanningLegacyMigrationOutcome,
    evidence: PlanningLegacySelectedFallbackEvidence? = nil,
    recoveryEvidence: PlanningLegacyReadOnlyRecoveryEvidence? = nil
  ) -> PlanningLegacyMigrationBootstrapRun {
    let allowedEvidence: PlanningLegacySelectedFallbackEvidence?
    switch outcome {
    case .completed, .failed:
      allowedEvidence = evidence
    case .alreadyCompleted, .noEligibleSource, .sourceConflict, .sourceUnavailable:
      allowedEvidence = nil
    }
    let allowedRecoveryEvidence: PlanningLegacyReadOnlyRecoveryEvidence?
    if case .sourceConflict = outcome {
      allowedRecoveryEvidence = recoveryEvidence
    } else {
      allowedRecoveryEvidence = nil
    }
    return PlanningLegacyMigrationBootstrapRun(
      outcome: outcome,
      selectedFallbackEvidence: allowedEvidence,
      readOnlyRecoveryEvidence: allowedRecoveryEvidence)
  }

  private func recoveryEvidence(
    for outcome: PlanningLegacyMigrationOutcome,
    repository: any PlanningAggregateRepository
  ) -> PlanningLegacyReadOnlyRecoveryEvidence? {
    guard case let .sourceConflict(conflict) = outcome,
      conflict.code != "COMPLETED_SOURCE_CHANGED"
    else { return nil }
    return .priorSource(repository: PlanningLegacyReadOnlyRepository(repository: repository))
  }

  @MainActor
  private func migrate(
    descriptor: PlanningSwiftDataSourceDescriptor,
    aggregate: PlanningContractAggregate,
    ledger: PlanningSwiftDataMigrationLedger?,
    warning: PlanningLegacyReconciliationWarning?
  ) async throws -> PlanningLegacyMigrationOutcome {
    let request: PlanningSwiftDataImportRequest
    do {
      let migrationId = idProvider.migrationId(for: descriptor)
      let timestamp = descriptor.sourceKind == .userDefaultsExpedition
        ? ledger?.preparedAt ?? clock.now()
        : aggregate.goal.updatedAt
      request = try planner.makeImportRequest(
        source: descriptor, aggregate: aggregate, migrationId: migrationId,
        migrationEventId: idProvider.migrationEventId(
          migrationId: migrationId, goalId: aggregate.id),
        timestamp: timestamp)
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch {
      return .failed(redacted(
        code: "MIGRATION_PLAN_REJECTED",
        messageKey: "planning.migration.plan_rejected"))
    }

    switch planner.planTransition(ledger: ledger, request: request) {
    case .start:
      return try await start(request: request, warning: warning)
    case .candidateSetDrift:
      return .sourceConflict(selectionConflict(
        code: "CANDIDATE_SET_DRIFT", ledger: ledger,
        candidateSourceIds: [request.source.sourceId],
        candidateSetFingerprint: request.source.candidateSetFingerprint))
    case .completedNoOp:
      guard let ledger else { return invalidPlanState() }
      return .alreadyCompleted(
        migrationId: ledger.migrationId, selectedGoalId: ledger.selectedGoalId,
        sourceKind: request.source.sourceKind, legacyReconciliationWarning: warning)
    case .recordCompletedSourceConflict:
      guard let ledger else { return invalidPlanState() }
      return try await recordCompletedConflict(ledger: ledger, descriptor: request.source)
    case .conflictNoOp:
      guard let ledger else { return invalidPlanState() }
      return .sourceConflict(conflictOutcome(ledger))
    case .resumeFailedCleanup:
      guard let ledger else { return invalidPlanState() }
      return try await resumeFailedCleanup(ledger: ledger)
    case .retryFailed:
      guard let ledger else { return invalidPlanState() }
      switch try await discard(ledger: ledger) {
      case .valid:
        return try await start(request: request, warning: warning)
      case .invalidReceipt:
        return .failed(redacted(
          code: "INVALID_DISCARDED_RECEIPT",
          messageKey: "planning.migration.invalid_discarded_receipt"))
      case .storeCorrupted:
        return storeCorrupted()
      case .operationFailed:
        return .failed(redacted(
          code: "MIGRATION_CLEANUP_FAILED",
          messageKey: "planning.migration.cleanup_failed"))
      }
    case .restartChangedStarted:
      guard let ledger else { return invalidPlanState() }
      let failure = redacted(
        code: "UNCOMPLETED_SOURCE_CHANGED",
        messageKey: "planning.migration.uncompleted_source_changed")
      let recorded = try await cleanupAndRecordFailure(ledger: ledger, failure: failure)
      guard case .failed(let recordedFailure) = recorded,
        recordedFailure == failure
      else { return recorded }
      let failedLedger: PlanningSwiftDataMigrationLedger
      switch try await readLedger() {
      case let .loaded(value):
        guard let value,
          value.status == .failed,
          value == failedLedgerBinding(from: ledger, failure: failure)
        else { return invalidPlanState(code: "MIGRATION_FAILED_RETRY_BLOCKED") }
        failedLedger = value
      case .invalid:
        return storeCorrupted()
      case .storeCorrupted:
        return storeCorrupted()
      case .operationFailed:
        return ledgerReadFailed()
      }
      switch try await discard(ledger: failedLedger) {
      case .valid:
        break
      case .storeCorrupted:
        return storeCorrupted()
      case .invalidReceipt, .operationFailed:
        return invalidPlanState(code: "MIGRATION_FAILED_RETRY_BLOCKED")
      }
      return try await start(request: request, warning: warning)
    case .resumeStarted:
      guard let ledger else { return invalidPlanState() }
      return try await verifyAndComplete(ledger: ledger, sourceKind: request.source.sourceKind,
        warning: warning)
    case .contractRejected:
      return invalidPlanState()
    }
  }

  @MainActor
  private func resumeFailedCleanup(
    ledger: PlanningSwiftDataMigrationLedger
  ) async throws -> PlanningLegacyMigrationOutcome {
    guard ledger.status == .failed, !ledger.ownedRecordIds.isEmpty,
      let failure = ledger.failure
    else { return invalidPlanState() }
    do {
      let receipt = try await importer.discardPreparedImport(migrationId: ledger.migrationId)
      guard validDiscardedReceipt(receipt, ledger: ledger),
        Set(receipt.discardedOwnedRecordIds ?? []) == Set(ledger.ownedRecordIds)
      else {
        return .failed(redacted(
          code: "INVALID_DISCARDED_RECEIPT",
          messageKey: "planning.migration.invalid_discarded_receipt"))
      }
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch let interruption as PlanningLegacyMigrationInterruption {
      throw interruption
    } catch let error as PlanningPersistenceError where error.code == .storeCorrupted {
      return storeCorrupted()
    } catch {
      return .failed(redacted(
        code: "MIGRATION_CLEANUP_FAILED",
        messageKey: "planning.migration.cleanup_failed"))
    }

    switch try await readLedger() {
    case let .loaded(value):
      guard let value, value == failedLedgerBinding(from: ledger, failure: failure) else {
        return invalidPlanState(code: "MIGRATION_FAILED_CLEANUP_NOT_DURABLE")
      }
      return .failed(failure)
    case .invalid, .storeCorrupted:
      return storeCorrupted()
    case .operationFailed:
      return ledgerReadFailed()
    }
  }

  @MainActor
  private func start(
    request: PlanningSwiftDataImportRequest,
    warning: PlanningLegacyReconciliationWarning?
  ) async throws -> PlanningLegacyMigrationOutcome {
    do {
      let receipt = try await importer.importValidatedAggregate(request)
      if receipt.kind == "completed" {
        guard validCompletedReceipt(receipt, ledger: nil, request: request) else {
          return .failed(redacted(
            code: "INVALID_COMPLETED_RECEIPT",
            messageKey: "planning.migration.invalid_completed_receipt"))
        }
        return .alreadyCompleted(
          migrationId: request.migrationId, selectedGoalId: request.aggregate.id,
          sourceKind: request.source.sourceKind, legacyReconciliationWarning: warning)
      }
      let ledger: PlanningSwiftDataMigrationLedger
      switch try await readLedger() {
      case let .loaded(value):
        guard let value else {
          return .failed(redacted(
            code: "INVALID_PREPARED_RECEIPT",
            messageKey: "planning.migration.invalid_prepared_receipt",
            retryable: false))
        }
        ledger = value
      case .invalid:
        return storeCorrupted()
      case .storeCorrupted:
        return storeCorrupted()
      case .operationFailed:
        return ledgerReadFailed()
      }
      guard ledger.status == .started,
        ledgerMatchesRequest(ledger, request),
        validPreparedReceipt(receipt, ledger: ledger)
      else {
        if ledger.status == .started, ledger.migrationId == request.migrationId {
          return try await cleanupAndRecordFailure(
            ledger: ledger,
            failure: redacted(
              code: "INVALID_PREPARED_RECEIPT",
              messageKey: "planning.migration.invalid_prepared_receipt"))
        }
        return .failed(redacted(
          code: "INVALID_PREPARED_RECEIPT",
          messageKey: "planning.migration.invalid_prepared_receipt",
          retryable: false))
      }
      return try await verifyAndComplete(
        ledger: ledger, sourceKind: request.source.sourceKind, warning: warning)
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch let interruption as PlanningLegacyMigrationInterruption {
      throw interruption
    } catch let error as PlanningPersistenceError where error.code == .storeCorrupted {
      return .failed(redacted(
        code: "MIGRATION_STORE_CORRUPTED",
        messageKey: "planning.migration.store_corrupted",
        retryable: false))
    } catch {
      return .failed(redacted(
        code: "TRANSACTION_A_FAILED",
        messageKey: "planning.migration.transaction_a_failed"))
    }
  }

  @MainActor
  private func verifyAndComplete(
    ledger: PlanningSwiftDataMigrationLedger,
    sourceKind: PlanningSwiftDataLegacySourceKind,
    warning: PlanningLegacyReconciliationWarning?
  ) async throws -> PlanningLegacyMigrationOutcome {
    let verified: PlanningSwiftDataImportReceipt
    do {
      verified = try await importer.verifyPreparedImport(migrationId: ledger.migrationId)
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch let interruption as PlanningLegacyMigrationInterruption {
      throw interruption
    } catch let error as PlanningPersistenceError {
      if error.code == .integrityMismatch || error.code == .goalNotFound {
        return try await cleanupAndRecordFailure(
          ledger: ledger,
          failure: redacted(
            code: "FRESH_VERIFICATION_MISMATCH",
            messageKey: "planning.migration.fresh_verification_mismatch"))
      }
      if error.code == .storeCorrupted {
        return .failed(redacted(
          code: "MIGRATION_STORE_CORRUPTED",
          messageKey: "planning.migration.store_corrupted",
          retryable: false))
      }
      return .failed(redacted(
        code: "FRESH_VERIFICATION_FAILED",
        messageKey: "planning.migration.fresh_verification_failed"))
    } catch {
      return .failed(redacted(
        code: "FRESH_VERIFICATION_FAILED",
        messageKey: "planning.migration.fresh_verification_failed"))
    }
    guard validVerifiedReceipt(verified, ledger: ledger) else {
      return try await cleanupAndRecordFailure(
        ledger: ledger,
        failure: redacted(
          code: "INVALID_VERIFIED_RECEIPT",
          messageKey: "planning.migration.invalid_verified_receipt"))
    }
    do {
      let completed = try await importer.completePreparedImport(migrationId: ledger.migrationId)
      guard validCompletedReceipt(completed, ledger: ledger, request: nil) else {
        return .failed(redacted(
          code: "INVALID_COMPLETED_RECEIPT",
          messageKey: "planning.migration.invalid_completed_receipt"))
      }
      return .completed(
        migrationId: ledger.migrationId, selectedGoalId: ledger.selectedGoalId,
        sourceKind: sourceKind, legacyReconciliationWarning: warning)
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch let interruption as PlanningLegacyMigrationInterruption {
      throw interruption
    } catch let error as PlanningPersistenceError where error.code == .storeCorrupted {
      return storeCorrupted()
    } catch {
      return .failed(redacted(
        code: "TRANSACTION_B_FAILED",
        messageKey: "planning.migration.transaction_b_failed"))
    }
  }

  @MainActor
  private func cleanupAndRecordFailure(
    ledger: PlanningSwiftDataMigrationLedger,
    failure: PlanningSwiftDataRedactedError
  ) async throws -> PlanningLegacyMigrationOutcome {
    switch try await discard(ledger: ledger) {
    case .valid:
      break
    case .invalidReceipt:
      return .failed(redacted(
        code: "INVALID_DISCARDED_RECEIPT",
        messageKey: "planning.migration.invalid_discarded_receipt"))
    case .storeCorrupted:
      return storeCorrupted()
    case .operationFailed:
      return .failed(redacted(
        code: "MIGRATION_CLEANUP_FAILED",
        messageKey: "planning.migration.cleanup_failed"))
    }
    let request = PlanningSwiftDataFailedImportRequest(
      schemaVersion: ledger.schemaVersion, migrationId: ledger.migrationId,
      sourceFingerprint: ledger.sourceFingerprint,
      destinationFingerprint: ledger.destinationFingerprint,
      selectedGoalId: ledger.selectedGoalId,
      candidateSetFingerprint: ledger.candidateSetFingerprint,
      preparedAt: ledger.preparedAt, failure: failure)
    do {
      let failed = try await importer.recordFailedImport(request)
      guard failed == failedLedgerBinding(from: ledger, failure: failure), validLedger(failed)
      else {
        return .failed(redacted(
          code: "INVALID_FAILED_LEDGER",
          messageKey: "planning.migration.invalid_failed_ledger"))
      }
      return .failed(failure)
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch let interruption as PlanningLegacyMigrationInterruption {
      throw interruption
    } catch let error as PlanningPersistenceError where error.code == .storeCorrupted {
      return storeCorrupted()
    } catch {
      return .failed(redacted(
        code: "MIGRATION_FAILURE_RECORD_FAILED",
        messageKey: "planning.migration.failure_record_failed"))
    }
  }

  @MainActor
  private func discard(
    ledger: PlanningSwiftDataMigrationLedger
  ) async throws -> DiscardOutcome {
    do {
      let receipt = try await importer.discardPreparedImport(migrationId: ledger.migrationId)
      return validDiscardedReceipt(receipt, ledger: ledger) ? .valid : .invalidReceipt
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch let interruption as PlanningLegacyMigrationInterruption {
      throw interruption
    } catch let error as PlanningPersistenceError where error.code == .storeCorrupted {
      return .storeCorrupted
    } catch {
      return .operationFailed
    }
  }

  @MainActor
  private func readLedger() async throws -> LedgerReadOutcome {
    do {
      guard let ledger = try await importer.currentMigrationLedger() else {
        return .loaded(nil)
      }
      return validLedger(ledger) ? .loaded(ledger) : .invalid
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch let interruption as PlanningLegacyMigrationInterruption {
      throw interruption
    } catch let error as PlanningPersistenceError where error.code == .storeCorrupted {
      return .storeCorrupted
    } catch {
      return .operationFailed
    }
  }

  @MainActor
  private func recordCompletedConflict(
    ledger: PlanningSwiftDataMigrationLedger,
    descriptor: PlanningSwiftDataSourceDescriptor
  ) async throws -> PlanningLegacyMigrationOutcome {
    do {
      let recorded = try await importer.recordCompletedSourceConflict(
        PlanningSwiftDataCompletedSourceConflictRequest(
          schemaVersion: ledger.schemaVersion, migrationId: ledger.migrationId,
          observedSourceFingerprint: descriptor.sourceFingerprint))
      guard validLedger(recorded), recorded.status == .conflict,
        recorded.schemaVersion == ledger.schemaVersion,
        recorded.migrationId == ledger.migrationId,
        recorded.sourceFingerprint == ledger.sourceFingerprint,
        recorded.destinationFingerprint == ledger.destinationFingerprint,
        recorded.selectedGoalId == ledger.selectedGoalId,
        recorded.candidateSetFingerprint == ledger.candidateSetFingerprint,
        recorded.ownedRecordIds == ledger.ownedRecordIds,
        recorded.preparedAt == ledger.preparedAt,
        recorded.verifiedAt == ledger.verifiedAt,
        recorded.completedAt == ledger.completedAt,
        recorded.conflict?.observedSourceFingerprint == descriptor.sourceFingerprint
      else {
        return .failed(redacted(
          code: "MIGRATION_CONFLICT_RECORD_FAILED",
          messageKey: "planning.migration.conflict_record_failed"))
      }
      return .sourceConflict(conflictOutcome(recorded))
    } catch let cancellation as CancellationError {
      throw cancellation
    } catch let interruption as PlanningLegacyMigrationInterruption {
      throw interruption
    } catch let error as PlanningPersistenceError where error.code == .storeCorrupted {
      return storeCorrupted()
    } catch {
      return .failed(redacted(
        code: "MIGRATION_CONFLICT_RECORD_FAILED",
        messageKey: "planning.migration.conflict_record_failed"))
    }
  }

  private func reconciliationWarning(
    selected: PlanningSwiftDataSourceDescriptor,
    userDefaultsDescriptor: PlanningSwiftDataSourceDescriptor?
  ) -> PlanningLegacyReconciliationWarning? {
    guard selected.sourceKind == .fileRepository,
      let legacy = userDefaultsDescriptor,
      selected.semanticIdentity != legacy.semanticIdentity
    else { return nil }
    return PlanningLegacyReconciliationWarning(
      code: "legacyReconciliationWarning",
      selectedSourceId: selected.sourceId,
      legacySourceId: legacy.sourceId,
      blocking: false,
      retainedReadOnly: true)
  }

  private func validLedger(_ ledger: PlanningSwiftDataMigrationLedger) -> Bool {
    PlanningSwiftDataMigrationContractValidator.validateMigrationLedger(ledger).ok
  }

  private func ledgerMatchesRequest(
    _ ledger: PlanningSwiftDataMigrationLedger,
    _ request: PlanningSwiftDataImportRequest
  ) -> Bool {
    ledger.migrationId == request.migrationId
      && ledger.sourceFingerprint == request.source.sourceFingerprint
      && ledger.destinationFingerprint == request.expectedDestinationFingerprint
      && ledger.selectedGoalId == request.aggregate.id
      && ledger.candidateSetFingerprint == request.source.candidateSetFingerprint
      && ledger.preparedAt == request.aggregate.goal.updatedAt
  }

  private func validPreparedReceipt(
    _ receipt: PlanningSwiftDataImportReceipt,
    ledger: PlanningSwiftDataMigrationLedger
  ) -> Bool {
    receipt.kind == "prepared" && receipt.migrationId == ledger.migrationId
      && receipt.destinationFingerprint == ledger.destinationFingerprint
      && receipt.ownedRecordIds == ledger.ownedRecordIds
      && receipt.verifiedFingerprint == nil && receipt.verificationContext == nil
      && receipt.completedFingerprint == nil && receipt.discardedOwnedRecordIds == nil
      && receipt.retryAllowed == nil
  }

  private func validVerifiedReceipt(
    _ receipt: PlanningSwiftDataImportReceipt,
    ledger: PlanningSwiftDataMigrationLedger
  ) -> Bool {
    receipt.kind == "verified" && receipt.migrationId == ledger.migrationId
      && receipt.destinationFingerprint == nil && receipt.ownedRecordIds == nil
      && receipt.verifiedFingerprint == ledger.destinationFingerprint
      && receipt.verificationContext == "fresh_context"
      && receipt.completedFingerprint == nil && receipt.discardedOwnedRecordIds == nil
      && receipt.retryAllowed == nil
  }

  private func validCompletedReceipt(
    _ receipt: PlanningSwiftDataImportReceipt,
    ledger: PlanningSwiftDataMigrationLedger?,
    request: PlanningSwiftDataImportRequest?
  ) -> Bool {
    let migrationId = ledger?.migrationId ?? request?.migrationId
    let fingerprint = ledger?.destinationFingerprint ?? request?.expectedDestinationFingerprint
    return receipt.kind == "completed" && receipt.migrationId == migrationId
      && receipt.destinationFingerprint == nil && receipt.ownedRecordIds == nil
      && receipt.verifiedFingerprint == fingerprint
      && receipt.verificationContext == nil
      && receipt.completedFingerprint == fingerprint
      && receipt.discardedOwnedRecordIds == nil && receipt.retryAllowed == nil
  }

  private func validDiscardedReceipt(
    _ receipt: PlanningSwiftDataImportReceipt,
    ledger: PlanningSwiftDataMigrationLedger
  ) -> Bool {
    guard receipt.kind == "discarded", receipt.migrationId == ledger.migrationId,
      receipt.destinationFingerprint == nil, receipt.ownedRecordIds == nil,
      receipt.verifiedFingerprint == nil, receipt.verificationContext == nil,
      receipt.completedFingerprint == nil, receipt.retryAllowed == true,
      let discarded = receipt.discardedOwnedRecordIds,
      Set(discarded).count == discarded.count
    else { return false }
    return Set(discarded).isSubset(of: Set(ledger.ownedRecordIds))
  }

  private func failedLedgerBinding(
    from ledger: PlanningSwiftDataMigrationLedger,
    failure: PlanningSwiftDataRedactedError
  ) -> PlanningSwiftDataMigrationLedger {
    PlanningSwiftDataMigrationLedger(
      schemaVersion: ledger.schemaVersion, migrationId: ledger.migrationId, status: .failed,
      sourceFingerprint: ledger.sourceFingerprint,
      destinationFingerprint: ledger.destinationFingerprint,
      selectedGoalId: ledger.selectedGoalId,
      candidateSetFingerprint: ledger.candidateSetFingerprint,
      ownedRecordIds: [], preparedAt: ledger.preparedAt,
      verifiedAt: nil, completedAt: nil, failure: failure, conflict: nil)
  }

  private func conflictOutcome(
    _ ledger: PlanningSwiftDataMigrationLedger
  ) -> PlanningLegacyMigrationConflict {
    let conflict = ledger.conflict
    return PlanningLegacyMigrationConflict(
      code: "COMPLETED_SOURCE_CHANGED", migrationId: ledger.migrationId,
      selectedGoalId: ledger.selectedGoalId, candidateSourceIds: [],
      candidateSetFingerprint: ledger.candidateSetFingerprint,
      observedSourceFingerprint: conflict?.observedSourceFingerprint,
      blocking: conflict?.blocking ?? true,
      readOnly: conflict?.readOnly ?? true,
      overwriteAllowed: conflict?.overwriteAllowed ?? false)
  }

  private func selectionConflict(
    code: String,
    ledger: PlanningSwiftDataMigrationLedger?,
    candidateSourceIds: [String],
    candidateSetFingerprint: String?
  ) -> PlanningLegacyMigrationConflict {
    PlanningLegacyMigrationConflict(
      code: code, migrationId: ledger?.migrationId,
      selectedGoalId: ledger?.selectedGoalId,
      candidateSourceIds: candidateSourceIds,
      candidateSetFingerprint: candidateSetFingerprint,
      observedSourceFingerprint: nil,
      blocking: true, readOnly: true, overwriteAllowed: false)
  }

  private func invalidPlanState(
    code: String = "MIGRATION_TRANSITION_REJECTED"
  ) -> PlanningLegacyMigrationOutcome {
    .failed(redacted(
      code: code,
      messageKey: "planning.migration.transition_rejected",
      retryable: false))
  }

  private func storeCorrupted() -> PlanningLegacyMigrationOutcome {
    .failed(redacted(
      code: "MIGRATION_STORE_CORRUPTED",
      messageKey: "planning.migration.store_corrupted",
      retryable: false))
  }

  private func ledgerReadFailed() -> PlanningLegacyMigrationOutcome {
    .failed(redacted(
      code: "MIGRATION_LEDGER_READ_FAILED",
      messageKey: "planning.migration.ledger_read_failed",
      retryable: false))
  }

  private func redacted(
    code: String,
    messageKey: String,
    retryable: Bool = true
  ) -> PlanningSwiftDataRedactedError {
    PlanningSwiftDataRedactedError(
      category: "migrationFailure", code: code,
      retryable: retryable, messageKey: messageKey)
  }
}
