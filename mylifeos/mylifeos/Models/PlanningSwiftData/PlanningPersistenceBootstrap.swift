import Foundation

protocol PlanningBootstrapStateProviding: Sendable {
  func bootstrapState() async -> PlanningSwiftDataBootstrapState
}

nonisolated enum PlanningPersistenceBootstrapErrorCode: String, Equatable, Sendable {
  case readOnly = "READ_ONLY"
  case readOnlyRecovery = "READ_ONLY_RECOVERY"
  case unavailable = "UNAVAILABLE"
}

nonisolated struct PlanningPersistenceBootstrapError: Error, Equatable, Sendable {
  let code: PlanningPersistenceBootstrapErrorCode
  let goalId: String?
}

private nonisolated struct PlanningPersistenceRejectedRepository: PlanningAggregateRepository {
  let code: PlanningPersistenceBootstrapErrorCode

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    throw PlanningPersistenceBootstrapError(code: code, goalId: request.aggregate.id)
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    throw PlanningPersistenceBootstrapError(code: code, goalId: goalId)
  }

  func list() async throws -> [PlanningStoredGoalSummary] {
    throw PlanningPersistenceBootstrapError(code: code, goalId: nil)
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    throw PlanningPersistenceBootstrapError(code: code, goalId: goalId)
  }
}

private nonisolated struct PlanningPersistenceReadOnlyRepository: PlanningAggregateRepository {
  let repository: any PlanningAggregateRepository
  let errorCode: PlanningPersistenceBootstrapErrorCode

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    throw PlanningPersistenceBootstrapError(code: errorCode, goalId: request.aggregate.id)
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    try await repository.load(goalId: goalId)
  }

  func list() async throws -> [PlanningStoredGoalSummary] {
    try await repository.list()
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    throw PlanningPersistenceBootstrapError(code: errorCode, goalId: goalId)
  }
}

actor PlanningPersistenceBootstrap: PlanningAggregateRepository, PlanningBootstrapStateProviding {
  private nonisolated struct Resolution: Sendable {
    let state: PlanningSwiftDataBootstrapState
    let repository: any PlanningAggregateRepository
  }

  private let swiftDataRepository: any PlanningAggregateRepository
  private let swiftDataIdentity: ObjectIdentifier
  private let migrationRunner: any PlanningLegacyMigrationRunning
  private var task: Task<Resolution, Never>?
  private var resolution: Resolution?
  private var initialStateObserved = false
  private var governanceAudit: any GovernanceAuditRecording { GovernanceAuditComposition.live }

  init<Repository: AnyObject & PlanningAggregateRepository>(
    swiftDataRepository: Repository,
    migrationRunner: any PlanningLegacyMigrationRunning
  ) {
    self.swiftDataRepository = swiftDataRepository
    swiftDataIdentity = ObjectIdentifier(swiftDataRepository as AnyObject)
    self.migrationRunner = migrationRunner
  }

  func bootstrapState() async -> PlanningSwiftDataBootstrapState {
    if let resolution { return resolution.state }
    let task = bootstrapTask()
    if !initialStateObserved {
      initialStateObserved = true
      return Self.bootstrappingState()
    }
    return await install(task.value).state
  }

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    let repository = await resolvedRepository()
    try Task.checkCancellation()
    return try await repository.save(request)
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    let repository = await resolvedRepository()
    try Task.checkCancellation()
    return try await repository.load(goalId: goalId)
  }

  func list() async throws -> [PlanningStoredGoalSummary] {
    let repository = await resolvedRepository()
    try Task.checkCancellation()
    return try await repository.list()
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    let repository = await resolvedRepository()
    try Task.checkCancellation()
    let result = try await repository.recover(goalId: goalId)
    let now = ISO8601DateFormatter().string(from: Date())
    _ = try await governanceAudit.record(GovernanceAuditDraft(
      eventId: UUID().uuidString, eventType: .recovery, occurredAt: now,
      actorType: .system, actorReference: "persistence-bootstrap",
      sessionId: "planning-persistence", requestId: UUID().uuidString,
      correlationId: goalId, causationId: nil, inputVersion: nil,
      outputVersion: result.restoredVersion, resultStatus: .recovered,
      reasonCode: "recovery_succeeded", source: "planning_persistence_bootstrap",
      metadata: ["entityType": "planning_goal", "entityReference": goalId]
    ))
    return result
  }

  private func resolvedRepository() async -> any PlanningAggregateRepository {
    if let resolution { return resolution.repository }
    return await install(bootstrapTask().value).repository
  }

  private func bootstrapTask() -> Task<Resolution, Never> {
    if let task { return task }
    let runner = migrationRunner
    let swiftData = swiftDataRepository
    let swiftDataIdentity = swiftDataIdentity
    let created = Task { @MainActor in
      await Self.resolve(
        runner: runner,
        swiftDataRepository: swiftData,
        swiftDataIdentity: swiftDataIdentity)
    }
    task = created
    return created
  }

  private func install(_ candidate: Resolution) -> Resolution {
    if let resolution { return resolution }
    let accepted = Self.stateIsValid(candidate.state)
      ? candidate
      : Self.unavailable(
        code: "INVALID_BOOTSTRAP_STATE",
        messageKey: "planning.bootstrap.invalid_state",
        retryable: false,
        category: "contractFailure")
    resolution = accepted
    return accepted
  }

  @MainActor
  private static func resolve(
    runner: any PlanningLegacyMigrationRunning,
    swiftDataRepository: any PlanningAggregateRepository,
    swiftDataIdentity: ObjectIdentifier
  ) async -> Resolution {
    do {
      let migration = try await runner.runForBootstrap()
      return resolution(
        for: migration,
        swiftDataRepository: swiftDataRepository,
        swiftDataIdentity: swiftDataIdentity)
    } catch is CancellationError {
      return unavailable(
        code: "BOOTSTRAP_CANCELLED",
        messageKey: "planning.bootstrap.cancelled")
    } catch {
      return unavailable(
        code: "BOOTSTRAP_OPERATION_FAILED",
        messageKey: "planning.bootstrap.operation_failed")
    }
  }

  private nonisolated static func resolution(
    for migration: PlanningLegacyMigrationBootstrapRun,
    swiftDataRepository: any PlanningAggregateRepository,
    swiftDataIdentity: ObjectIdentifier
  ) -> Resolution {
    switch migration.outcome {
    case let .completed(migrationId, _, _, _),
      let .alreadyCompleted(migrationId, _, _, _):
      return Resolution(
        state: readyState(migrationId: migrationId),
        repository: swiftDataRepository)

    case .failed:
      guard let evidence = migration.selectedFallbackEvidence else {
        return unavailable(
          code: "MISSING_FALLBACK_EVIDENCE",
          messageKey: "planning.bootstrap.missing_fallback_evidence")
      }
      switch evidence {
      case let .file(descriptor, repository):
        guard descriptor.sourceKind == .fileRepository,
          sourceDescriptorIsValid(descriptor)
        else {
          return unavailable(
            code: "INVALID_FALLBACK_EVIDENCE",
            messageKey: "planning.bootstrap.invalid_fallback_evidence",
            retryable: false,
            category: "contractFailure")
        }
        guard referenceIdentity(of: repository) != swiftDataIdentity else {
          return unavailable(
            code: "SWIFTDATA_FALLBACK_IDENTITY_MISMATCH",
            messageKey: "planning.bootstrap.swiftdata_fallback_identity_mismatch",
            retryable: false,
            category: "contractFailure")
        }
        return Resolution(
          state: fileFallbackState(goalId: descriptor.goalId),
          repository: repository)
      case let .userDefaults(descriptor, repository):
        guard descriptor.sourceKind == .userDefaultsExpedition,
          sourceDescriptorIsValid(descriptor)
        else {
          return unavailable(
            code: "INVALID_FALLBACK_EVIDENCE",
            messageKey: "planning.bootstrap.invalid_fallback_evidence",
            retryable: false,
            category: "contractFailure")
        }
        return Resolution(
          state: userDefaultsReadOnlyState(goalId: descriptor.goalId),
          repository: PlanningPersistenceReadOnlyRepository(
            repository: repository,
            errorCode: .readOnly))
      }

    case let .sourceConflict(conflict):
      guard conflict.blocking, conflict.readOnly, !conflict.overwriteAllowed else {
        return unavailable(
          code: "INVALID_MIGRATION_CONFLICT",
          messageKey: "planning.bootstrap.invalid_migration_conflict",
          retryable: false,
          category: "contractFailure")
      }
      let readRepository: any PlanningAggregateRepository
      if conflict.code == "COMPLETED_SOURCE_CHANGED" {
        readRepository = swiftDataRepository
      } else {
        guard case let .priorSource(repository) = migration.readOnlyRecoveryEvidence else {
          return unavailable(
            code: "MISSING_READ_ONLY_RECOVERY_EVIDENCE",
            messageKey: "planning.bootstrap.missing_read_only_recovery_evidence")
        }
        readRepository = repository
      }
      return Resolution(
        state: recoveryState(reason: recoveryReason(for: conflict.code)),
        repository: PlanningPersistenceReadOnlyRepository(
          repository: readRepository,
          errorCode: .readOnlyRecovery))

    case let .sourceUnavailable(error):
      guard redactedErrorIsValid(error) else {
        return unavailable(
          code: "INVALID_SOURCE_ERROR",
          messageKey: "planning.bootstrap.invalid_source_error",
          retryable: false,
          category: "contractFailure")
      }
      return Resolution(
        state: unavailableState(error: error),
        repository: PlanningPersistenceRejectedRepository(code: .unavailable))

    case .noEligibleSource:
      return unavailable(
        code: "NO_ELIGIBLE_SOURCE",
        messageKey: "planning.bootstrap.no_eligible_source",
        retryable: false)
    }
  }

  private nonisolated static func recoveryReason(for code: String) -> String {
    switch code {
    case "SOURCE_SELECTION_CONFLICT", "USER_DEFAULTS_MAPPING_CONFLICT", "CANDIDATE_SET_DRIFT":
      return "selectionConflict"
    case "COMPLETED_SOURCE_CHANGED":
      return "migrationSourceConflict"
    default:
      return "integrityConflict"
    }
  }

  private nonisolated static func unavailable(
    code: String,
    messageKey: String,
    retryable: Bool = true,
    category: String = "bootstrapFailure"
  ) -> Resolution {
    let error = PlanningSwiftDataRedactedError(
      category: category,
      code: code,
      retryable: retryable,
      messageKey: messageKey)
    return Resolution(
      state: unavailableState(error: error),
      repository: PlanningPersistenceRejectedRepository(code: .unavailable))
  }

  private nonisolated static func bootstrappingState() -> PlanningSwiftDataBootstrapState {
    PlanningSwiftDataBootstrapState(
      kind: .bootstrapping,
      migrationId: nil,
      ledgerStatus: nil,
      selectedGoalId: nil,
      retryPending: nil,
      deterministicGoalId: nil,
      reason: nil,
      error: nil)
  }

  private nonisolated static func readyState(
    migrationId: String
  ) -> PlanningSwiftDataBootstrapState {
    PlanningSwiftDataBootstrapState(
      kind: .swiftDataReady,
      migrationId: migrationId,
      ledgerStatus: "completed",
      selectedGoalId: nil,
      retryPending: nil,
      deterministicGoalId: nil,
      reason: nil,
      error: nil)
  }

  private nonisolated static func fileFallbackState(
    goalId: String
  ) -> PlanningSwiftDataBootstrapState {
    PlanningSwiftDataBootstrapState(
      kind: .fileRepositoryFallback,
      migrationId: nil,
      ledgerStatus: nil,
      selectedGoalId: goalId,
      retryPending: true,
      deterministicGoalId: nil,
      reason: nil,
      error: nil)
  }

  private nonisolated static func userDefaultsReadOnlyState(
    goalId: String
  ) -> PlanningSwiftDataBootstrapState {
    PlanningSwiftDataBootstrapState(
      kind: .userDefaultsReadOnly,
      migrationId: nil,
      ledgerStatus: nil,
      selectedGoalId: nil,
      retryPending: nil,
      deterministicGoalId: goalId,
      reason: nil,
      error: nil)
  }

  private nonisolated static func recoveryState(
    reason: String
  ) -> PlanningSwiftDataBootstrapState {
    PlanningSwiftDataBootstrapState(
      kind: .readOnlyRecovery,
      migrationId: nil,
      ledgerStatus: nil,
      selectedGoalId: nil,
      retryPending: nil,
      deterministicGoalId: nil,
      reason: reason,
      error: nil)
  }

  private nonisolated static func unavailableState(
    error: PlanningSwiftDataRedactedError
  ) -> PlanningSwiftDataBootstrapState {
    PlanningSwiftDataBootstrapState(
      kind: .unavailable,
      migrationId: nil,
      ledgerStatus: nil,
      selectedGoalId: nil,
      retryPending: nil,
      deterministicGoalId: nil,
      reason: nil,
      error: error)
  }

  private nonisolated static func stateIsValid(
    _ state: PlanningSwiftDataBootstrapState
  ) -> Bool {
    contractValueIsValid(state, contractType: "bootstrapState")
  }

  private nonisolated static func sourceDescriptorIsValid(
    _ descriptor: PlanningSwiftDataSourceDescriptor
  ) -> Bool {
    contractValueIsValid(descriptor, contractType: "sourceDescriptor")
  }

  private nonisolated static func redactedErrorIsValid(
    _ error: PlanningSwiftDataRedactedError
  ) -> Bool {
    contractValueIsValid(error, contractType: "redactedError")
  }

  private nonisolated static func contractValueIsValid<T: Encodable>(
    _ value: T,
    contractType: String
  ) -> Bool {
    do {
      let encoded = try JSONEncoder().encode(value)
      guard var object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any]
      else { return false }
      if contractType == "sourceDescriptor",
        object["lastEventAggregateVersion"] == nil
      {
        object["lastEventAggregateVersion"] = NSNull()
      }
      object["contractType"] = contractType
      return PlanningSwiftDataMigrationContractValidator.validatePayload(object).ok
    } catch {
      return false
    }
  }

  private nonisolated static func referenceIdentity(
    of repository: any PlanningAggregateRepository
  ) -> ObjectIdentifier {
    ObjectIdentifier(repository as AnyObject)
  }
}
