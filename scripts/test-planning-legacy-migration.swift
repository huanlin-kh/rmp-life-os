import Foundation
import SwiftData

private struct TestFailure: Error, CustomStringConvertible { let description: String }
private struct TestSummary: Codable {
  let casesPassed: Int
  let checksPassed: Int
  let failures: [String]
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
  guard condition() else { throw TestFailure(description: message) }
}

private struct FixedClock: PlanningLegacyMigrationClock {
  let value: String
  func now() -> String { value }
}

private struct FixedIDs: PlanningLegacyMigrationIDProviding {
  let migration: String
  let event: String
  func migrationId(for source: PlanningSwiftDataSourceDescriptor) -> String { migration }
  func migrationEventId(migrationId: String, goalId: String) -> String { event }
}

private struct SourceAwareIDs: PlanningLegacyMigrationIDProviding {
  func migrationId(for source: PlanningSwiftDataSourceDescriptor) -> String {
    "migration:\(source.sourceKind.rawValue):\(source.sourceId)"
  }
  func migrationEventId(migrationId: String, goalId: String) -> String {
    "event:\(migrationId):\(goalId)"
  }
}

private actor FileSourceDouble: PlanningLegacyFileSourcePort {
  let selection: PlanningLegacyFileSelection
  private let repository: any PlanningAggregateRepository
  private(set) var semanticIdentity: PlanningSwiftDataSemanticIdentity?
  private(set) var persistedSelection: PlanningLegacyFilePersistedSelection?
  private(set) var scanCount = 0

  init(_ selection: PlanningLegacyFileSelection) {
    self.selection = selection
    if case let .selected(_, aggregate, _) = selection {
      repository = AggregateRepositoryDouble([aggregate])
    } else {
      repository = AggregateRepositoryDouble([])
    }
  }

  func scan(
    legacySemanticIdentity: PlanningSwiftDataSemanticIdentity?,
    persistedSelection: PlanningLegacyFilePersistedSelection?
  ) async throws -> PlanningLegacyFileSelection {
    scanCount += 1
    semanticIdentity = legacySemanticIdentity
    self.persistedSelection = persistedSelection
    return selection
  }

  func fallbackRepository() async -> any PlanningAggregateRepository { repository }
}

private actor CancellingFileSourceDouble: PlanningLegacyFileSourcePort {
  private let repository: any PlanningAggregateRepository

  init() { repository = AggregateRepositoryDouble([]) }

  func scan(
    legacySemanticIdentity: PlanningSwiftDataSemanticIdentity?,
    persistedSelection: PlanningLegacyFilePersistedSelection?
  ) async throws -> PlanningLegacyFileSelection {
    throw CancellationError()
  }

  func fallbackRepository() async -> any PlanningAggregateRepository {
    repository
  }
}

private struct UserDefaultsSourceDouble: PlanningLegacyUserDefaultsSourcePort {
  let mapping: PlanningLegacyUserDefaultsMapping
  func scan() async -> PlanningLegacyUserDefaultsMapping { mapping }
}

private actor AggregateRepositoryDouble: PlanningAggregateRepository {
  private var aggregates: [PlanningContractAggregate]
  private(set) var saveCalls = 0

  init(_ aggregates: [PlanningContractAggregate]) { self.aggregates = aggregates }

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    saveCalls += 1
    if let index = aggregates.firstIndex(where: { $0.id == request.aggregate.id }) {
      aggregates[index] = request.aggregate
    } else {
      aggregates.append(request.aggregate)
    }
    return PlanningCommitReceipt(
      goalId: request.aggregate.id, storedVersion: request.aggregate.aggregateVersion,
      commitHash: "test-commit", committedAt: request.savedAt, warnings: [])
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    guard let aggregate = aggregates.first(where: { $0.id == goalId }) else {
      throw PlanningPersistenceError(code: .goalNotFound, context: nil)
    }
    return PlanningLoadResult(
      aggregate: aggregate, source: .primary, recoveredFromVersion: nil, warnings: [])
  }

  func list() async throws -> [PlanningStoredGoalSummary] {
    aggregates.map {
      PlanningStoredGoalSummary(
        goalId: $0.id, aggregateVersion: $0.aggregateVersion,
        normalizedText: $0.goal.normalizedText, goalStatus: $0.goal.status,
        updatedAt: $0.goal.updatedAt)
    }
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    throw PlanningPersistenceError(code: .ioOperationFailed, context: nil)
  }
}

private actor UnavailableFileSourceDouble: PlanningLegacyFileSourcePort {
  private let repository: any PlanningAggregateRepository

  init() { repository = AggregateRepositoryDouble([]) }

  func scan(
    legacySemanticIdentity: PlanningSwiftDataSemanticIdentity?,
    persistedSelection: PlanningLegacyFilePersistedSelection?
  ) async throws -> PlanningLegacyFileSelection {
    throw TestFailure(description: "file unavailable")
  }

  func fallbackRepository() async -> any PlanningAggregateRepository {
    repository
  }
}

private actor SingleScanFileSourceDouble: PlanningLegacyFileSourcePort {
  private let firstSelection: PlanningLegacyFileSelection
  private let repository: any PlanningAggregateRepository
  private(set) var scanCount = 0

  init(
    firstSelection: PlanningLegacyFileSelection,
    repository: any PlanningAggregateRepository
  ) {
    self.firstSelection = firstSelection
    self.repository = repository
  }

  func scan(
    legacySemanticIdentity: PlanningSwiftDataSemanticIdentity?,
    persistedSelection: PlanningLegacyFilePersistedSelection?
  ) async throws -> PlanningLegacyFileSelection {
    scanCount += 1
    guard scanCount == 1 else {
      throw TestFailure(description: "second File scan is forbidden")
    }
    return firstSelection
  }

  func fallbackRepository() async -> any PlanningAggregateRepository { repository }
}

private actor CountingUserDefaultsSourceDouble: PlanningLegacyUserDefaultsSourcePort {
  private let firstMapping: PlanningLegacyUserDefaultsMapping
  private(set) var scanCount = 0

  init(_ firstMapping: PlanningLegacyUserDefaultsMapping) {
    self.firstMapping = firstMapping
  }

  func scan() async -> PlanningLegacyUserDefaultsMapping {
    scanCount += 1
    return scanCount == 1 ? firstMapping : .unavailable(.corruptRoot)
  }
}

nonisolated private enum ImportCrashPoint: Equatable, Sendable {
  case beforeA, transactionAIO, afterA, duringVerify, beforeB, afterB, cleanup
  case recordFailureBefore, recordFailureAfter
  case cancelBeforeA, cancelAfterA, cancelVerify, cancelBeforeB, cancelAfterB
  case cancelConflict, cancelCleanup, cancelRecordFailure
  case recordConflictIO, ledgerCorrupted, ledgerInvalid, ledgerUnknown, verifyCorrupted
  case ledgerSecondCorrupted, ledgerSecondInvalid, ledgerSecondUnknown
  case completeCorrupted, discardCorrupted, recordFailureCorrupted, recordConflictCorrupted
  case invalidPrepared, invalidVerified, invalidCompleted, invalidDiscarded, invalidFailedLedger
}

private actor ImporterDouble: PlanningMigrationImporting {
  private enum State {
    case empty
    case started(PlanningSwiftDataImportRequest, rowsPresent: Bool)
    case completed(PlanningSwiftDataImportRequest)
    case failed(PlanningSwiftDataFailedImportRequest, ownedRecordIds: [String])
    case conflict(PlanningSwiftDataImportRequest, PlanningSwiftDataMigrationLedger)
  }
  private var state: State = .empty
  private var crashes: [ImportCrashPoint]
  private var verificationMismatch: Bool
  private(set) var importedRequests: [PlanningSwiftDataImportRequest] = []
  private(set) var verifyCalls = 0
  private(set) var completeCalls = 0
  private(set) var discardCalls = 0
  private(set) var failureRequests: [PlanningSwiftDataFailedImportRequest] = []
  private(set) var conflictRequests: [PlanningSwiftDataCompletedSourceConflictRequest] = []
  private(set) var ledgerReads = 0

  init(crashes: [ImportCrashPoint] = [], verificationMismatch: Bool = false) {
    self.crashes = crashes
    self.verificationMismatch = verificationMismatch
  }

  func setVerificationMismatch(_ value: Bool) { verificationMismatch = value }

  func importValidatedAggregate(_ request: PlanningSwiftDataImportRequest) async throws
    -> PlanningSwiftDataImportReceipt
  {
    importedRequests.append(request)
    if consume(.cancelBeforeA) { throw CancellationError() }
    if consume(.beforeA) { throw PlanningLegacyMigrationInterruption(point: .beforeTransactionA) }
    if consume(.transactionAIO) { throw persistence(.ioOperationFailed) }
    switch state {
    case .empty:
      state = .started(request, rowsPresent: true)
      if consume(.cancelAfterA) { throw CancellationError() }
      if consume(.afterA) { throw PlanningLegacyMigrationInterruption(point: .afterTransactionA) }
      if consume(.invalidPrepared) {
        return PlanningSwiftDataImportReceipt(
          kind: "prepared", migrationId: request.migrationId,
          destinationFingerprint: request.expectedDestinationFingerprint,
          ownedRecordIds: [request.aggregate.id],
          verifiedFingerprint: request.expectedDestinationFingerprint,
          verificationContext: nil, completedFingerprint: nil,
          discardedOwnedRecordIds: nil, retryAllowed: nil)
      }
      return prepared(request)
    case let .started(existing, rowsPresent):
      guard rowsPresent, sameBinding(existing, request) else {
        throw persistence(.integrityMismatch)
      }
      return prepared(existing)
    case let .completed(existing):
      guard sameBinding(existing, request) else { throw persistence(.integrityMismatch) }
      return completed(existing)
    case .failed:
      throw persistence(.integrityMismatch)
    case .conflict:
      throw persistence(.integrityMismatch)
    }
  }

  func verifyPreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  {
    verifyCalls += 1
    if consume(.cancelVerify) { throw CancellationError() }
    if consume(.duringVerify) {
      throw PlanningLegacyMigrationInterruption(point: .duringFreshVerification)
    }
    if consume(.verifyCorrupted) { throw persistence(.storeCorrupted) }
    guard case let .started(request, rowsPresent) = state,
      rowsPresent, request.migrationId == migrationId
    else {
      throw persistence(.integrityMismatch)
    }
    if verificationMismatch { throw persistence(.integrityMismatch) }
    let receipt = PlanningSwiftDataImportReceipt(
      kind: "verified", migrationId: migrationId, destinationFingerprint: nil,
      ownedRecordIds: nil, verifiedFingerprint: request.expectedDestinationFingerprint,
      verificationContext: "fresh_context", completedFingerprint: nil,
      discardedOwnedRecordIds: nil, retryAllowed: nil)
    if consume(.invalidVerified) {
      return PlanningSwiftDataImportReceipt(
        kind: receipt.kind, migrationId: receipt.migrationId,
        destinationFingerprint: request.expectedDestinationFingerprint,
        ownedRecordIds: receipt.ownedRecordIds,
        verifiedFingerprint: receipt.verifiedFingerprint,
        verificationContext: receipt.verificationContext,
        completedFingerprint: receipt.completedFingerprint,
        discardedOwnedRecordIds: receipt.discardedOwnedRecordIds,
        retryAllowed: receipt.retryAllowed)
    }
    return receipt
  }

  func completePreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  {
    completeCalls += 1
    if consume(.completeCorrupted) { throw persistence(.storeCorrupted) }
    guard case let .started(request, rowsPresent) = state,
      rowsPresent, request.migrationId == migrationId
    else {
      throw persistence(.integrityMismatch)
    }
    if consume(.cancelBeforeB) { throw CancellationError() }
    if consume(.beforeB) { throw PlanningLegacyMigrationInterruption(point: .beforeTransactionB) }
    state = .completed(request)
    if consume(.cancelAfterB) { throw CancellationError() }
    if consume(.afterB) { throw PlanningLegacyMigrationInterruption(point: .afterTransactionB) }
    if consume(.invalidCompleted) {
      let value = completed(request)
      return PlanningSwiftDataImportReceipt(
        kind: value.kind, migrationId: value.migrationId,
        destinationFingerprint: request.expectedDestinationFingerprint,
        ownedRecordIds: value.ownedRecordIds,
        verifiedFingerprint: value.verifiedFingerprint,
        verificationContext: value.verificationContext,
        completedFingerprint: value.completedFingerprint,
        discardedOwnedRecordIds: value.discardedOwnedRecordIds,
        retryAllowed: value.retryAllowed)
    }
    return completed(request)
  }

  func discardPreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  {
    discardCalls += 1
    if consume(.cancelCleanup) { throw CancellationError() }
    if consume(.discardCorrupted) { throw persistence(.storeCorrupted) }
    if consume(.cleanup) { throw persistence(.ioOperationFailed) }
    var discardedOwnedRecordIds: [String] = []
    switch state {
    case let .completed(request) where request.migrationId == migrationId:
      throw persistence(.integrityMismatch)
    case let .started(request, _) where request.migrationId == migrationId:
      state = .started(request, rowsPresent: false)
    case let .failed(request, ownedRecordIds) where request.migrationId == migrationId:
      discardedOwnedRecordIds = ownedRecordIds
      state = ownedRecordIds.isEmpty
        ? .empty
        : .failed(request, ownedRecordIds: [])
    case .conflict:
      throw persistence(.integrityMismatch)
    case .empty:
      break
    default:
      throw persistence(.integrityMismatch)
    }
    let discardedReceipt = PlanningSwiftDataImportReceipt(
      kind: "discarded", migrationId: migrationId, destinationFingerprint: nil,
      ownedRecordIds: nil, verifiedFingerprint: nil, verificationContext: nil,
      completedFingerprint: nil, discardedOwnedRecordIds: discardedOwnedRecordIds,
      retryAllowed: true)
    if consume(.invalidDiscarded) {
      return PlanningSwiftDataImportReceipt(
        kind: discardedReceipt.kind, migrationId: discardedReceipt.migrationId,
        destinationFingerprint: nil, ownedRecordIds: nil, verifiedFingerprint: nil,
        verificationContext: nil, completedFingerprint: nil,
        discardedOwnedRecordIds: [], retryAllowed: false)
    }
    return discardedReceipt
  }

  func currentMigrationLedger() async throws -> PlanningSwiftDataMigrationLedger? {
    ledgerReads += 1
    if crashes.first == .ledgerSecondCorrupted, ledgerReads == 2 {
      crashes.removeFirst(); throw persistence(.storeCorrupted)
    }
    if crashes.first == .ledgerSecondInvalid, ledgerReads == 2 {
      crashes.removeFirst()
      return PlanningSwiftDataMigrationLedger(
        schemaVersion: "1.0.0", migrationId: "invalid", status: .started,
        sourceFingerprint: String(repeating: "a", count: 64),
        destinationFingerprint: String(repeating: "b", count: 64),
        selectedGoalId: "goal", candidateSetFingerprint: String(repeating: "c", count: 64),
        ownedRecordIds: [], preparedAt: "2026-07-22T00:00:00.000Z",
        verifiedAt: nil, completedAt: nil, failure: nil, conflict: nil)
    }
    if crashes.first == .ledgerSecondUnknown, ledgerReads == 2 {
      crashes.removeFirst(); throw TestFailure(description: "transient post-A ledger read")
    }
    if consume(.ledgerCorrupted) { throw persistence(.storeCorrupted) }
    if consume(.ledgerInvalid) {
      return PlanningSwiftDataMigrationLedger(
        schemaVersion: "1.0.0", migrationId: "invalid", status: .started,
        sourceFingerprint: String(repeating: "a", count: 64),
        destinationFingerprint: String(repeating: "b", count: 64),
        selectedGoalId: "goal", candidateSetFingerprint: String(repeating: "c", count: 64),
        ownedRecordIds: [], preparedAt: "2026-07-22T00:00:00.000Z",
        verifiedAt: nil, completedAt: nil, failure: nil, conflict: nil)
    }
    if consume(.ledgerUnknown) { throw TestFailure(description: "unknown ledger read") }
    switch state {
    case .empty:
      return nil
    case let .started(request, rowsPresent):
      return startedLedger(request, rowsPresent: rowsPresent)
    case let .completed(request):
      return completedLedger(request)
    case let .failed(request, ownedRecordIds):
      return failedLedger(request, ownedRecordIds: ownedRecordIds)
    case let .conflict(_, ledger):
      return ledger
    }
  }

  func recordFailedImport(_ request: PlanningSwiftDataFailedImportRequest) async throws
    -> PlanningSwiftDataMigrationLedger
  {
    failureRequests.append(request)
    if consume(.cancelRecordFailure) { throw CancellationError() }
    if consume(.recordFailureCorrupted) { throw persistence(.storeCorrupted) }
    if consume(.recordFailureBefore) { throw persistence(.ioOperationFailed) }
    if case let .started(existing, rowsPresent) = state {
      guard !rowsPresent,
        existing.migrationId == request.migrationId,
        existing.source.sourceFingerprint == request.sourceFingerprint,
        existing.expectedDestinationFingerprint == request.destinationFingerprint,
        existing.aggregate.id == request.selectedGoalId,
        existing.source.candidateSetFingerprint == request.candidateSetFingerprint,
        existing.aggregate.goal.updatedAt == request.preparedAt
      else { throw persistence(.integrityMismatch) }
    }
    state = .failed(request, ownedRecordIds: [])
    if consume(.recordFailureAfter) {
      throw PlanningLegacyMigrationInterruption(point: .afterFailureLedger)
    }
    let ledger = failedLedger(request)
    if consume(.invalidFailedLedger) {
      return PlanningSwiftDataMigrationLedger(
        schemaVersion: ledger.schemaVersion, migrationId: ledger.migrationId,
        status: ledger.status, sourceFingerprint: String(repeating: "0", count: 64),
        destinationFingerprint: ledger.destinationFingerprint,
        selectedGoalId: ledger.selectedGoalId,
        candidateSetFingerprint: ledger.candidateSetFingerprint,
        ownedRecordIds: ledger.ownedRecordIds, preparedAt: ledger.preparedAt,
        verifiedAt: ledger.verifiedAt, completedAt: ledger.completedAt,
        failure: ledger.failure, conflict: ledger.conflict)
    }
    return ledger
  }

  func recordCompletedSourceConflict(
    _ request: PlanningSwiftDataCompletedSourceConflictRequest
  ) async throws -> PlanningSwiftDataMigrationLedger {
    conflictRequests.append(request)
    if consume(.cancelConflict) { throw CancellationError() }
    if consume(.recordConflictCorrupted) { throw persistence(.storeCorrupted) }
    if consume(.recordConflictIO) { throw persistence(.ioOperationFailed) }
    switch state {
    case let .completed(completed):
      guard completed.migrationId == request.migrationId,
        completed.source.sourceFingerprint != request.observedSourceFingerprint
      else { throw persistence(.integrityMismatch) }
      let ledger = conflictLedger(completed, observed: request.observedSourceFingerprint)
      state = .conflict(completed, ledger)
      return ledger
    case let .conflict(_, ledger):
      guard ledger.migrationId == request.migrationId,
        ledger.conflict?.observedSourceFingerprint == request.observedSourceFingerprint
      else { throw persistence(.integrityMismatch) }
      return ledger
    default:
      throw persistence(.integrityMismatch)
    }
  }

  func persistedConflictLedger() -> PlanningSwiftDataMigrationLedger? {
    guard case let .conflict(_, ledger) = state else { return nil }
    return ledger
  }

  func installFailedOwned(
    request: PlanningSwiftDataImportRequest,
    failure: PlanningSwiftDataRedactedError
  ) {
    state = .failed(
      PlanningSwiftDataFailedImportRequest(
        schemaVersion: request.schemaVersion, migrationId: request.migrationId,
        sourceFingerprint: request.source.sourceFingerprint,
        destinationFingerprint: request.expectedDestinationFingerprint,
        selectedGoalId: request.aggregate.id,
        candidateSetFingerprint: request.source.candidateSetFingerprint,
        preparedAt: request.aggregate.goal.updatedAt, failure: failure),
      ownedRecordIds: [request.aggregate.id])
  }

  func completedRowsPresent() -> Bool {
    switch state {
    case .completed(_), .conflict(_, _): return true
    default: return false
    }
  }

  func stateKind() -> String {
    switch state {
    case .empty: return "empty"
    case .started: return "started"
    case .completed: return "completed"
    case .failed: return "failed"
    case .conflict: return "conflict"
    }
  }

  private func consume(_ point: ImportCrashPoint) -> Bool {
    guard crashes.first == point else { return false }
    crashes.removeFirst()
    return true
  }

  private func sameBinding(
    _ left: PlanningSwiftDataImportRequest, _ right: PlanningSwiftDataImportRequest
  ) -> Bool {
    left.migrationId == right.migrationId
      && left.source.sourceFingerprint == right.source.sourceFingerprint
      && left.source.candidateSetFingerprint == right.source.candidateSetFingerprint
      && left.expectedDestinationFingerprint == right.expectedDestinationFingerprint
  }

  private func prepared(_ request: PlanningSwiftDataImportRequest) -> PlanningSwiftDataImportReceipt {
    PlanningSwiftDataImportReceipt(
      kind: "prepared", migrationId: request.migrationId,
      destinationFingerprint: request.expectedDestinationFingerprint,
      ownedRecordIds: [request.aggregate.id], verifiedFingerprint: nil,
      verificationContext: nil, completedFingerprint: nil,
      discardedOwnedRecordIds: nil, retryAllowed: nil)
  }

  private func completed(_ request: PlanningSwiftDataImportRequest) -> PlanningSwiftDataImportReceipt {
    PlanningSwiftDataImportReceipt(
      kind: "completed", migrationId: request.migrationId, destinationFingerprint: nil,
      ownedRecordIds: nil, verifiedFingerprint: request.expectedDestinationFingerprint,
      verificationContext: nil, completedFingerprint: request.expectedDestinationFingerprint,
      discardedOwnedRecordIds: nil, retryAllowed: nil)
  }

  private func failedLedger(
    _ request: PlanningSwiftDataFailedImportRequest,
    ownedRecordIds: [String] = []
  ) -> PlanningSwiftDataMigrationLedger {
    PlanningSwiftDataMigrationLedger(
      schemaVersion: request.schemaVersion, migrationId: request.migrationId, status: .failed,
      sourceFingerprint: request.sourceFingerprint,
      destinationFingerprint: request.destinationFingerprint,
      selectedGoalId: request.selectedGoalId,
      candidateSetFingerprint: request.candidateSetFingerprint,
      ownedRecordIds: ownedRecordIds,
      preparedAt: request.preparedAt, verifiedAt: nil, completedAt: nil,
      failure: request.failure, conflict: nil)
  }

  private func startedLedger(
    _ request: PlanningSwiftDataImportRequest,
    rowsPresent: Bool
  ) -> PlanningSwiftDataMigrationLedger {
    PlanningSwiftDataMigrationLedger(
      schemaVersion: request.schemaVersion, migrationId: request.migrationId, status: .started,
      sourceFingerprint: request.source.sourceFingerprint,
      destinationFingerprint: request.expectedDestinationFingerprint,
      selectedGoalId: request.aggregate.id,
      candidateSetFingerprint: request.source.candidateSetFingerprint,
      ownedRecordIds: rowsPresent ? [request.aggregate.id] : [request.aggregate.id],
      preparedAt: request.aggregate.goal.updatedAt, verifiedAt: nil, completedAt: nil,
      failure: nil, conflict: nil)
  }

  private func completedLedger(
    _ request: PlanningSwiftDataImportRequest
  ) -> PlanningSwiftDataMigrationLedger {
    let timestamp = request.aggregate.goal.updatedAt
    return PlanningSwiftDataMigrationLedger(
      schemaVersion: request.schemaVersion, migrationId: request.migrationId, status: .completed,
      sourceFingerprint: request.source.sourceFingerprint,
      destinationFingerprint: request.expectedDestinationFingerprint,
      selectedGoalId: request.aggregate.id,
      candidateSetFingerprint: request.source.candidateSetFingerprint,
      ownedRecordIds: [request.aggregate.id], preparedAt: timestamp,
      verifiedAt: timestamp, completedAt: timestamp, failure: nil, conflict: nil)
  }

  private func conflictLedger(
    _ completed: PlanningSwiftDataImportRequest,
    observed: String
  ) -> PlanningSwiftDataMigrationLedger {
    let timestamp = completed.aggregate.goal.updatedAt
    let sourceConflict = PlanningSwiftDataMigrationSourceConflict(
      migrationId: completed.migrationId,
      selectedGoalId: completed.aggregate.id,
      completedAt: timestamp,
      completedSourceFingerprint: completed.source.sourceFingerprint,
      observedSourceFingerprint: observed,
      candidateSetFingerprint: completed.source.candidateSetFingerprint,
      blocking: true,
      readOnly: true,
      overwriteAllowed: false)
    return PlanningSwiftDataMigrationLedger(
      schemaVersion: completed.schemaVersion,
      migrationId: completed.migrationId,
      status: .conflict,
      sourceFingerprint: completed.source.sourceFingerprint,
      destinationFingerprint: completed.expectedDestinationFingerprint,
      selectedGoalId: completed.aggregate.id,
      candidateSetFingerprint: completed.source.candidateSetFingerprint,
      ownedRecordIds: [completed.aggregate.id],
      preparedAt: timestamp,
      verifiedAt: timestamp,
      completedAt: timestamp,
      failure: nil,
      conflict: sourceConflict)
  }

  private func persistence(_ code: PlanningPersistenceErrorCode) -> PlanningPersistenceError {
    PlanningPersistenceError(code: code, context: nil)
  }
}

private actor InterruptingImporter: PlanningMigrationImporting {
  enum FailurePoint: Sendable { case none, beforeFailedLedger, afterFailedLedger }

  private let base: any PlanningMigrationImporting
  private var forceVerificationMismatch: Bool
  private var failurePoint: FailurePoint

  init(
    base: any PlanningMigrationImporting,
    forceVerificationMismatch: Bool = false,
    failurePoint: FailurePoint = .none
  ) {
    self.base = base
    self.forceVerificationMismatch = forceVerificationMismatch
    self.failurePoint = failurePoint
  }

  func importValidatedAggregate(_ request: PlanningSwiftDataImportRequest) async throws
    -> PlanningSwiftDataImportReceipt
  { try await base.importValidatedAggregate(request) }

  func verifyPreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  {
    if forceVerificationMismatch {
      throw PlanningPersistenceError(code: .integrityMismatch, context: nil)
    }
    return try await base.verifyPreparedImport(migrationId: migrationId)
  }

  func completePreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  { try await base.completePreparedImport(migrationId: migrationId) }

  func discardPreparedImport(migrationId: String) async throws
    -> PlanningSwiftDataImportReceipt
  { try await base.discardPreparedImport(migrationId: migrationId) }

  func currentMigrationLedger() async throws -> PlanningSwiftDataMigrationLedger? {
    try await base.currentMigrationLedger()
  }

  func recordFailedImport(_ request: PlanningSwiftDataFailedImportRequest) async throws
    -> PlanningSwiftDataMigrationLedger
  {
    switch failurePoint {
    case .none:
      return try await base.recordFailedImport(request)
    case .beforeFailedLedger:
      failurePoint = .none
      throw PlanningPersistenceError(code: .ioOperationFailed, context: nil)
    case .afterFailedLedger:
      failurePoint = .none
      _ = try await base.recordFailedImport(request)
      throw PlanningLegacyMigrationInterruption(point: .afterFailureLedger)
    }
  }

  func recordCompletedSourceConflict(
    _ request: PlanningSwiftDataCompletedSourceConflictRequest
  ) async throws -> PlanningSwiftDataMigrationLedger {
    try await base.recordCompletedSourceConflict(request)
  }
}

private func fixtureAggregate(_ path: String) throws -> PlanningContractAggregate {
  let data = try Data(contentsOf: URL(fileURLWithPath: path))
  let envelope = try JSONSerialization.jsonObject(with: data) as! [String: Any]
  let value = try JSONSerialization.data(
    withJSONObject: envelope["value"]!, options: [.sortedKeys])
  return try JSONDecoder().decode(PlanningContractAggregate.self, from: value)
}

private func aggregate(
  copying value: PlanningContractAggregate,
  aggregateVersion: Int,
  events: [PlanningJSONValue]
) -> PlanningContractAggregate {
  PlanningContractAggregate(
    id: value.id, schemaVersion: value.schemaVersion, aggregateVersion: aggregateVersion,
    goal: value.goal, roadmapVersions: value.roadmapVersions, roadmaps: value.roadmaps,
    stages: value.stages, quests: value.quests, milestones: value.milestones,
    steps: value.steps, positioningSessions: value.positioningSessions,
    aiGenerations: value.aiGenerations, userCorrections: value.userCorrections,
    events: events, todayActionLinks: value.todayActionLinks,
    processedCommandIds: value.processedCommandIds)
}

private func aggregateWithContext(
  _ value: PlanningContractAggregate,
  _ optionalContext: String
) -> PlanningContractAggregate {
  let goal = PlanningContractGoal(
    id: value.goal.id, schemaVersion: value.goal.schemaVersion,
    entityVersion: value.goal.entityVersion, createdAt: value.goal.createdAt,
    updatedAt: value.goal.updatedAt, originalText: value.goal.originalText,
    normalizedText: value.goal.normalizedText,
    successDefinition: value.goal.successDefinition, deadline: value.goal.deadline,
    optionalContext: optionalContext, status: value.goal.status,
    activeRoadmapVersionId: value.goal.activeRoadmapVersionId)
  return PlanningContractAggregate(
    id: value.id, schemaVersion: value.schemaVersion,
    aggregateVersion: value.aggregateVersion, goal: goal,
    roadmapVersions: value.roadmapVersions, roadmaps: value.roadmaps,
    stages: value.stages, quests: value.quests, milestones: value.milestones,
    steps: value.steps, positioningSessions: value.positioningSessions,
    aiGenerations: value.aiGenerations, userCorrections: value.userCorrections,
    events: value.events, todayActionLinks: value.todayActionLinks,
    processedCommandIds: value.processedCommandIds)
}

private func entityIdentifierStrings(_ value: Any) -> Set<String> {
  if let object = value as? [String: Any] {
    var result = Set<String>()
    if let id = object["id"] as? String { result.insert(id) }
    for nested in object.values { result.formUnion(entityIdentifierStrings(nested)) }
    return result
  }
  if let values = value as? [Any] {
    return values.reduce(into: Set<String>()) {
      $0.formUnion(entityIdentifierStrings($1))
    }
  }
  return []
}

private func replacingStrings(_ value: Any, mapping: [String: String]) -> Any {
  if let string = value as? String { return mapping[string] ?? string }
  if let object = value as? [String: Any] {
    return object.mapValues { replacingStrings($0, mapping: mapping) }
  }
  if let values = value as? [Any] {
    return values.map { replacingStrings($0, mapping: mapping) }
  }
  return value
}

private func clonedAggregate(
  _ aggregate: PlanningContractAggregate,
  goalId: String,
  status: PlanningGoalStatus,
  normalizedText: String
) throws -> PlanningContractAggregate {
  let data = try JSONEncoder().encode(aggregate)
  let object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
  let idStrings = entityIdentifierStrings(object)
  var mapping: [String: String] = [:]
  for id in idStrings { mapping[id] = id == aggregate.id ? goalId : "\(goalId)-\(id)" }
  var replaced = replacingStrings(object, mapping: mapping) as! [String: Any]
  replaced["aggregateVersion"] = 1
  var goal = replaced["goal"] as! [String: Any]
  goal["entityVersion"] = 1
  goal["status"] = status.rawValue
  goal["normalizedText"] = normalizedText
  goal["updatedAt"] = "2026-07-22T01:00:00.000Z"
  replaced["goal"] = goal
  replaced["events"] = [[
    "id": "event-\(goalId)-1", "schemaVersion": "1.0.0", "entityVersion": 1,
    "createdAt": "2026-07-22T01:00:00.000Z",
    "updatedAt": "2026-07-22T01:00:00.000Z", "aggregateId": goalId,
    "aggregateVersion": 1, "commandId": "command-\(goalId)-1",
    "actor": "user", "eventType": "goal_updated", "entityType": "goal",
    "entityId": goalId, "fromStatus": NSNull(), "toStatus": status.rawValue,
    "payload": ["marker": "selection"],
    "occurredAt": "2026-07-22T01:00:00.000Z",
  ]]
  replaced["processedCommandIds"] = ["command-\(goalId)-1"]
  return try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: replaced, options: [.sortedKeys]))
}

private func descriptor(
  kind: PlanningSwiftDataLegacySourceKind,
  aggregate: PlanningContractAggregate,
  sourceFingerprint: String = String(repeating: "a", count: 64),
  candidateFingerprint: String = String(repeating: "b", count: 64)
) throws -> PlanningSwiftDataSourceDescriptor {
  let identity = try PlanningLegacyFileSource.semanticIdentity(for: aggregate)
  return PlanningSwiftDataSourceDescriptor(
    schemaVersion: "1.0.0", sourceKind: kind,
    sourceId: "\(kind.rawValue):\(aggregate.id)", sourceFingerprint: sourceFingerprint,
    candidateSetFingerprint: candidateFingerprint,
    eventHistoryFingerprint: String(repeating: "c", count: 64),
    eventCount: aggregate.events.count,
    lastEventAggregateVersion: aggregate.events.last.flatMap(eventVersion),
    goalId: aggregate.id, goalStatus: aggregate.goal.status,
    aggregateVersion: aggregate.aggregateVersion, validity: "valid",
    semanticIdentity: identity)
}

private func transitionLedger(
  request: PlanningSwiftDataImportRequest,
  status: PlanningSwiftDataMigrationStatus,
  sourceFingerprint: String? = nil,
  candidateSetFingerprint: String? = nil,
  destinationFingerprint: String? = nil,
  failedOwnedRecordIds: [String] = []
) -> PlanningSwiftDataMigrationLedger {
  let timestamp = request.aggregate.goal.updatedAt
  let source = sourceFingerprint ?? request.source.sourceFingerprint
  let candidate = candidateSetFingerprint ?? request.source.candidateSetFingerprint
  let destination = destinationFingerprint ?? request.expectedDestinationFingerprint
  let conflict: PlanningSwiftDataMigrationSourceConflict? = status == .conflict
    ? PlanningSwiftDataMigrationSourceConflict(
      migrationId: request.migrationId, selectedGoalId: request.aggregate.id,
      completedAt: timestamp, completedSourceFingerprint: source,
      observedSourceFingerprint: String(repeating: "9", count: 64),
      candidateSetFingerprint: candidate, blocking: true, readOnly: true,
      overwriteAllowed: false)
    : nil
  return PlanningSwiftDataMigrationLedger(
    schemaVersion: request.schemaVersion, migrationId: request.migrationId, status: status,
    sourceFingerprint: source, destinationFingerprint: destination,
    selectedGoalId: request.aggregate.id, candidateSetFingerprint: candidate,
    ownedRecordIds: status == .failed ? failedOwnedRecordIds : [request.aggregate.id],
    preparedAt: timestamp,
    verifiedAt: status == .completed || status == .conflict ? timestamp : nil,
    completedAt: status == .completed || status == .conflict ? timestamp : nil,
    failure: status == .failed
      ? PlanningSwiftDataRedactedError(
        category: "migrationFailure", code: "FAILED", retryable: true,
        messageKey: "planning.migration.failed")
      : nil,
    conflict: conflict)
}

private func eventVersion(_ event: PlanningJSONValue) -> Int? {
  guard case let .object(object) = event,
        case let .number(raw)? = object["aggregateVersion"] else { return nil }
  return Int(raw)
}

private func eventOccurredAt(_ event: PlanningJSONValue?) -> String? {
  guard case let .object(object)? = event,
    case let .string(value)? = object["occurredAt"]
  else { return nil }
  return value
}

private func makeOrchestrator(
  file: PlanningLegacyFileSelection,
  userDefaults: PlanningLegacyUserDefaultsMapping,
  importer: any PlanningMigrationImporting,
  clock: String = "2026-07-22T12:00:00.000Z"
) -> PlanningLegacyMigrationOrchestrator {
  PlanningLegacyMigrationOrchestrator(
    fileSource: FileSourceDouble(file),
    userDefaultsSource: UserDefaultsSourceDouble(mapping: userDefaults),
    planner: PlanningLegacyMigrationPlanner(), importer: importer,
    clock: FixedClock(value: clock),
    idProvider: FixedIDs(migration: "migration-stable", event: "event-migration-stable"))
}

private func makeOrchestrator(
  fileSource: any PlanningLegacyFileSourcePort,
  userDefaults: PlanningLegacyUserDefaultsMapping,
  importer: any PlanningMigrationImporting,
  clock: String = "2026-07-22T12:00:00.000Z",
  idProvider: any PlanningLegacyMigrationIDProviding = FixedIDs(
    migration: "migration-stable", event: "event-migration-stable")
) -> PlanningLegacyMigrationOrchestrator {
  PlanningLegacyMigrationOrchestrator(
    fileSource: fileSource,
    userDefaultsSource: UserDefaultsSourceDouble(mapping: userDefaults),
    planner: PlanningLegacyMigrationPlanner(), importer: importer,
    clock: FixedClock(value: clock),
    idProvider: idProvider)
}

private func makeOrchestrator(
  fileSource: any PlanningLegacyFileSourcePort,
  userDefaultsSource: any PlanningLegacyUserDefaultsSourcePort,
  importer: any PlanningMigrationImporting,
  clock: String = "2026-07-22T12:00:00.000Z",
  idProvider: any PlanningLegacyMigrationIDProviding = FixedIDs(
    migration: "migration-stable", event: "event-migration-stable")
) -> PlanningLegacyMigrationOrchestrator {
  PlanningLegacyMigrationOrchestrator(
    fileSource: fileSource, userDefaultsSource: userDefaultsSource,
    planner: PlanningLegacyMigrationPlanner(), importer: importer,
    clock: FixedClock(value: clock), idProvider: idProvider)
}

private func reconciliationWarning(
  _ outcome: PlanningLegacyMigrationOutcome
) -> PlanningLegacyReconciliationWarning? {
  switch outcome {
  case let .completed(_, _, _, warning), let .alreadyCompleted(_, _, _, warning):
    return warning
  default:
    return nil
  }
}

private func expectCompleted(_ outcome: PlanningLegacyMigrationOutcome) throws {
  guard case .completed = outcome else {
    throw TestFailure(description: "expected completed, got \(outcome)")
  }
}

private func runCases(fixturePath: String) async -> TestSummary {
  var casesPassed = 0
  var checksPassed = 0
  var failures: [String] = []
  func run(_ name: String, _ body: () async throws -> Void) async {
    do { try await body(); casesPassed += 1 }
    catch { failures.append("\(name):\(error)") }
  }
  func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    try require(condition(), message); checksPassed += 1
  }

  let fileAggregate: PlanningContractAggregate
  do { fileAggregate = try fixtureAggregate(fixturePath) }
  catch { return TestSummary(casesPassed: 0, checksPassed: 0, failures: ["fixture:\(error)"]) }
  let fileDescriptor: PlanningSwiftDataSourceDescriptor
  let udDescriptor: PlanningSwiftDataSourceDescriptor
  let udAggregate = aggregate(copying: fileAggregate, aggregateVersion: 1, events: [])
  do {
    fileDescriptor = try descriptor(kind: .fileRepository, aggregate: fileAggregate)
    udDescriptor = try descriptor(
      kind: .userDefaultsExpedition, aggregate: udAggregate,
      sourceFingerprint: String(repeating: "f", count: 64),
      candidateFingerprint: String(repeating: "1", count: 64))
  } catch {
    return TestSummary(casesPassed: 0, checksPassed: 0, failures: ["descriptor:\(error)"])
  }
  let fileSelected = PlanningLegacyFileSelection.selected(
    descriptor: fileDescriptor, aggregate: fileAggregate, completedGoalIds: ["old-completed"])
  let udMapped = PlanningLegacyUserDefaultsMapping.mapped(
    descriptor: udDescriptor, aggregate: udAggregate)

  await run("bootstrap File evidence preserves descriptor and exact read-write repository") {
    let fallbackAggregate = try clonedAggregate(
      fileAggregate, goalId: "goal-bootstrap-file", status: .active,
      normalizedText: "bootstrap file")
    let backing = AggregateRepositoryDouble([fallbackAggregate])
    let source = PlanningLegacyFileSource(repository: backing)
    let transactionRun = try await makeOrchestrator(
      fileSource: source, userDefaults: .absent,
      importer: ImporterDouble(crashes: [.transactionAIO])).runForBootstrap()
    guard case .failed = transactionRun.outcome,
      case let .file(descriptor, repository) = transactionRun.selectedFallbackEvidence
    else {
      throw TestFailure(
        description: "File transaction failure must retain evidence: \(transactionRun.outcome)")
    }
    try check(
      descriptor.sourceKind == .fileRepository
        && descriptor.goalId == fallbackAggregate.id
        && descriptor.sourceId == "file_repository:\(fallbackAggregate.id)"
        && descriptor.aggregateVersion == fallbackAggregate.aggregateVersion
        && descriptor.sourceFingerprint.count == 64
        && descriptor.candidateSetFingerprint.count == 64,
      "File evidence binds the complete selected descriptor")
    let loaded = try await repository.load(goalId: descriptor.goalId)
    try check(
      loaded.aggregate == fallbackAggregate,
      "File evidence loads the exact selected aggregate")
    let saved = try await repository.save(PlanningSaveRequest(
      aggregate: fallbackAggregate,
      expectedStoredVersion: fallbackAggregate.aggregateVersion,
      savedAt: fallbackAggregate.goal.updatedAt))
    let saveCalls = await backing.saveCalls
    try check(
      saved.goalId == fallbackAggregate.id && saveCalls == 1,
      "File evidence exposes the same read-write backing port")

    let verificationBacking = AggregateRepositoryDouble([fallbackAggregate])
    let verificationSource = PlanningLegacyFileSource(repository: verificationBacking)
    let verificationRun = try await makeOrchestrator(
      fileSource: verificationSource, userDefaults: .absent,
      importer: ImporterDouble(verificationMismatch: true)).runForBootstrap()
    guard case .failed = verificationRun.outcome,
      case let .file(verifyDescriptor, verifyRepository) =
        verificationRun.selectedFallbackEvidence
    else { throw TestFailure(description: "File verification failure must retain evidence") }
    let verifyLoaded = try await verifyRepository.load(goalId: verifyDescriptor.goalId)
    try check(
      verifyDescriptor == descriptor
        && verifyLoaded.aggregate == fallbackAggregate,
      "verification failure retains the validated File selection and backing")
  }

  await run("bootstrap UserDefaults evidence is exact and read-only") {
    let result = try await makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: udMapped,
      importer: ImporterDouble(crashes: [.transactionAIO])).runForBootstrap()
    guard case .failed = result.outcome,
      case let .userDefaults(descriptor, repository) = result.selectedFallbackEvidence
    else { throw TestFailure(description: "UserDefaults failure must retain evidence") }
    try check(
      descriptor == udDescriptor,
      "UserDefaults evidence binds the descriptor from this mapped scan")
    let listed = try await repository.list()
    let loaded = try await repository.load(goalId: udAggregate.id)
    try check(
      listed.map(\.goalId) == [udAggregate.id] && loaded.aggregate == udAggregate,
      "UserDefaults evidence exposes the exact mapped snapshot")
    do {
      _ = try await repository.save(PlanningSaveRequest(
        aggregate: udAggregate, expectedStoredVersion: udAggregate.aggregateVersion,
        savedAt: udAggregate.goal.updatedAt))
      throw TestFailure(description: "UserDefaults evidence save must reject")
    } catch let error as PlanningLegacyReadOnlyRepositoryError {
      try check(error.code == .readOnly, "UserDefaults evidence save is READ_ONLY")
    }
    do {
      _ = try await repository.recover(goalId: udAggregate.id)
      throw TestFailure(description: "UserDefaults evidence recover must reject")
    } catch let error as PlanningLegacyReadOnlyRepositoryError {
      try check(error.code == .readOnly, "UserDefaults evidence recover is READ_ONLY")
    }
  }

  await run("bootstrap conflict unavailable and no-source outcomes carry no evidence") {
    let conflict = try await makeOrchestrator(
      file: .selectionConflict(
        candidateSourceIds: ["one", "two"],
        candidateSetFingerprint: String(repeating: "7", count: 64),
        completedGoalIds: []),
      userDefaults: .absent, importer: ImporterDouble()).runForBootstrap()
    try check(
      conflict.selectedFallbackEvidence == nil,
      "selection conflict has no selected fallback evidence")

    let unavailable = try await makeOrchestrator(
      fileSource: UnavailableFileSourceDouble(), userDefaults: .absent,
      importer: ImporterDouble()).runForBootstrap()
    try check(
      unavailable.selectedFallbackEvidence == nil,
      "File scan failure never fabricates File evidence")

    let noSource = try await makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: .absent,
      importer: ImporterDouble()).runForBootstrap()
    try check(
      noSource.selectedFallbackEvidence == nil,
      "no-source outcome has no fallback evidence")
  }

  await run("bootstrap File selection conflict carries independent read-only recovery evidence") {
    let backing = AggregateRepositoryDouble([fileAggregate])
    let source = SingleScanFileSourceDouble(
      firstSelection: .selectionConflict(
        candidateSourceIds: ["file:one", "file:two"],
        candidateSetFingerprint: String(repeating: "7", count: 64),
        completedGoalIds: []),
      repository: backing)
    let result = try await makeOrchestrator(
      fileSource: source,
      userDefaults: .absent,
      importer: ImporterDouble()).runForBootstrap()
    guard case .sourceConflict = result.outcome,
      case let .priorSource(repository) = result.readOnlyRecoveryEvidence
    else { throw TestFailure(description: "File conflict must retain prior read evidence") }
    try check(
      result.selectedFallbackEvidence == nil,
      "File conflict still carries no selected read-write fallback evidence")
    let listed = try await repository.list()
    let loaded = try await repository.load(goalId: fileAggregate.id)
    try check(
      listed.map(\.goalId) == [fileAggregate.id] && loaded.aggregate == fileAggregate,
      "recovery evidence is bound to the same prior File repository")
    do {
      _ = try await repository.save(PlanningSaveRequest(
        aggregate: fileAggregate,
        expectedStoredVersion: fileAggregate.aggregateVersion,
        savedAt: fileAggregate.goal.updatedAt))
      throw TestFailure(description: "recovery evidence must reject save")
    } catch let error as PlanningLegacyReadOnlyRepositoryError {
      try check(error.code == .readOnly, "recovery evidence rejects save directly")
    }
    do {
      _ = try await repository.recover(goalId: fileAggregate.id)
      throw TestFailure(description: "recovery evidence must reject recover")
    } catch let error as PlanningLegacyReadOnlyRepositoryError {
      try check(error.code == .readOnly, "recovery evidence rejects recover directly")
    }
    let scans = await source.scanCount
    try check(scans == 1, "recovery evidence does not trigger a second source scan")
  }

  await run("selected migration conflicts never expose fallback repository evidence") {
    let fileImporter = ImporterDouble()
    try expectCompleted(try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: fileImporter).run())
    let changedFileDescriptor = try descriptor(
      kind: .fileRepository, aggregate: fileAggregate,
      sourceFingerprint: String(repeating: "9", count: 64),
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let changedFile = PlanningLegacyFileSelection.selected(
      descriptor: changedFileDescriptor, aggregate: fileAggregate,
      completedGoalIds: [])
    let completedDrift = try await makeOrchestrator(
      file: changedFile, userDefaults: .absent,
      importer: fileImporter).runForBootstrap()
    guard case .sourceConflict = completedDrift.outcome else {
      throw TestFailure(description: "completed File drift must conflict")
    }
    try check(
      completedDrift.selectedFallbackEvidence == nil,
      "completed File source drift cannot leak read-write evidence")

    let existingFileConflict = try await makeOrchestrator(
      file: changedFile, userDefaults: .absent,
      importer: fileImporter).runForBootstrap()
    guard case .sourceConflict = existingFileConflict.outcome else {
      throw TestFailure(description: "persisted File conflict must remain conflict")
    }
    try check(
      existingFileConflict.selectedFallbackEvidence == nil,
      "existing File conflict ledger cannot leak read-write evidence")

    let userDefaultsImporter = ImporterDouble()
    let noFile = PlanningLegacyFileSelection.noEligible(completedGoalIds: [])
    try expectCompleted(try await makeOrchestrator(
      file: noFile, userDefaults: udMapped,
      importer: userDefaultsImporter).run())
    let changedUDDescriptor = try descriptor(
      kind: .userDefaultsExpedition, aggregate: udAggregate,
      sourceFingerprint: String(repeating: "e", count: 64),
      candidateFingerprint: udDescriptor.candidateSetFingerprint)
    let changedUD = PlanningLegacyUserDefaultsMapping.mapped(
      descriptor: changedUDDescriptor, aggregate: udAggregate)
    let userDefaultsConflict = try await makeOrchestrator(
      file: noFile, userDefaults: changedUD,
      importer: userDefaultsImporter).runForBootstrap()
    guard case .sourceConflict = userDefaultsConflict.outcome else {
      throw TestFailure(description: "selected UserDefaults ledger must conflict")
    }
    try check(
      userDefaultsConflict.selectedFallbackEvidence == nil,
      "UserDefaults conflict cannot expose fallback evidence")
    let existingUserDefaultsConflict = try await makeOrchestrator(
      file: noFile, userDefaults: changedUD,
      importer: userDefaultsImporter).runForBootstrap()
    guard case .sourceConflict = existingUserDefaultsConflict.outcome else {
      throw TestFailure(description: "persisted UserDefaults conflict must remain conflict")
    }
    try check(
      existingUserDefaultsConflict.selectedFallbackEvidence == nil,
      "existing UserDefaults conflict ledger cannot expose fallback evidence")
  }

  await run("bootstrap consumes each source scan once and binds first selection evidence") {
    let fileRepository = AggregateRepositoryDouble([fileAggregate])
    let fileSource = SingleScanFileSourceDouble(
      firstSelection: fileSelected, repository: fileRepository)
    let absentUD = CountingUserDefaultsSourceDouble(.absent)
    let fileImporter = ImporterDouble()
    let fileRun = try await makeOrchestrator(
      fileSource: fileSource, userDefaultsSource: absentUD,
      importer: fileImporter).runForBootstrap()
    guard case .completed = fileRun.outcome,
      case let .file(descriptor, repository) = fileRun.selectedFallbackEvidence
    else { throw TestFailure(description: "first File selection must produce evidence") }
    let fileScans = await fileSource.scanCount
    let fileUDScans = await absentUD.scanCount
    let fileImports = await fileImporter.importedRequests
    try check(
      fileScans == 1 && fileUDScans == 1 && fileImports.count == 1,
      "File bootstrap scans each source once and imports at most once")
    let loadedFile = try await repository.load(goalId: descriptor.goalId)
    try check(
      descriptor == fileDescriptor && loadedFile.aggregate == fileAggregate,
      "File evidence remains bound to the first selected descriptor and repository")

    let noFileSource = SingleScanFileSourceDouble(
      firstSelection: .noEligible(completedGoalIds: []),
      repository: AggregateRepositoryDouble([]))
    let mappedUD = CountingUserDefaultsSourceDouble(udMapped)
    let udImporter = ImporterDouble()
    let udRun = try await makeOrchestrator(
      fileSource: noFileSource, userDefaultsSource: mappedUD,
      importer: udImporter).runForBootstrap()
    guard case .completed = udRun.outcome,
      case let .userDefaults(descriptor, repository) = udRun.selectedFallbackEvidence
    else { throw TestFailure(description: "first UserDefaults mapping must produce evidence") }
    let noFileScans = await noFileSource.scanCount
    let udScans = await mappedUD.scanCount
    let udImports = await udImporter.importedRequests
    try check(
      noFileScans == 1 && udScans == 1 && udImports.count == 1,
      "UserDefaults bootstrap scans each source once and imports at most once")
    let loadedUD = try await repository.load(goalId: descriptor.goalId)
    try check(
      descriptor == udDescriptor && loadedUD.aggregate == udAggregate,
      "UserDefaults evidence remains bound to the first mapped descriptor and snapshot")
  }

  await run("legacy run performs one scan and one migration execution") {
    let source = FileSourceDouble(fileSelected)
    let importer = ImporterDouble()
    try expectCompleted(try await makeOrchestrator(
      fileSource: source, userDefaults: .absent, importer: importer).run())
    let scans = await source.scanCount
    let imports = await importer.importedRequests
    try check(scans == 1, "run scans the File source exactly once")
    try check(imports.count == 1, "run executes transaction A exactly once")
  }

  await run("Swift transition planner mirrors Task3 status and drift priority") {
    let planner = PlanningLegacyMigrationPlanner()
    let request = try planner.makeImportRequest(
      source: fileDescriptor, aggregate: fileAggregate,
      migrationId: "migration-stable", migrationEventId: "event-stable",
      timestamp: fileAggregate.goal.updatedAt)
    let started = transitionLedger(request: request, status: .started)
    let completed = transitionLedger(request: request, status: .completed)
    let failed = transitionLedger(request: request, status: .failed)
    let failedOwned = transitionLedger(
      request: request, status: .failed, failedOwnedRecordIds: [fileAggregate.id])
    let conflict = transitionLedger(request: request, status: .conflict)
    let changedSourceRequest = try planner.makeImportRequest(
      source: descriptor(
        kind: .fileRepository, aggregate: fileAggregate,
        sourceFingerprint: String(repeating: "8", count: 64),
        candidateFingerprint: fileDescriptor.candidateSetFingerprint),
      aggregate: fileAggregate, migrationId: request.migrationId,
      migrationEventId: "event-stable", timestamp: fileAggregate.goal.updatedAt)
    let candidateAndSourceChanged = try planner.makeImportRequest(
      source: descriptor(
        kind: .fileRepository, aggregate: fileAggregate,
        sourceFingerprint: String(repeating: "7", count: 64),
        candidateFingerprint: String(repeating: "6", count: 64)),
      aggregate: fileAggregate, migrationId: request.migrationId,
      migrationEventId: "event-stable", timestamp: fileAggregate.goal.updatedAt)
    let bindingMismatch = transitionLedger(
      request: request, status: .started,
      destinationFingerprint: String(repeating: "5", count: 64))
    let changedAggregate = aggregateWithContext(fileAggregate, "content-drift")
    let changedContentRequest = try planner.makeImportRequest(
      source: descriptor(
        kind: .fileRepository, aggregate: changedAggregate,
        sourceFingerprint: String(repeating: "8", count: 64),
        candidateFingerprint: fileDescriptor.candidateSetFingerprint),
      aggregate: changedAggregate, migrationId: request.migrationId,
      migrationEventId: "event-stable", timestamp: changedAggregate.goal.updatedAt)
    let destinationOnlyRequest = try planner.makeImportRequest(
      source: descriptor(
        kind: .fileRepository, aggregate: changedAggregate,
        sourceFingerprint: fileDescriptor.sourceFingerprint,
        candidateFingerprint: fileDescriptor.candidateSetFingerprint),
      aggregate: changedAggregate, migrationId: request.migrationId,
      migrationEventId: "event-stable", timestamp: changedAggregate.goal.updatedAt)
    let parity: [(PlanningLegacyMigrationTransitionPlan, String)] = [
      (planner.planTransition(ledger: nil, request: request), "start"),
      (planner.planTransition(ledger: bindingMismatch, request: request), "contractRejected"),
      (planner.planTransition(ledger: completed, request: candidateAndSourceChanged),
       "candidateSetDrift"),
      (planner.planTransition(ledger: completed, request: changedSourceRequest),
       "recordCompletedSourceConflict"),
      (planner.planTransition(ledger: completed, request: changedContentRequest),
       "recordCompletedSourceConflict"),
      (planner.planTransition(ledger: completed, request: destinationOnlyRequest),
       "contractRejected"),
      (planner.planTransition(ledger: completed, request: request), "completedNoOp"),
      (planner.planTransition(ledger: conflict, request: request), "conflictNoOp"),
      (planner.planTransition(ledger: failed, request: request), "retryFailed"),
      (planner.planTransition(ledger: failedOwned, request: destinationOnlyRequest),
       "resumeFailedCleanup"),
      (planner.planTransition(ledger: started, request: changedSourceRequest),
       "restartChangedStarted"),
      (planner.planTransition(ledger: started, request: changedContentRequest),
       "restartChangedStarted"),
      (planner.planTransition(ledger: started, request: destinationOnlyRequest),
       "contractRejected"),
      (planner.planTransition(ledger: started, request: request), "resumeStarted"),
    ]
    try check(
      parity.map { $0.0.actionName } == parity.map(\.1),
      "Swift plan action table matches Task3 transition order")
  }

  await run("actual File source enforces rank, completed history, and semantic-only ties") {
    let active = try clonedAggregate(
      fileAggregate, goalId: "goal-active", status: .active, normalizedText: "active")
    let draft = try clonedAggregate(
      fileAggregate, goalId: "goal-draft", status: .draft, normalizedText: "draft")
    let paused = try clonedAggregate(
      fileAggregate, goalId: "goal-paused", status: .paused, normalizedText: "paused")
    let completed = try clonedAggregate(
      fileAggregate, goalId: "goal-completed", status: .completed, normalizedText: "done")

    let activeDraft = PlanningLegacyFileSource(
      repository: AggregateRepositoryDouble([draft, active]))
    guard case let .selected(selected, _, completedIDs) = try await activeDraft.scan() else {
      throw TestFailure(description: "active+draft must select")
    }
    try check(selected.goalId == active.id && completedIDs.isEmpty, "active outranks draft")

    let pausedDraft = PlanningLegacyFileSource(
      repository: AggregateRepositoryDouble([paused, draft]))
    guard case let .selected(selected, _, _) = try await pausedDraft.scan() else {
      throw TestFailure(description: "paused+draft must select")
    }
    try check(selected.goalId == draft.id, "draft outranks paused")

    let completedActive = PlanningLegacyFileSource(
      repository: AggregateRepositoryDouble([completed, active]))
    guard case let .selected(selected, _, completedIDs) = try await completedActive.scan() else {
      throw TestFailure(description: "completed+active must select")
    }
    try check(
      selected.goalId == active.id && completedIDs == [completed.id],
      "completed remains history and is not resumed")

    let match = try clonedAggregate(
      fileAggregate, goalId: "goal-match", status: .draft, normalizedText: "same")
    let other = try clonedAggregate(
      fileAggregate, goalId: "goal-other", status: .draft, normalizedText: "other")
    let uniqueTie = PlanningLegacyFileSource(
      repository: AggregateRepositoryDouble([other, match]))
    let matchIdentity = try PlanningLegacyFileSource.semanticIdentity(for: match)
    guard case let .selected(selected, _, _) = try await uniqueTie.scan(
      legacySemanticIdentity: matchIdentity) else {
      throw TestFailure(description: "unique semantic match must resolve tie")
    }
    try check(selected.goalId == match.id, "unique full semantic match wins")
    guard case .selectionConflict = try await uniqueTie.scan() else {
      throw TestFailure(description: "tie without semantic match must conflict")
    }
    try check(true, "tie without semantic match conflicts")

    let secondMatch = try clonedAggregate(
      fileAggregate, goalId: "goal-match-2", status: .draft, normalizedText: "same")
    let multipleTie = PlanningLegacyFileSource(
      repository: AggregateRepositoryDouble([match, secondMatch]))
    guard case .selectionConflict = try await multipleTie.scan(
      legacySemanticIdentity: matchIdentity) else {
      throw TestFailure(description: "multiple semantic matches must conflict")
    }
    try check(true, "multiple semantic matches conflict")
  }

  await run("file source wins and preserves aggregate continuity") {
    let importer = ImporterDouble()
    let orchestrator = makeOrchestrator(file: fileSelected, userDefaults: udMapped, importer: importer)
    try expectCompleted(try await orchestrator.run())
    let requests = await importer.importedRequests
    try check(requests.count == 1, "one import")
    try check(requests[0].source.sourceKind == .fileRepository, "File priority")
    try check(requests[0].aggregate.aggregateVersion == fileAggregate.aggregateVersion, "version unchanged")
    try check(requests[0].aggregate.events == fileAggregate.events, "events unchanged")
    try check(requests[0].source.sourceFingerprint == fileDescriptor.sourceFingerprint, "File source fingerprint unchanged")
    let verifyCalls = await importer.verifyCalls
    let completeCalls = await importer.completeCalls
    try check(verifyCalls == 1 && completeCalls == 1, "two phases")
  }

  await run("ledger is read first and persisted File selection is fed into scanning") {
    let importer = ImporterDouble(crashes: [.afterA])
    let initialSource = FileSourceDouble(fileSelected)
    do {
      _ = try await makeOrchestrator(
        fileSource: initialSource, userDefaults: .absent, importer: importer).run()
      throw TestFailure(description: "expected interruption")
    } catch is PlanningLegacyMigrationInterruption {}
    let resumedSource = FileSourceDouble(fileSelected)
    try expectCompleted(try await makeOrchestrator(
      fileSource: resumedSource, userDefaults: .absent, importer: importer).run())
    let persisted = await resumedSource.persistedSelection
    try check(persisted?.selectedGoalId == fileDescriptor.goalId, "selected Goal persisted")
    try check(
      persisted?.candidateSetFingerprint == fileDescriptor.candidateSetFingerprint,
      "candidate-set fingerprint persisted")
    let ledgerReads = await importer.ledgerReads
    try check(ledgerReads >= 2, "ledger read before both selections")
  }

  await run("post-A ledger read is single-shot and fail-closed without cleanup") {
    let cases: [(ImportCrashPoint, String)] = [
      (.ledgerSecondUnknown, "MIGRATION_LEDGER_READ_FAILED"),
      (.ledgerSecondCorrupted, "MIGRATION_STORE_CORRUPTED"),
      (.ledgerSecondInvalid, "MIGRATION_STORE_CORRUPTED"),
    ]
    for (point, code) in cases {
      let importer = ImporterDouble(crashes: [point])
      let first = try await makeOrchestrator(
        file: fileSelected, userDefaults: .absent, importer: importer).run()
      guard case let .failed(error) = first,
        error.code == code, error.retryable == false
      else { throw TestFailure(description: "post-A \(point) must fail closed") }
      let reads = await importer.ledgerReads
      let discards = await importer.discardCalls
      let failures = await importer.failureRequests
      try check(reads == 2, "post-A \(point) performs one ledger read after import")
      try check(discards == 0 && failures.isEmpty, "post-A \(point) performs no cleanup")
      try expectCompleted(try await makeOrchestrator(
        file: fileSelected, userDefaults: .absent, importer: importer).run())
    }
  }

  await run("UserDefaults-only ledger does not create false File candidate drift") {
    let importer = ImporterDouble(crashes: [.afterA])
    do {
      _ = try await makeOrchestrator(
        file: .noEligible(completedGoalIds: []), userDefaults: udMapped,
        importer: importer).run()
      throw TestFailure(description: "expected interruption")
    } catch is PlanningLegacyMigrationInterruption {}
    let fileSource = FileSourceDouble(.noEligible(completedGoalIds: []))
    try expectCompleted(try await makeOrchestrator(
      fileSource: fileSource, userDefaults: udMapped, importer: importer,
      clock: "2036-01-02T03:04:05.000Z").run())
    let persisted = await fileSource.persistedSelection
    try check(persisted == nil, "UD binding is not passed to File source")
  }

  await run("File ledger ownership uses migration identity when UD Goal ID collides") {
    try check(udDescriptor.goalId == fileDescriptor.goalId, "fixture exercises Goal ID collision")
    let importer = ImporterDouble(crashes: [.afterA])
    do {
      _ = try await makeOrchestrator(
        fileSource: FileSourceDouble(fileSelected), userDefaults: .absent,
        importer: importer, idProvider: SourceAwareIDs()).run()
      throw TestFailure(description: "expected interruption")
    } catch is PlanningLegacyMigrationInterruption {}
    let drift = PlanningLegacyFileSelection.candidateSetDrift(
      persistedSelectedGoalId: fileDescriptor.goalId,
      persistedCandidateSetFingerprint: fileDescriptor.candidateSetFingerprint,
      observedCandidateSetFingerprint: String(repeating: "3", count: 64),
      candidateSourceIds: [fileDescriptor.sourceId, "new-source"])
    let source = FileSourceDouble(drift)
    guard case .sourceConflict = try await makeOrchestrator(
      fileSource: source, userDefaults: udMapped, importer: importer,
      idProvider: SourceAwareIDs()).run()
    else { throw TestFailure(description: "File collision drift must block") }
    let persisted = await source.persistedSelection
    try check(
      persisted?.candidateSetFingerprint == fileDescriptor.candidateSetFingerprint,
      "File ledger selection is not mistaken for UD by shared Goal ID")
    let discards = await importer.discardCalls
    try check(discards == 0, "collision drift is read-only")
  }

  await run("File and UserDefaults semantic mismatch is a nonblocking retained warning") {
    let mismatchedDescriptor = PlanningSwiftDataSourceDescriptor(
      schemaVersion: udDescriptor.schemaVersion, sourceKind: udDescriptor.sourceKind,
      sourceId: udDescriptor.sourceId, sourceFingerprint: udDescriptor.sourceFingerprint,
      candidateSetFingerprint: udDescriptor.candidateSetFingerprint,
      eventHistoryFingerprint: udDescriptor.eventHistoryFingerprint,
      eventCount: udDescriptor.eventCount,
      lastEventAggregateVersion: udDescriptor.lastEventAggregateVersion,
      goalId: udDescriptor.goalId, goalStatus: udDescriptor.goalStatus,
      aggregateVersion: udDescriptor.aggregateVersion, validity: udDescriptor.validity,
      semanticIdentity: PlanningSwiftDataSemanticIdentity(
        normalizedGoalText: "different", goalFingerprint: String(repeating: "6", count: 64),
        architectureAndStageIdentity: "different"))
    let mismatched = PlanningLegacyUserDefaultsMapping.mapped(
      descriptor: mismatchedDescriptor, aggregate: udAggregate)
    let importer = ImporterDouble()
    let first = try await makeOrchestrator(
      file: fileSelected, userDefaults: mismatched, importer: importer).run()
    try expectCompleted(first)
    let firstWarning = reconciliationWarning(first)
    try check(firstWarning?.blocking == false, "warning is nonblocking")
    try check(firstWarning?.legacySourceId == udDescriptor.sourceId, "legacy source retained")
    let second = try await makeOrchestrator(
      file: fileSelected, userDefaults: mismatched, importer: importer).run()
    guard case .alreadyCompleted = second else {
      throw TestFailure(description: "expected completed retry")
    }
    try check(reconciliationWarning(second) == firstWarning, "warning survives completed retry")
  }

  await run("UserDefaults-only appends exactly one continuous migration event") {
    let importer = ImporterDouble()
    let orchestrator = makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: udMapped, importer: importer)
    try expectCompleted(try await orchestrator.run())
    let request = try await importer.importedRequests.first ?? {
      throw TestFailure(description: "missing request")
    }()
    try check(request.aggregate.aggregateVersion == 1, "aggregate version remains one")
    try check(request.aggregate.events.count == 1, "one migration Event")
    try check(
      request.aggregate.goal.updatedAt == "2026-07-22T12:00:00.000Z"
        && eventOccurredAt(request.aggregate.events.first) == "2026-07-22T12:00:00.000Z",
      "first import clock is persisted into migrated Goal and Event")
    try check(eventVersion(request.aggregate.events[0]) == 1, "Event begins strict sequence")
    try check(request.source.eventCount == 1 && request.source.lastEventAggregateVersion == 1, "descriptor continuity updated")
    try check(request.source.sourceFingerprint == udDescriptor.sourceFingerprint, "raw legacy fingerprint retained")
    try check(
      request.source.eventHistoryFingerprint != udDescriptor.eventHistoryFingerprint,
      "migration Event history fingerprint recalculated")
    try check(
      request.expectedDestinationFingerprint.count == 64
        && request.expectedDestinationFingerprint != udDescriptor.sourceFingerprint,
      "destination fingerprint recalculated from migrated record set")
    try check(request.aggregate.events[0] != .string(udDescriptor.sourceFingerprint), "raw source is not leaked")
    do {
      _ = try PlanningLegacyMigrationPlanner().makeImportRequest(
        source: udDescriptor, aggregate: udAggregate, migrationId: "invalid-clock",
        migrationEventId: "invalid-clock-event", timestamp: "not-a-timestamp")
      throw TestFailure(description: "invalid timestamp must reject")
    } catch PlanningLegacyMigrationPlanningError.invalidTimestamp {}
  }

  await run("UserDefaults request is deterministic across process clocks and resumes") {
    let preparedImporter = ImporterDouble(crashes: [.afterA])
    let firstPrepared = makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: udMapped,
      importer: preparedImporter, clock: "2026-07-22T12:00:00.000Z")
    do { _ = try await firstPrepared.run(); throw TestFailure(description: "expected interruption") }
    catch is PlanningLegacyMigrationInterruption {}
    let resumed = makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: udMapped,
      importer: preparedImporter, clock: "2036-01-02T03:04:05.000Z")
    try expectCompleted(try await resumed.run())
    let preparedRequests = await preparedImporter.importedRequests
    try check(
      preparedRequests.count == 1,
      "prepared restart verifies persisted request without regenerating transaction A")
    try check(
      eventOccurredAt(preparedRequests[0].aggregate.events.first)
        == "2026-07-22T12:00:00.000Z",
      "migration Event uses aggregate-stable timestamp")
    let preparedDiscards = await preparedImporter.discardCalls
    try check(preparedDiscards == 0, "prepared restart resumes without discard")

    let completedImporter = ImporterDouble()
    try expectCompleted(try await makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: udMapped,
      importer: completedImporter, clock: "2026-07-22T12:00:00.000Z").run())
    let completedRestart = try await makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: udMapped,
      importer: completedImporter, clock: "2036-01-02T03:04:05.000Z").run()
    guard case .alreadyCompleted = completedRestart else {
      throw TestFailure(description: "completed restart must be an idempotent no-op")
    }
    let completedRequests = await completedImporter.importedRequests
    try check(
      completedRequests.count == 1,
      "completed restart reads ledger without regenerating transaction A")
    let completedDiscards = await completedImporter.discardCalls
    try check(completedDiscards == 0, "completed restart never discards")
  }

  await run("selection conflict blocks import") {
    let importer = ImporterDouble()
    let conflict = PlanningLegacyFileSelection.selectionConflict(
      candidateSourceIds: ["a", "b"],
      candidateSetFingerprint: String(repeating: "2", count: 64), completedGoalIds: [])
    let outcome = try await makeOrchestrator(
      file: conflict, userDefaults: .absent, importer: importer).run()
    guard case .sourceConflict = outcome else { throw TestFailure(description: "expected conflict") }
    let requests = await importer.importedRequests
    try check(requests.isEmpty, "conflict performs no import")
  }

  await run("no source and completed-only File history are retained") {
    let noSourceImporter = ImporterDouble()
    let noSource = try await makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: .absent,
      importer: noSourceImporter).run()
    guard case let .noEligibleSource(ids) = noSource else {
      throw TestFailure(description: "expected no source")
    }
    try check(ids.isEmpty, "empty completed IDs")
    let completedOnly = try await makeOrchestrator(
      file: .noEligible(completedGoalIds: ["done-2", "done-1"]),
      userDefaults: .absent, importer: ImporterDouble()).run()
    guard case let .noEligibleSource(ids) = completedOnly else {
      throw TestFailure(description: "expected completed-only")
    }
    try check(ids == ["done-2", "done-1"], "completed history returned unchanged")
  }

  await run("UserDefaults conflict and unavailable remain typed and read-only") {
    let conflict = try await makeOrchestrator(
      file: .noEligible(completedGoalIds: []),
      userDefaults: .conflict(.ambiguousMilestoneTitle("Same")),
      importer: ImporterDouble()).run()
    guard case .sourceConflict = conflict else { throw TestFailure(description: "UD conflict") }
    let unavailable = try await makeOrchestrator(
      file: .noEligible(completedGoalIds: []),
      userDefaults: .unavailable(.corruptRoot), importer: ImporterDouble()).run()
    guard case let .sourceUnavailable(error) = unavailable else {
      throw TestFailure(description: "UD unavailable")
    }
    try check(error.category == "migrationFailure", "typed category")
    try check(error.messageKey == "planning.migration.source_unavailable", "redacted message key")
  }

  await run("completed retry is an idempotent no-op") {
    let importer = ImporterDouble()
    let orchestrator = makeOrchestrator(file: fileSelected, userDefaults: .absent, importer: importer)
    try expectCompleted(try await orchestrator.run())
    let second = try await orchestrator.run()
    guard case .alreadyCompleted = second else { throw TestFailure(description: "expected no-op") }
    let verifyCalls = await importer.verifyCalls
    let completeCalls = await importer.completeCalls
    try check(verifyCalls == 1, "completed retry does not verify")
    try check(completeCalls == 1, "completed retry does not run B")
  }

  await run("crashes before and after transaction A resume safely") {
    for point in [ImportCrashPoint.beforeA, .afterA] {
      let importer = ImporterDouble(crashes: [point])
      let orchestrator = makeOrchestrator(file: fileSelected, userDefaults: .absent, importer: importer)
      do { _ = try await orchestrator.run(); throw TestFailure(description: "expected interruption") }
      catch is PlanningLegacyMigrationInterruption {}
      try expectCompleted(try await orchestrator.run())
      let verifyCalls = await importer.verifyCalls
      let completeCalls = await importer.completeCalls
      try check(verifyCalls == 1, "fresh verify after \(point)")
      try check(completeCalls == 1, "complete after \(point)")
    }
  }

  await run("crashes during verify and around transaction B resume safely") {
    for point in [ImportCrashPoint.duringVerify, .beforeB, .afterB] {
      let importer = ImporterDouble(crashes: [point])
      let orchestrator = makeOrchestrator(file: fileSelected, userDefaults: .absent, importer: importer)
      do { _ = try await orchestrator.run(); throw TestFailure(description: "expected interruption") }
      catch is PlanningLegacyMigrationInterruption {}
      let resumed = try await orchestrator.run()
      if point == .afterB {
        guard case .alreadyCompleted = resumed else {
          throw TestFailure(description: "after B observes completion")
        }
      } else { try expectCompleted(resumed) }
      let verifies = await importer.verifyCalls
      try check(verifies == (point == .duringVerify || point == .beforeB ? 2 : 1), "fresh verify count \(point)")
    }
  }

  await run("verification mismatch cleans before independent failed ledger") {
    let importer = ImporterDouble(verificationMismatch: true)
    let outcome = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: importer).run()
    guard case .failed = outcome else { throw TestFailure(description: "expected failed") }
    let discardCalls = await importer.discardCalls
    let failureRequests = await importer.failureRequests
    try check(discardCalls == 1, "bounded discard first")
    try check(failureRequests.count == 1, "failure ledger second")
    let request = try failureRequests.first ?? {
      throw TestFailure(description: "missing failure")
    }()
    try check(request.failure.category == "migrationFailure", "typed failure")
    try check(!request.failure.messageKey.contains(fileAggregate.goal.originalText), "redacted failure")
  }

  await run("started source change durably fails old binding before fresh import") {
    let importer = ImporterDouble(crashes: [.afterA])
    do {
      _ = try await makeOrchestrator(
        file: fileSelected, userDefaults: .absent, importer: importer).run()
      throw TestFailure(description: "expected interruption")
    } catch is PlanningLegacyMigrationInterruption {}
    let changedDescriptor = try descriptor(
      kind: .fileRepository, aggregate: fileAggregate,
      sourceFingerprint: String(repeating: "5", count: 64),
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let changedSelection = PlanningLegacyFileSelection.selected(
      descriptor: changedDescriptor, aggregate: fileAggregate, completedGoalIds: [])
    try expectCompleted(try await makeOrchestrator(
      file: changedSelection, userDefaults: .absent, importer: importer).run())
    let failures = await importer.failureRequests
    try check(failures.count == 1, "old binding recorded failed exactly once")
    try check(
      failures[0].sourceFingerprint == fileDescriptor.sourceFingerprint,
      "failed ledger uses old source fingerprint")
    try check(
      failures[0].candidateSetFingerprint == fileDescriptor.candidateSetFingerprint,
      "failed ledger uses old candidate-set fingerprint")
    let discards = await importer.discardCalls
    try check(discards == 2, "prepared and failed ledgers discarded in order")
    let imports = await importer.importedRequests
    try check(imports.count == 2 && imports.last?.source == changedDescriptor, "fresh source imported")
  }

  await run("real content drift follows source-before-destination priority") {
    let changedAggregate = aggregateWithContext(fileAggregate, "changed-content")
    let changedDescriptor = try descriptor(
      kind: .fileRepository, aggregate: changedAggregate,
      sourceFingerprint: String(repeating: "2", count: 64),
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let changedSelection = PlanningLegacyFileSelection.selected(
      descriptor: changedDescriptor, aggregate: changedAggregate, completedGoalIds: [])

    let startedImporter = ImporterDouble(crashes: [.afterA])
    do {
      _ = try await makeOrchestrator(
        file: fileSelected, userDefaults: .absent, importer: startedImporter).run()
      throw TestFailure(description: "expected interruption")
    } catch is PlanningLegacyMigrationInterruption {}
    try expectCompleted(try await makeOrchestrator(
      file: changedSelection, userDefaults: .absent, importer: startedImporter).run())
    let restartedImports = await startedImporter.importedRequests
    let restartedDiscards = await startedImporter.discardCalls
    try check(
      restartedImports.count == 2 && restartedImports.last?.aggregate == changedAggregate,
      "started source and destination drift imports changed aggregate")
    try check(restartedDiscards == 2, "started drift cleans old rows and failed marker")

    let destinationOnlyImporter = ImporterDouble()
    try expectCompleted(try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: destinationOnlyImporter).run())
    let destinationOnlyDescriptor = try descriptor(
      kind: .fileRepository, aggregate: changedAggregate,
      sourceFingerprint: fileDescriptor.sourceFingerprint,
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let rejected = try await makeOrchestrator(
      file: .selected(
        descriptor: destinationOnlyDescriptor, aggregate: changedAggregate,
        completedGoalIds: []),
      userDefaults: .absent, importer: destinationOnlyImporter).run()
    guard case let .failed(error) = rejected,
      error.code == "MIGRATION_TRANSITION_REJECTED", !error.retryable
    else { throw TestFailure(description: "destination-only drift must reject") }
    let destinationOnlyDiscards = await destinationOnlyImporter.discardCalls
    let destinationOnlyConflicts = await destinationOnlyImporter.conflictRequests
    try check(destinationOnlyDiscards == 0,
      "destination-only drift never cleans completed rows")
    try check(destinationOnlyConflicts.isEmpty,
      "destination-only drift does not record a source conflict")
  }

  await run("failed-owned recovery cleans once and retries only on next launch") {
    let planner = PlanningLegacyMigrationPlanner()
    let originalRequest = try planner.makeImportRequest(
      source: fileDescriptor, aggregate: fileAggregate,
      migrationId: "migration-stable", migrationEventId: "event-migration-stable",
      timestamp: fileAggregate.goal.updatedAt)
    let existingFailure = PlanningSwiftDataRedactedError(
      category: "migrationFailure", code: "CRASHED_CLEANUP", retryable: true,
      messageKey: "planning.migration.crashed_cleanup")
    let importer = ImporterDouble()
    await importer.installFailedOwned(request: originalRequest, failure: existingFailure)

    let changedAggregate = aggregateWithContext(fileAggregate, "failed-owned-new-content")
    let changedDescriptor = try descriptor(
      kind: .fileRepository, aggregate: changedAggregate,
      sourceFingerprint: String(repeating: "d", count: 64),
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let changedSelection = PlanningLegacyFileSelection.selected(
      descriptor: changedDescriptor, aggregate: changedAggregate, completedGoalIds: [])
    let cleanupOutcome = try await makeOrchestrator(
      file: changedSelection, userDefaults: .absent, importer: importer).run()
    guard case let .failed(failure) = cleanupOutcome, failure == existingFailure else {
      throw TestFailure(description: "cleanup launch must return existing failure")
    }
    let cleanupDiscards = await importer.discardCalls
    let cleanupImports = await importer.importedRequests
    try check(cleanupDiscards == 1, "failed-owned cleanup discards exactly once")
    try check(cleanupImports.isEmpty, "cleanup launch performs no fresh A")

    try expectCompleted(try await makeOrchestrator(
      file: changedSelection, userDefaults: .absent, importer: importer).run())
    let imports = await importer.importedRequests
    let totalDiscards = await importer.discardCalls
    try check(
      totalDiscards == 2 && imports.count == 1
        && imports[0].aggregate == changedAggregate,
      "next launch removes empty failed marker then imports current aggregate")
  }

  await run("failed-owned recovery reports cleanup and reread store failures precisely") {
    let planner = PlanningLegacyMigrationPlanner()
    let request = try planner.makeImportRequest(
      source: fileDescriptor, aggregate: fileAggregate,
      migrationId: "migration-stable", migrationEventId: "event-migration-stable",
      timestamp: fileAggregate.goal.updatedAt)
    let failure = PlanningSwiftDataRedactedError(
      category: "migrationFailure", code: "CRASHED_CLEANUP", retryable: true,
      messageKey: "planning.migration.crashed_cleanup")

    let corrupted = ImporterDouble(crashes: [.discardCorrupted])
    await corrupted.installFailedOwned(request: request, failure: failure)
    guard case let .failed(corruptedError) = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: corrupted).run()
    else { throw TestFailure(description: "expected cleanup corruption") }
    try check(
      corruptedError.code == "MIGRATION_STORE_CORRUPTED" && !corruptedError.retryable,
      "failed-owned cleanup corruption is typed and nonretryable")
    let corruptedImports = await corrupted.importedRequests
    try check(corruptedImports.isEmpty,
      "cleanup corruption cannot start a fresh import")

    let rereadFailure = ImporterDouble(crashes: [.ledgerSecondUnknown])
    await rereadFailure.installFailedOwned(request: request, failure: failure)
    guard case let .failed(readError) = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: rereadFailure).run()
    else { throw TestFailure(description: "expected post-cleanup reread failure") }
    try check(
      readError.code == "MIGRATION_LEDGER_READ_FAILED" && !readError.retryable,
      "post-cleanup ledger reread failure is typed and nonretryable")
    let rereadImports = await rereadFailure.importedRequests
    try check(rereadImports.isEmpty,
      "failed reread cannot start a fresh import")
  }

  await run("started and failed candidate drift block without cleanup") {
    let startedImporter = ImporterDouble(crashes: [.afterA])
    do {
      _ = try await makeOrchestrator(
        file: fileSelected, userDefaults: .absent, importer: startedImporter).run()
      throw TestFailure(description: "expected interruption")
    } catch is PlanningLegacyMigrationInterruption {}
    let drift = PlanningLegacyFileSelection.candidateSetDrift(
      persistedSelectedGoalId: fileDescriptor.goalId,
      persistedCandidateSetFingerprint: fileDescriptor.candidateSetFingerprint,
      observedCandidateSetFingerprint: String(repeating: "4", count: 64),
      candidateSourceIds: [fileDescriptor.sourceId, "new"])
    guard case .sourceConflict = try await makeOrchestrator(
      file: drift, userDefaults: .absent, importer: startedImporter).run()
    else { throw TestFailure(description: "started drift must conflict") }
    let startedDiscards = await startedImporter.discardCalls
    try check(startedDiscards == 0, "started drift remains read-only")

    let failedImporter = ImporterDouble(verificationMismatch: true)
    guard case .failed = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: failedImporter).run()
    else { throw TestFailure(description: "expected failed ledger") }
    guard case .sourceConflict = try await makeOrchestrator(
      file: drift, userDefaults: .absent, importer: failedImporter).run()
    else { throw TestFailure(description: "failed drift must conflict") }
    let failedDiscards = await failedImporter.discardCalls
    try check(failedDiscards == 1, "failed drift does not discard failed ledger")
  }

  await run("cleanup failure never records a false failed ledger") {
    let importer = ImporterDouble(crashes: [.cleanup], verificationMismatch: true)
    let outcome = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: importer).run()
    guard case let .failed(error) = outcome else { throw TestFailure(description: "expected failure") }
    try check(error.code == "MIGRATION_CLEANUP_FAILED", "typed cleanup code")
    let failureRequests = await importer.failureRequests
    try check(failureRequests.isEmpty, "no failed ledger before cleanup")
  }

  await run("recordFailed failure and crash window remain retryable") {
    for point in [ImportCrashPoint.recordFailureBefore, .recordFailureAfter] {
      let importer = ImporterDouble(crashes: [point], verificationMismatch: true)
      let orchestrator = makeOrchestrator(file: fileSelected, userDefaults: .absent, importer: importer)
      if point == .recordFailureAfter {
        do { _ = try await orchestrator.run(); throw TestFailure(description: "expected crash") }
        catch is PlanningLegacyMigrationInterruption {}
      } else {
        let first = try await orchestrator.run()
        guard case let .failed(error) = first, error.code == "MIGRATION_FAILURE_RECORD_FAILED" else {
          throw TestFailure(description: "expected record failure")
        }
      }
      await importer.setVerificationMismatch(false)
      if point == .recordFailureBefore {
        let durableFailure = try await orchestrator.run()
        guard case .failed = durableFailure else {
          throw TestFailure(description: "restart must finish durable failure first")
        }
      }
      try expectCompleted(try await orchestrator.run())
      let expectedDiscards = point == .recordFailureBefore ? 3 : 2
      let discardCalls = await importer.discardCalls
      try check(discardCalls == expectedDiscards, "retry clears failed ledger only when present")
    }
  }

  await run("invalid receipts fail closed and never reinterpret corruption as cleanup") {
    let invalidPrepared = ImporterDouble(crashes: [.invalidPrepared])
    guard case .failed = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: invalidPrepared).run()
    else { throw TestFailure(description: "invalid prepared receipt") }
    let invalidPreparedFailures = await invalidPrepared.failureRequests
    try check(invalidPreparedFailures.count == 1, "invalid prepared is durably failed")

    let invalidDiscard = ImporterDouble(
      crashes: [.invalidDiscarded], verificationMismatch: true)
    let discardedOutcome = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: invalidDiscard).run()
    guard case let .failed(error) = discardedOutcome,
      error.code == "INVALID_DISCARDED_RECEIPT"
    else { throw TestFailure(description: "invalid discard receipt must fail closed") }
    let invalidDiscardFailures = await invalidDiscard.failureRequests
    try check(invalidDiscardFailures.isEmpty, "invalid discard cannot claim failed ledger")

    let corruptedVerify = ImporterDouble(crashes: [.verifyCorrupted])
    let corruptOutcome = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: corruptedVerify).run()
    guard case let .failed(error) = corruptOutcome, error.code == "MIGRATION_STORE_CORRUPTED"
    else { throw TestFailure(description: "typed corruption must remain explicit") }
    let corruptedDiscards = await corruptedVerify.discardCalls
    try check(corruptedDiscards == 0, "corruption is never cleanup-safe")
  }

  await run("verified completed and failed outputs reject extraneous or mismatched fields") {
    let invalidVerified = ImporterDouble(crashes: [.invalidVerified])
    guard case .failed = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: invalidVerified).run()
    else { throw TestFailure(description: "invalid verified receipt") }
    let verifiedFailures = await invalidVerified.failureRequests
    try check(verifiedFailures.count == 1, "invalid verified receipt cannot reach transaction B")

    let invalidCompleted = ImporterDouble(crashes: [.invalidCompleted])
    let completedOutcome = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: invalidCompleted).run()
    guard case let .failed(error) = completedOutcome,
      error.code == "INVALID_COMPLETED_RECEIPT"
    else { throw TestFailure(description: "invalid completed receipt") }
    let completedDiscards = await invalidCompleted.discardCalls
    let completedState = await invalidCompleted.stateKind()
    try check(
      completedDiscards == 0 && completedState == "completed",
      "completed transaction is never cleaned after malformed receipt")

    let invalidFailed = ImporterDouble(
      crashes: [.invalidFailedLedger], verificationMismatch: true)
    let failedOutcome = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: invalidFailed).run()
    guard case let .failed(error) = failedOutcome, error.code == "INVALID_FAILED_LEDGER"
    else { throw TestFailure(description: "invalid failed ledger") }
    let failedState = await invalidFailed.stateKind()
    try check(failedState == "failed", "invalid returned binding is not reinterpreted as cleanup")
  }

  await run("ledger read corruption and unknown failures do not scan or cleanup") {
    for point in [ImportCrashPoint.ledgerCorrupted, .ledgerInvalid, .ledgerUnknown] {
      let importer = ImporterDouble(crashes: [point])
      let source = FileSourceDouble(fileSelected)
      guard case .failed = try await makeOrchestrator(
        fileSource: source, userDefaults: .absent, importer: importer).run()
      else { throw TestFailure(description: "ledger read must fail closed") }
      let scans = await source.scanCount
      let discards = await importer.discardCalls
      try check(scans == 0, "source not scanned after ledger failure")
      try check(discards == 0, "ledger failure never cleans")
    }
  }

  await run("typed corruption stays nonretryable across B cleanup failure and conflict writes") {
    let transactionB = ImporterDouble(crashes: [.completeCorrupted])
    let bOutcome = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: transactionB).run()
    guard case let .failed(bError) = bOutcome,
      bError.code == "MIGRATION_STORE_CORRUPTED", bError.retryable == false
    else { throw TestFailure(description: "transaction B corruption") }
    let bState = await transactionB.stateKind()
    let bDiscards = await transactionB.discardCalls
    try check(bState == "started" && bDiscards == 0, "B corruption never cleans")

    let discard = ImporterDouble(crashes: [.discardCorrupted], verificationMismatch: true)
    let discardOutcome = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: discard).run()
    guard case let .failed(discardError) = discardOutcome,
      discardError.code == "MIGRATION_STORE_CORRUPTED", discardError.retryable == false
    else { throw TestFailure(description: "discard corruption") }
    let discardFailures = await discard.failureRequests
    try check(discardFailures.isEmpty, "discard corruption never records failed")

    let recordFailed = ImporterDouble(
      crashes: [.recordFailureCorrupted], verificationMismatch: true)
    let recordOutcome = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: recordFailed).run()
    guard case let .failed(recordError) = recordOutcome,
      recordError.code == "MIGRATION_STORE_CORRUPTED", recordError.retryable == false
    else { throw TestFailure(description: "recordFailed corruption") }
    let recordState = await recordFailed.stateKind()
    try check(recordState == "started", "recordFailed corruption retains cleanup marker")

    let conflict = ImporterDouble(crashes: [.recordConflictCorrupted])
    try expectCompleted(try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: conflict).run())
    let changedDescriptor = try descriptor(
      kind: .fileRepository, aggregate: fileAggregate,
      sourceFingerprint: String(repeating: "8", count: 64),
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let conflictOutcome = try await makeOrchestrator(
      file: .selected(
        descriptor: changedDescriptor, aggregate: fileAggregate, completedGoalIds: []),
      userDefaults: .absent, importer: conflict).run()
    guard case let .failed(conflictError) = conflictOutcome,
      conflictError.code == "MIGRATION_STORE_CORRUPTED", conflictError.retryable == false
    else { throw TestFailure(description: "conflict record corruption") }
    let conflictDiscards = await conflict.discardCalls
    try check(conflictDiscards == 0, "conflict corruption never cleans completed rows")
  }

  await run("task cancellation always propagates without unsafe cleanup") {
    let ordinaryCases: [(ImportCrashPoint, Bool, String)] = [
      (.cancelBeforeA, false, "empty"),
      (.cancelAfterA, false, "started"),
      (.cancelVerify, false, "started"),
      (.cancelBeforeB, false, "started"),
      (.cancelAfterB, false, "completed"),
      (.cancelCleanup, true, "started"),
      (.cancelRecordFailure, true, "started"),
    ]
    for (point, mismatch, expectedState) in ordinaryCases {
      let importer = ImporterDouble(crashes: [point], verificationMismatch: mismatch)
      let orchestrator = makeOrchestrator(
        file: fileSelected, userDefaults: .absent, importer: importer)
      var propagated = false
      do { _ = try await orchestrator.run() }
      catch is CancellationError { propagated = true }
      try check(propagated, "CancellationError propagates at \(point)")
      let state = await importer.stateKind()
      try check(state == expectedState, "safe state retained at \(point)")
    }

    let conflictImporter = ImporterDouble(crashes: [.cancelConflict])
    try expectCompleted(try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: conflictImporter).run())
    let changedDescriptor = try descriptor(
      kind: .fileRepository, aggregate: fileAggregate,
      sourceFingerprint: String(repeating: "8", count: 64),
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let changed = makeOrchestrator(
      file: .selected(descriptor: changedDescriptor, aggregate: fileAggregate, completedGoalIds: []),
      userDefaults: .absent, importer: conflictImporter)
    var conflictCancellationPropagated = false
    do { _ = try await changed.run() }
    catch is CancellationError { conflictCancellationPropagated = true }
    try check(conflictCancellationPropagated, "CancellationError propagates during conflict recording")
    let conflictState = await conflictImporter.stateKind()
    try check(conflictState == "completed", "completed rows remain intact after cancellation")

    let fileCancellationImporter = ImporterDouble()
    let fileCancellationOrchestrator = PlanningLegacyMigrationOrchestrator(
      fileSource: CancellingFileSourceDouble(),
      userDefaultsSource: UserDefaultsSourceDouble(mapping: .absent),
      planner: PlanningLegacyMigrationPlanner(), importer: fileCancellationImporter,
      clock: FixedClock(value: "2026-07-22T12:00:00.000Z"),
      idProvider: FixedIDs(migration: "migration-stable", event: "event-migration-stable"))
    var fileCancellationPropagated = false
    do { _ = try await fileCancellationOrchestrator.run() }
    catch is CancellationError { fileCancellationPropagated = true }
    try check(fileCancellationPropagated, "CancellationError propagates during File scan")
    let fileCancellationRequests = await fileCancellationImporter.importedRequests
    try check(fileCancellationRequests.isEmpty, "cancelled File scan performs no import")
  }

  await run("completed source change is a blocking conflict and is never discarded") {
    let importer = ImporterDouble()
    let original = makeOrchestrator(file: fileSelected, userDefaults: .absent, importer: importer)
    try expectCompleted(try await original.run())
    let changedDescriptor = try descriptor(
      kind: .fileRepository, aggregate: fileAggregate,
      sourceFingerprint: String(repeating: "9", count: 64),
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let changed = makeOrchestrator(
      file: .selected(descriptor: changedDescriptor, aggregate: fileAggregate, completedGoalIds: []),
      userDefaults: .absent, importer: importer)
    let outcome = try await changed.run()
    guard case let .sourceConflict(conflict) = outcome else {
      throw TestFailure(description: "expected changed-source conflict")
    }
    let persisted = await importer.persistedConflictLedger()
    try check(
      conflict.blocking && conflict.readOnly && !conflict.overwriteAllowed
        && persisted?.status == .conflict,
      "blocking conflict is persisted")
    let restarted = makeOrchestrator(
      file: .selected(descriptor: changedDescriptor, aggregate: fileAggregate, completedGoalIds: []),
      userDefaults: .absent, importer: importer)
    guard case .sourceConflict = try await restarted.run() else {
      throw TestFailure(description: "restart must recover persisted conflict")
    }
    let conflictRequestCount = await importer.conflictRequests.count
    let discardCount = await importer.discardCalls
    try check(
      conflictRequestCount == 1 && discardCount == 0,
      "restart recovers persisted conflict without another write or discard")
    let rowsPresent = await importer.completedRowsPresent()
    let completeCount = await importer.completeCalls
    try check(rowsPresent && completeCount == 1, "completed rows remain intact")
  }

  await run("completed candidate drift and tie remain read-only without conflict writes") {
    let changedBoth = try descriptor(
      kind: .fileRepository, aggregate: fileAggregate,
      sourceFingerprint: String(repeating: "4", count: 64),
      candidateFingerprint: String(repeating: "3", count: 64))
    for selection in [
      PlanningLegacyFileSelection.selected(
        descriptor: changedBoth, aggregate: fileAggregate, completedGoalIds: []),
      PlanningLegacyFileSelection.candidateSetDrift(
        persistedSelectedGoalId: fileDescriptor.goalId,
        persistedCandidateSetFingerprint: fileDescriptor.candidateSetFingerprint,
        observedCandidateSetFingerprint: String(repeating: "3", count: 64),
        candidateSourceIds: [fileDescriptor.sourceId, "new-source"]),
      PlanningLegacyFileSelection.selectionConflict(
        candidateSourceIds: [fileDescriptor.sourceId, "tie-source"],
        candidateSetFingerprint: String(repeating: "2", count: 64),
        completedGoalIds: []),
    ] {
      let importer = ImporterDouble()
      try expectCompleted(try await makeOrchestrator(
        file: fileSelected, userDefaults: .absent, importer: importer).run())
      guard case .sourceConflict = try await makeOrchestrator(
        file: selection, userDefaults: .absent, importer: importer).run()
      else { throw TestFailure(description: "completed selection ambiguity must conflict") }
      let discards = await importer.discardCalls
      let conflictRequests = await importer.conflictRequests
      let rowsPresent = await importer.completedRowsPresent()
      try check(discards == 0, "completed rows never discarded")
      try check(conflictRequests.isEmpty, "candidate ambiguity is not source conflict write")
      try check(rowsPresent, "completed rows retained")
    }
  }

  await run("conflict ledger write failure never discards completed rows") {
    let importer = ImporterDouble(crashes: [.recordConflictIO])
    try expectCompleted(try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: importer).run())
    let changedDescriptor = try descriptor(
      kind: .fileRepository, aggregate: fileAggregate,
      sourceFingerprint: String(repeating: "7", count: 64),
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let outcome = try await makeOrchestrator(
      file: .selected(descriptor: changedDescriptor, aggregate: fileAggregate, completedGoalIds: []),
      userDefaults: .absent, importer: importer).run()
    guard case let .failed(error) = outcome else {
      throw TestFailure(description: "expected typed conflict-record failure")
    }
    try check(error.code == "MIGRATION_CONFLICT_RECORD_FAILED", "typed conflict write code")
    let discardCalls = await importer.discardCalls
    try check(discardCalls == 0, "completed rows are never offered to cleanup")
    let rowsPresent = await importer.completedRowsPresent()
    try check(rowsPresent, "completed rows remain intact")
  }

  await run("real SwiftData repository migrates File and resumes completed state") {
    let container = try PlanningSwiftDataContainerFactory.makeInMemory()
    let repository = PlanningSwiftDataRepository(modelContainer: container)
    try expectCompleted(try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: repository).run())
    let loaded = try await repository.load(goalId: fileAggregate.id).aggregate
    try check(loaded.aggregateVersion == fileAggregate.aggregateVersion, "File version unchanged")
    try check(loaded.events == fileAggregate.events, "File events unchanged")
    let completed = try await repository.currentMigrationLedger()
    try check(completed?.status == .completed, "real completed ledger persisted")
    try check(
      completed?.sourceFingerprint == fileDescriptor.sourceFingerprint,
      "File source fingerprint preserved")
    let fileDestination = try PlanningSwiftDataCodec.fingerprint(
      PlanningSwiftDataCodec.encode(fileAggregate, migrationId: "migration-stable"))
    try check(
      completed?.destinationFingerprint == fileDestination,
      "File destination fingerprint verified from normalized rows")

    let relaunched = PlanningSwiftDataRepository(modelContainer: container)
    guard case .alreadyCompleted = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: relaunched).run()
    else { throw TestFailure(description: "real repository restart must no-op") }
    let summaries = try await relaunched.list()
    try check(summaries.count == 1, "one mainline after restart")
  }

  await run("real SwiftData UserDefaults migration is clock-stable with exactly one event") {
    let container = try PlanningSwiftDataContainerFactory.makeInMemory()
    let repository = PlanningSwiftDataRepository(modelContainer: container)
    try expectCompleted(try await makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: udMapped,
      importer: repository, clock: "2026-07-22T12:00:00.000Z").run())
    let relaunched = PlanningSwiftDataRepository(modelContainer: container)
    guard case .alreadyCompleted = try await makeOrchestrator(
      file: .noEligible(completedGoalIds: []), userDefaults: udMapped,
      importer: relaunched, clock: "2036-01-02T03:04:05.000Z").run()
    else { throw TestFailure(description: "UD completed restart must no-op") }
    let loaded = try await relaunched.load(goalId: udAggregate.id).aggregate
    try check(loaded.aggregateVersion == 1, "UD aggregate version unchanged")
    try check(loaded.events.count == 1, "UD has exactly one migration event")
    try check(
      loaded.goal.updatedAt == "2026-07-22T12:00:00.000Z"
        && eventOccurredAt(loaded.events.first) == "2026-07-22T12:00:00.000Z",
      "UD event timestamp is independent of process clock")
    let ledger = try await relaunched.currentMigrationLedger()
    try check(
      ledger?.preparedAt == "2026-07-22T12:00:00.000Z",
      "UD ledger persists first-import clock")
    try check(
      ledger?.sourceFingerprint == udDescriptor.sourceFingerprint,
      "UD raw-source fingerprint remains unchanged")
    let udDestination = try PlanningSwiftDataCodec.fingerprint(
      PlanningSwiftDataCodec.encode(loaded, migrationId: "migration-stable"))
    try check(
      ledger?.destinationFingerprint == udDestination,
      "UD destination fingerprint includes exactly the migration event")
  }

  await run("real SwiftData resumes cleanup marker before failed-ledger retry") {
    let beforeContainer = try PlanningSwiftDataContainerFactory.makeInMemory()
    let beforeRepository = PlanningSwiftDataRepository(modelContainer: beforeContainer)
    let beforeWrapper = InterruptingImporter(
      base: beforeRepository, forceVerificationMismatch: true,
      failurePoint: .beforeFailedLedger)
    let first = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: beforeWrapper).run()
    guard case let .failed(error) = first,
      error.code == "MIGRATION_FAILURE_RECORD_FAILED"
    else { throw TestFailure(description: "expected crash before failed ledger") }
    let cleanupMarker = try await beforeRepository.currentMigrationLedger()
    try check(cleanupMarker?.status == .started, "started marker survives cleaned rows")

    let rebuiltForFailure = PlanningSwiftDataRepository(modelContainer: beforeContainer)
    guard case .failed = try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: rebuiltForFailure).run()
    else { throw TestFailure(description: "restart must finish failed ledger") }
    let failed = try await rebuiltForFailure.currentMigrationLedger()
    try check(failed?.status == .failed, "failed becomes durable before retry")

    let rebuiltForRetry = PlanningSwiftDataRepository(modelContainer: beforeContainer)
    try expectCompleted(try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: rebuiltForRetry).run())
    let retriedLedger = try await rebuiltForRetry.currentMigrationLedger()
    try check(retriedLedger?.status == .completed,
      "next launch retries only after durable failed")

    let afterContainer = try PlanningSwiftDataContainerFactory.makeInMemory()
    let afterRepository = PlanningSwiftDataRepository(modelContainer: afterContainer)
    let afterWrapper = InterruptingImporter(
      base: afterRepository, forceVerificationMismatch: true,
      failurePoint: .afterFailedLedger)
    do {
      _ = try await makeOrchestrator(
        file: fileSelected, userDefaults: .absent, importer: afterWrapper).run()
      throw TestFailure(description: "expected crash after failed ledger")
    } catch is PlanningLegacyMigrationInterruption {}
    let afterRebuild = PlanningSwiftDataRepository(modelContainer: afterContainer)
    let afterCrashLedger = try await afterRebuild.currentMigrationLedger()
    try check(afterCrashLedger?.status == .failed, "failed ledger survives process crash")
    try expectCompleted(try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: afterRebuild).run())
  }

  await run("real SwiftData persists completed source conflict without cleanup") {
    let container = try PlanningSwiftDataContainerFactory.makeInMemory()
    let repository = PlanningSwiftDataRepository(modelContainer: container)
    try expectCompleted(try await makeOrchestrator(
      file: fileSelected, userDefaults: .absent, importer: repository).run())
    let changedAggregate = aggregateWithContext(fileAggregate, "real-completed-content-drift")
    let changedDescriptor = try descriptor(
      kind: .fileRepository, aggregate: changedAggregate,
      sourceFingerprint: String(repeating: "9", count: 64),
      candidateFingerprint: fileDescriptor.candidateSetFingerprint)
    let changed = PlanningLegacyFileSelection.selected(
      descriptor: changedDescriptor, aggregate: changedAggregate, completedGoalIds: [])
    let conflictRun = try await makeOrchestrator(
      file: changed, userDefaults: .absent,
      importer: repository).runForBootstrap()
    guard case .sourceConflict = conflictRun.outcome else {
      throw TestFailure(description: "real completed source change must conflict")
    }
    try check(
      conflictRun.selectedFallbackEvidence == nil,
      "real SwiftData completed drift cannot expose File fallback evidence")
    let conflict = try await repository.currentMigrationLedger()
    try check(conflict?.status == .conflict, "real conflict ledger persisted")
    let rebuilt = PlanningSwiftDataRepository(modelContainer: container)
    guard case .sourceConflict = try await makeOrchestrator(
      file: changed, userDefaults: .absent, importer: rebuilt).run()
    else { throw TestFailure(description: "real conflict restart must recover") }
    let retained = try await rebuilt.load(goalId: fileAggregate.id).aggregate
    try check(retained == fileAggregate, "completed rows remain unchanged")
  }

  return TestSummary(casesPassed: casesPassed, checksPassed: checksPassed, failures: failures)
}

@main
private enum PlanningLegacyMigrationTests {
  static func main() async {
    let path = CommandLine.arguments.dropFirst().first ?? ""
    let summary = await runCases(fixturePath: path)
    let data = try! JSONEncoder().encode(summary)
    print(String(data: data, encoding: .utf8)!)
  }
}
