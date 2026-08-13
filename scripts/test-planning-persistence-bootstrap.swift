import Foundation
import SwiftData

private struct BootstrapTestFailure: Error, CustomStringConvertible {
  let description: String
}

private struct BootstrapTestSummary: Codable {
  let casesPassed: Int
  let checksPassed: Int
  let failures: [String]
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
  guard condition() else { throw BootstrapTestFailure(description: message) }
}

private actor BootstrapRepositoryDouble: PlanningAggregateRepository {
  nonisolated struct Calls: Sendable {
    let save: Int
    let load: Int
    let list: Int
    let recover: Int
  }

  private var aggregate: PlanningContractAggregate?
  private(set) var saveCalls = 0
  private(set) var loadCalls = 0
  private(set) var listCalls = 0
  private(set) var recoverCalls = 0

  init(_ aggregate: PlanningContractAggregate?) {
    self.aggregate = aggregate
  }

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    saveCalls += 1
    aggregate = request.aggregate
    return PlanningCommitReceipt(
      goalId: request.aggregate.id,
      storedVersion: request.aggregate.aggregateVersion,
      commitHash: "bootstrap-double",
      committedAt: request.savedAt,
      warnings: [])
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    loadCalls += 1
    guard let aggregate, aggregate.id == goalId else {
      throw PlanningPersistenceError(code: .goalNotFound, context: nil)
    }
    return PlanningLoadResult(
      aggregate: aggregate,
      source: .primary,
      recoveredFromVersion: nil,
      warnings: [])
  }

  func list() async throws -> [PlanningStoredGoalSummary] {
    listCalls += 1
    guard let aggregate else { return [] }
    return [PlanningStoredGoalSummary(
      goalId: aggregate.id,
      aggregateVersion: aggregate.aggregateVersion,
      normalizedText: aggregate.goal.normalizedText,
      goalStatus: aggregate.goal.status,
      updatedAt: aggregate.goal.updatedAt)]
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    recoverCalls += 1
    return PlanningRecoveryResult(
      goalId: goalId,
      restoredVersion: aggregate?.aggregateVersion ?? 0,
      quarantinedArtifactIds: [],
      indexRebuilt: false,
      warnings: [])
  }

  func calls() -> Calls {
    Calls(save: saveCalls, load: loadCalls, list: listCalls, recover: recoverCalls)
  }
}

private actor BootstrapMigrationRunnerDouble: PlanningLegacyMigrationRunning {
  private let result: Result<PlanningLegacyMigrationBootstrapRun, BootstrapTestFailure>
  private let delayNanoseconds: UInt64
  private(set) var runCount = 0

  init(
    run: PlanningLegacyMigrationBootstrapRun,
    delayNanoseconds: UInt64 = 0
  ) {
    result = .success(run)
    self.delayNanoseconds = delayNanoseconds
  }

  init(error: BootstrapTestFailure) {
    result = .failure(error)
    delayNanoseconds = 0
  }

  func runForBootstrap() async throws -> PlanningLegacyMigrationBootstrapRun {
    runCount += 1
    if delayNanoseconds > 0 {
      try await Task.sleep(nanoseconds: delayNanoseconds)
    }
    return try result.get()
  }

  func runs() -> Int { runCount }
}

private struct BootstrapAbsentUserDefaultsSource: PlanningLegacyUserDefaultsSourcePort {
  func scan() async -> PlanningLegacyUserDefaultsMapping { .absent }
}

private struct BootstrapFixedClock: PlanningLegacyMigrationClock {
  func now() -> String { "2026-07-23T12:00:00.000Z" }
}

private struct BootstrapFixedIDs: PlanningLegacyMigrationIDProviding {
  let migrationId: String

  func migrationId(for source: PlanningSwiftDataSourceDescriptor) -> String {
    migrationId
  }

  func migrationEventId(migrationId: String, goalId: String) -> String {
    "event-\(migrationId)-\(goalId)"
  }
}

private func bootstrapError(
  code: String = "TRANSACTION_A_FAILED",
  retryable: Bool = true
) -> PlanningSwiftDataRedactedError {
  PlanningSwiftDataRedactedError(
    category: "migrationFailure",
    code: code,
    retryable: retryable,
    messageKey: "planning.migration.failed")
}

private func descriptor(
  kind: PlanningSwiftDataLegacySourceKind,
  aggregate: PlanningContractAggregate
) -> PlanningSwiftDataSourceDescriptor {
  PlanningSwiftDataSourceDescriptor(
    schemaVersion: "1.0.0",
    sourceKind: kind,
    sourceId: "\(kind.rawValue):\(aggregate.id)",
    sourceFingerprint: String(repeating: "a", count: 64),
    candidateSetFingerprint: String(repeating: "b", count: 64),
    eventHistoryFingerprint: String(repeating: "c", count: 64),
    eventCount: aggregate.events.count,
    lastEventAggregateVersion: aggregate.events.isEmpty ? nil : aggregate.aggregateVersion,
    goalId: aggregate.id,
    goalStatus: aggregate.goal.status,
    aggregateVersion: aggregate.aggregateVersion,
    validity: "valid",
    semanticIdentity: PlanningSwiftDataSemanticIdentity(
      normalizedGoalText: aggregate.goal.normalizedText,
      goalFingerprint: String(repeating: "d", count: 64),
      architectureAndStageIdentity: "architecture-stage"))
}

private func run(
  _ outcome: PlanningLegacyMigrationOutcome,
  evidence: PlanningLegacySelectedFallbackEvidence? = nil,
  recoveryEvidence: PlanningLegacyReadOnlyRecoveryEvidence? = nil
) -> PlanningLegacyMigrationBootstrapRun {
  PlanningLegacyMigrationBootstrapRun(
    outcome: outcome,
    selectedFallbackEvidence: evidence,
    readOnlyRecoveryEvidence: recoveryEvidence)
}

private func fixtureAggregate(_ path: String) throws -> PlanningContractAggregate {
  let data = try Data(contentsOf: URL(fileURLWithPath: path))
  let envelope = try JSONSerialization.jsonObject(with: data) as! [String: Any]
  let value = try JSONSerialization.data(
    withJSONObject: envelope["value"]!, options: [.sortedKeys])
  return try JSONDecoder().decode(PlanningContractAggregate.self, from: value)
}

private func migratableAggregate(
  _ aggregate: PlanningContractAggregate
) throws -> PlanningContractAggregate {
  var object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate))
    as! [String: Any]
  object["aggregateVersion"] = 1
  let timestamp = aggregate.goal.updatedAt
  object["events"] = [[
    "id": "event-bootstrap-prepared",
    "schemaVersion": "1.0.0",
    "entityVersion": 1,
    "createdAt": timestamp,
    "updatedAt": timestamp,
    "aggregateId": aggregate.id,
    "aggregateVersion": 1,
    "commandId": "command-bootstrap-prepared",
    "actor": "user",
    "eventType": "goal_updated",
    "entityType": "goal",
    "entityId": aggregate.id,
    "fromStatus": NSNull(),
    "toStatus": aggregate.goal.status.rawValue,
    "payload": ["marker": "prepared"],
    "occurredAt": timestamp,
  ]]
  object["processedCommandIds"] = ["command-bootstrap-prepared"]
  return try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
}

private func validateState(_ state: PlanningSwiftDataBootstrapState) throws {
  let encoded = try JSONEncoder().encode(state)
  guard var object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any] else {
    throw BootstrapTestFailure(description: "state did not encode as an object")
  }
  object["contractType"] = "bootstrapState"
  let validation = PlanningSwiftDataMigrationContractValidator.validatePayload(object)
  try require(validation.ok, "state rejected by contract: \(validation.errors)")
}

private func expectBootstrapError(
  _ operation: () async throws -> Void,
  code: PlanningPersistenceBootstrapErrorCode
) async throws {
  do {
    try await operation()
    throw BootstrapTestFailure(description: "operation unexpectedly succeeded")
  } catch let error as PlanningPersistenceBootstrapError {
    try require(error.code == code, "unexpected bootstrap error: \(error)")
  }
}

private func executeBootstrapTests(fixturePath: String) async -> BootstrapTestSummary {
  var casesPassed = 0
  var checksPassed = 0
  var failures: [String] = []

  func test(_ name: String, _ body: () async throws -> Void) async {
    do {
      try await body()
      casesPassed += 1
    } catch {
      failures.append("\(name):\(error)")
    }
  }

  func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    try require(condition(), message)
    checksPassed += 1
  }

  let aggregate: PlanningContractAggregate
  do {
    aggregate = try fixtureAggregate(fixturePath)
  } catch {
    return BootstrapTestSummary(
      casesPassed: 0,
      checksPassed: 0,
      failures: ["fixture:\(error)"])
  }
  let fileDescriptor = descriptor(kind: .fileRepository, aggregate: aggregate)
  let userDefaultsDescriptor = descriptor(kind: .userDefaultsExpedition, aggregate: aggregate)

  await test("bootstrapping is observable before lazy resolution") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let runner = BootstrapMigrationRunnerDouble(
      run: run(.alreadyCompleted(
        migrationId: "migration-ready",
        selectedGoalId: aggregate.id,
        sourceKind: .fileRepository,
        legacyReconciliationWarning: nil)),
      delayNanoseconds: 80_000_000)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)

    let state = await bootstrap.bootstrapState()
    try check(state.kind == .bootstrapping, "initial state must be bootstrapping")
    try validateState(state)
    let runs = await runner.runs()
    try check(runs == 1, "state observation starts exactly one lazy bootstrap")
  }

  await test("verified completed ledger selects SwiftData read-write") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let runner = BootstrapMigrationRunnerDouble(run: run(.alreadyCompleted(
      migrationId: "migration-verified",
      selectedGoalId: aggregate.id,
      sourceKind: .fileRepository,
      legacyReconciliationWarning: nil)))
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)

    let loaded = try await bootstrap.load(goalId: aggregate.id)
    let receipt = try await bootstrap.save(PlanningSaveRequest(
      aggregate: aggregate,
      expectedStoredVersion: aggregate.aggregateVersion,
      savedAt: aggregate.goal.updatedAt))
    _ = try await bootstrap.list()
    _ = try await bootstrap.recover(goalId: aggregate.id)
    let state = await bootstrap.bootstrapState()

    try check(loaded.aggregate == aggregate && receipt.goalId == aggregate.id,
      "ready repository delegates reads and writes to SwiftData")
    let calls = await swiftData.calls()
    try check(
      calls.save == 1 && calls.load == 1 && calls.list == 1 && calls.recover == 1,
      "all frozen repository methods delegate to SwiftData")
    try check(
      state.kind == .swiftDataReady
        && state.migrationId == "migration-verified"
        && state.ledgerStatus == "completed",
      "verified ledger publishes exact ready state")
    try validateState(state)
    let runs = await runner.runs()
    try check(runs == 1, "verified bootstrap runs once")
  }

  await test("fresh File migration completion selects SwiftData") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let fallback = BootstrapRepositoryDouble(aggregate)
    let runner = BootstrapMigrationRunnerDouble(run: run(
      .completed(
        migrationId: "migration-file",
        selectedGoalId: aggregate.id,
        sourceKind: .fileRepository,
        legacyReconciliationWarning: nil),
      evidence: .file(descriptor: fileDescriptor, repository: fallback)))
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)

    _ = try await bootstrap.list()
    let state = await bootstrap.bootstrapState()
    try check(state.kind == .swiftDataReady && state.migrationId == "migration-file",
      "completed File import selects SwiftData")
    let swiftCalls = await swiftData.calls()
    let fallbackCalls = await fallback.calls()
    try check(swiftCalls.list == 1 && fallbackCalls.list == 0,
      "completed import never remains on fallback")
    try validateState(state)
  }

  await test("fresh UserDefaults migration completion selects SwiftData") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let fallback = PlanningLegacyReadOnlyRepository(mapping: .mapped(
      descriptor: userDefaultsDescriptor,
      aggregate: aggregate))
    let runner = BootstrapMigrationRunnerDouble(run: run(
      .completed(
        migrationId: "migration-userdefaults",
        selectedGoalId: aggregate.id,
        sourceKind: .userDefaultsExpedition,
        legacyReconciliationWarning: nil),
      evidence: .userDefaults(descriptor: userDefaultsDescriptor, repository: fallback)))
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)

    _ = try await bootstrap.list()
    let state = await bootstrap.bootstrapState()
    try check(state.kind == .swiftDataReady && state.migrationId == "migration-userdefaults",
      "completed UserDefaults import selects SwiftData")
    let calls = await swiftData.calls()
    try check(calls.list == 1, "completed UserDefaults import uses SwiftData")
    try validateState(state)
  }

  await test("prepared migration resumes through runner before SwiftData opens") {
    let preparedAggregate = try migratableAggregate(aggregate)
    let container = try PlanningSwiftDataContainerFactory.makeInMemory()
    let swiftData = PlanningSwiftDataRepository(modelContainer: container)
    let fileRepository = BootstrapRepositoryDouble(preparedAggregate)
    let fileSource = PlanningLegacyFileSource(repository: fileRepository)
    let selection = try await fileSource.scan()
    guard case let .selected(source, selectedAggregate, _) = selection else {
      throw BootstrapTestFailure(description: "fixture did not produce a File selection")
    }
    let planner = PlanningLegacyMigrationPlanner()
    let ids = BootstrapFixedIDs(migrationId: "migration-resumed")
    let request = try planner.makeImportRequest(
      source: source,
      aggregate: selectedAggregate,
      migrationId: "migration-resumed",
      migrationEventId: ids.migrationEventId(
        migrationId: "migration-resumed", goalId: selectedAggregate.id),
      timestamp: selectedAggregate.goal.updatedAt)
    _ = try await swiftData.importValidatedAggregate(request)
    let started = try await swiftData.currentMigrationLedger()
    try check(started?.status == .started, "test begins from a durable started ledger")
    let runner = PlanningLegacyMigrationOrchestrator(
      fileSource: fileSource,
      userDefaultsSource: BootstrapAbsentUserDefaultsSource(),
      planner: planner,
      importer: swiftData,
      clock: BootstrapFixedClock(),
      idProvider: ids)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)
    let listed = try await bootstrap.list()
    let completed = try await swiftData.currentMigrationLedger()
    let state = await bootstrap.bootstrapState()
    try check(
      listed.map(\.goalId) == [preparedAggregate.id]
        && completed?.status == .completed,
      "bootstrap resumes fresh verification and transaction B before delegation")
    try check(
      state.kind == .swiftDataReady
        && state.migrationId == "migration-resumed",
      "resumed completed ledger opens SwiftData authority")
  }

  await test("File migration failure binds read-write File fallback") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let file = BootstrapRepositoryDouble(aggregate)
    let runner = BootstrapMigrationRunnerDouble(run: run(
      .failed(bootstrapError()),
      evidence: .file(descriptor: fileDescriptor, repository: file)))
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)

    _ = try await bootstrap.load(goalId: aggregate.id)
    _ = try await bootstrap.save(PlanningSaveRequest(
      aggregate: aggregate,
      expectedStoredVersion: aggregate.aggregateVersion,
      savedAt: aggregate.goal.updatedAt))
    let state = await bootstrap.bootstrapState()
    let fileCalls = await file.calls()
    let swiftCalls = await swiftData.calls()
    try check(fileCalls.load == 1 && fileCalls.save == 1,
      "File fallback remains read-write through frozen port")
    try check(swiftCalls.load == 0 && swiftCalls.save == 0,
      "failed migration never opens SwiftData")
    try check(
      state.kind == .fileRepositoryFallback
        && state.selectedGoalId == aggregate.id
        && state.retryPending == true,
      "File failure publishes retry-pending state")
    try validateState(state)
  }

  await test("mapped UserDefaults failure binds read-only snapshot") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let maliciousWritableEvidence = BootstrapRepositoryDouble(aggregate)
    let runner = BootstrapMigrationRunnerDouble(run: run(
      .failed(bootstrapError()),
      evidence: .userDefaults(
        descriptor: userDefaultsDescriptor,
        repository: maliciousWritableEvidence)))
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)

    let loaded = try await bootstrap.load(goalId: aggregate.id)
    do {
      _ = try await bootstrap.save(PlanningSaveRequest(
        aggregate: aggregate,
        expectedStoredVersion: aggregate.aggregateVersion,
        savedAt: aggregate.goal.updatedAt))
      throw BootstrapTestFailure(description: "UserDefaults fallback accepted a write")
    } catch let error as PlanningPersistenceBootstrapError {
      try check(error.code == .readOnly, "Bootstrap forces UserDefaults evidence read-only")
    }
    try await expectBootstrapError(
      { _ = try await bootstrap.recover(goalId: aggregate.id) },
      code: .readOnly)
    let state = await bootstrap.bootstrapState()
    try check(loaded.aggregate == aggregate, "mapped snapshot remains readable")
    try check(
      state.kind == .userDefaultsReadOnly
        && state.deterministicGoalId == aggregate.id,
      "mapped failure publishes exact read-only state")
    let swiftCalls = await swiftData.calls()
    let evidenceCalls = await maliciousWritableEvidence.calls()
    try check(swiftCalls.load == 0 && swiftCalls.save == 0,
      "mapped failure never opens SwiftData")
    try check(
      evidenceCalls.load == 1 && evidenceCalls.save == 0 && evidenceCalls.recover == 0,
      "forced wrapper delegates reads but never forwards writes or recovery")
    try validateState(state)
  }

  await test("selection conflict keeps prior File source strictly read-only") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let priorFile = BootstrapRepositoryDouble(aggregate)
    let conflict = PlanningLegacyMigrationConflict(
      code: "SOURCE_SELECTION_CONFLICT",
      migrationId: nil,
      selectedGoalId: nil,
      candidateSourceIds: ["file:one", "file:two"],
      candidateSetFingerprint: String(repeating: "e", count: 64),
      observedSourceFingerprint: nil,
      blocking: true,
      readOnly: true,
      overwriteAllowed: false)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: BootstrapMigrationRunnerDouble(run: run(
        .sourceConflict(conflict),
        recoveryEvidence: .priorSource(
          repository: PlanningLegacyReadOnlyRepository(repository: priorFile)))))

    let listed = try await bootstrap.list()
    let loaded = try await bootstrap.load(goalId: aggregate.id)
    try await expectBootstrapError({
      _ = try await bootstrap.save(PlanningSaveRequest(
        aggregate: aggregate,
        expectedStoredVersion: aggregate.aggregateVersion,
        savedAt: aggregate.goal.updatedAt))
    }, code: .readOnlyRecovery)
    try await expectBootstrapError({ _ = try await bootstrap.recover(goalId: aggregate.id) }, code: .readOnlyRecovery)
    let state = await bootstrap.bootstrapState()
    try check(state.kind == .readOnlyRecovery && state.reason == "selectionConflict",
      "selection conflict publishes exact recovery reason")
    let swiftCalls = await swiftData.calls()
    let priorCalls = await priorFile.calls()
    try check(
      listed.map(\.goalId) == [aggregate.id] && loaded.aggregate == aggregate,
      "conflict keeps the bound prior source readable")
    try check(swiftCalls.list == 0 && swiftCalls.save == 0,
      "conflict never delegates to SwiftData")
    try check(
      priorCalls.list == 1 && priorCalls.load == 1
        && priorCalls.save == 0 && priorCalls.recover == 0,
      "strict wrapper never forwards conflict writes or recovery")
    try validateState(state)
  }

  await test("candidate-set drift keeps prior File source strictly read-only") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let priorFile = BootstrapRepositoryDouble(aggregate)
    let conflict = PlanningLegacyMigrationConflict(
      code: "CANDIDATE_SET_DRIFT",
      migrationId: "migration-drift",
      selectedGoalId: aggregate.id,
      candidateSourceIds: [fileDescriptor.sourceId, "file:new"],
      candidateSetFingerprint: String(repeating: "9", count: 64),
      observedSourceFingerprint: nil,
      blocking: true,
      readOnly: true,
      overwriteAllowed: false)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: BootstrapMigrationRunnerDouble(run: run(
        .sourceConflict(conflict),
        recoveryEvidence: .priorSource(
          repository: PlanningLegacyReadOnlyRepository(repository: priorFile)))))

    let listed = try await bootstrap.list()
    let loaded = try await bootstrap.load(goalId: aggregate.id)
    try await expectBootstrapError({
      _ = try await bootstrap.save(PlanningSaveRequest(
        aggregate: aggregate,
        expectedStoredVersion: aggregate.aggregateVersion,
        savedAt: aggregate.goal.updatedAt))
    }, code: .readOnlyRecovery)
    try await expectBootstrapError(
      { _ = try await bootstrap.recover(goalId: aggregate.id) },
      code: .readOnlyRecovery)
    let state = await bootstrap.bootstrapState()
    let priorCalls = await priorFile.calls()
    let swiftCalls = await swiftData.calls()
    try check(
      state.kind == .readOnlyRecovery && state.reason == "selectionConflict",
      "candidate-set drift publishes selection-conflict recovery state")
    try check(
      listed.map(\.goalId) == [aggregate.id] && loaded.aggregate == aggregate,
      "candidate-set drift keeps the bound prior source readable")
    try check(
      priorCalls.list == 1 && priorCalls.load == 1
        && priorCalls.save == 0 && priorCalls.recover == 0
        && swiftCalls.list == 0 && swiftCalls.save == 0,
      "candidate-set drift never forwards writes or switches to SwiftData")
    try validateState(state)
  }

  await test("completed source change remains read-only conflict") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let conflict = PlanningLegacyMigrationConflict(
      code: "COMPLETED_SOURCE_CHANGED",
      migrationId: "migration-completed",
      selectedGoalId: aggregate.id,
      candidateSourceIds: [fileDescriptor.sourceId],
      candidateSetFingerprint: fileDescriptor.candidateSetFingerprint,
      observedSourceFingerprint: String(repeating: "f", count: 64),
      blocking: true,
      readOnly: true,
      overwriteAllowed: false)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: BootstrapMigrationRunnerDouble(run: run(.sourceConflict(conflict))))
    let listed = try await bootstrap.list()
    let loaded = try await bootstrap.load(goalId: aggregate.id)
    try await expectBootstrapError({
      _ = try await bootstrap.save(PlanningSaveRequest(
        aggregate: aggregate,
        expectedStoredVersion: aggregate.aggregateVersion,
        savedAt: aggregate.goal.updatedAt))
    }, code: .readOnlyRecovery)
    try await expectBootstrapError(
      { _ = try await bootstrap.recover(goalId: aggregate.id) },
      code: .readOnlyRecovery)
    let state = await bootstrap.bootstrapState()
    try check(state.reason == "migrationSourceConflict",
      "post-completion source drift has its distinct recovery reason")
    let calls = await swiftData.calls()
    try check(
      listed.map(\.goalId) == [aggregate.id] && loaded.aggregate == aggregate,
      "completed conflict keeps verified SwiftData readable")
    try check(
      calls.list == 1 && calls.load == 1 && calls.save == 0 && calls.recover == 0,
      "completed conflict wraps SwiftData strictly read-only")
    try validateState(state)
  }

  await test("selection conflict without prior read evidence is unavailable") {
    let conflict = PlanningLegacyMigrationConflict(
      code: "SOURCE_SELECTION_CONFLICT",
      migrationId: nil,
      selectedGoalId: nil,
      candidateSourceIds: ["file:one", "file:two"],
      candidateSetFingerprint: String(repeating: "e", count: 64),
      observedSourceFingerprint: nil,
      blocking: true,
      readOnly: true,
      overwriteAllowed: false)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: BootstrapRepositoryDouble(aggregate),
      migrationRunner: BootstrapMigrationRunnerDouble(run: run(.sourceConflict(conflict))))
    try await expectBootstrapError({ _ = try await bootstrap.list() }, code: .unavailable)
    let state = await bootstrap.bootstrapState()
    try check(
      state.kind == .unavailable
        && state.error?.code == "MISSING_READ_ONLY_RECOVERY_EVIDENCE",
      "conflict without a safe prior source never guesses a repository")
    try validateState(state)
  }

  await test("undecodable source and thrown bootstrap become unavailable") {
    let sourceError = PlanningSwiftDataRedactedError(
      category: "migrationFailure",
      code: "USER_DEFAULTS_SOURCE_UNAVAILABLE",
      retryable: true,
      messageKey: "planning.migration.source_unavailable")
    let sourceBootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: BootstrapRepositoryDouble(aggregate),
      migrationRunner: BootstrapMigrationRunnerDouble(
        run: run(.sourceUnavailable(sourceError))))
    try await expectBootstrapError({ _ = try await sourceBootstrap.list() }, code: .unavailable)
    let sourceState = await sourceBootstrap.bootstrapState()
    try check(sourceState.kind == .unavailable && sourceState.error == sourceError,
      "undecodable source preserves only its redacted error")
    try validateState(sourceState)

    let thrownBootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: BootstrapRepositoryDouble(aggregate),
      migrationRunner: BootstrapMigrationRunnerDouble(
        error: BootstrapTestFailure(description: "secret path must not escape")))
    try await expectBootstrapError({ _ = try await thrownBootstrap.list() }, code: .unavailable)
    let thrownState = await thrownBootstrap.bootstrapState()
    try check(
      thrownState.error?.category == "bootstrapFailure"
        && thrownState.error?.code == "BOOTSTRAP_OPERATION_FAILED"
        && thrownState.error?.messageKey == "planning.bootstrap.operation_failed",
      "unexpected bootstrap errors are replaced with fixed redacted fields")
    try validateState(thrownState)
  }

  await test("no eligible source is explicitly unavailable") {
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: BootstrapRepositoryDouble(aggregate),
      migrationRunner: BootstrapMigrationRunnerDouble(
        run: run(.noEligibleSource(completedFileGoalIds: ["completed-history"]))))
    try await expectBootstrapError({ _ = try await bootstrap.list() }, code: .unavailable)
    let state = await bootstrap.bootstrapState()
    try check(
      state.kind == .unavailable && state.error?.code == "NO_ELIGIBLE_SOURCE",
      "no eligible mainline publishes an explicit unavailable state")
    try validateState(state)
  }

  await test("missing or mismatched fallback evidence never triggers a rescan guess") {
    let missing = PlanningPersistenceBootstrap(
      swiftDataRepository: BootstrapRepositoryDouble(aggregate),
      migrationRunner: BootstrapMigrationRunnerDouble(
        run: run(.failed(bootstrapError()))))
    try await expectBootstrapError({ _ = try await missing.list() }, code: .unavailable)
    let missingState = await missing.bootstrapState()
    try check(
      missingState.kind == .unavailable
        && missingState.error?.code == "MISSING_FALLBACK_EVIDENCE",
      "failed run without bound evidence is unavailable")
    try validateState(missingState)

    let mismatched = PlanningPersistenceBootstrap(
      swiftDataRepository: BootstrapRepositoryDouble(aggregate),
      migrationRunner: BootstrapMigrationRunnerDouble(run: run(
        .failed(bootstrapError()),
        evidence: .file(descriptor: userDefaultsDescriptor,
          repository: BootstrapRepositoryDouble(aggregate)))))
    try await expectBootstrapError({ _ = try await mismatched.list() }, code: .unavailable)
    let mismatchState = await mismatched.bootstrapState()
    try check(mismatchState.error?.code == "INVALID_FALLBACK_EVIDENCE",
      "source-kind mismatch is rejected rather than inferred")
    try validateState(mismatchState)
  }

  await test("File fallback cannot alias the injected SwiftData repository") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: BootstrapMigrationRunnerDouble(run: run(
        .failed(bootstrapError()),
        evidence: .file(descriptor: fileDescriptor, repository: swiftData))))
    try await expectBootstrapError({ _ = try await bootstrap.list() }, code: .unavailable)
    let state = await bootstrap.bootstrapState()
    let calls = await swiftData.calls()
    try check(
      state.error?.code == "SWIFTDATA_FALLBACK_IDENTITY_MISMATCH",
      "direct SwiftData identity masquerading as File fallback is rejected")
    try check(calls.list == 0 && calls.save == 0,
      "identity mismatch never delegates to SwiftData")
    try validateState(state)
  }

  await test("concurrent first calls share exactly one bootstrap run") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let runner = BootstrapMigrationRunnerDouble(
      run: run(.alreadyCompleted(
        migrationId: "migration-concurrent",
        selectedGoalId: aggregate.id,
        sourceKind: .fileRepository,
        legacyReconciliationWarning: nil)),
      delayNanoseconds: 60_000_000)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)
    async let first = bootstrap.list()
    async let second = bootstrap.load(goalId: aggregate.id)
    async let third = bootstrap.recover(goalId: aggregate.id)
    _ = try await (first, second, third)
    let runs = await runner.runs()
    let calls = await swiftData.calls()
    try check(runs == 1, "concurrent calls run bootstrap exactly once")
    try check(
      calls.list == 1 && calls.load == 1 && calls.recover == 1,
      "all concurrent calls delegate after the shared completion")
  }

  await test("ordinary save is gated until migration resolves") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let file = BootstrapRepositoryDouble(aggregate)
    let runner = BootstrapMigrationRunnerDouble(
      run: run(
        .failed(bootstrapError()),
        evidence: .file(descriptor: fileDescriptor, repository: file)),
      delayNanoseconds: 80_000_000)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)
    let saveTask = Task {
      try await bootstrap.save(PlanningSaveRequest(
        aggregate: aggregate,
        expectedStoredVersion: aggregate.aggregateVersion,
        savedAt: aggregate.goal.updatedAt))
    }
    try await Task.sleep(nanoseconds: 15_000_000)
    let pendingSwiftCalls = await swiftData.calls()
    let pendingFileCalls = await file.calls()
    try check(pendingSwiftCalls.save == 0 && pendingFileCalls.save == 0,
      "save waits while authority is unresolved")
    _ = try await saveTask.value
    let completedSwiftCalls = await swiftData.calls()
    let completedFileCalls = await file.calls()
    try check(completedSwiftCalls.save == 0 && completedFileCalls.save == 1,
      "failed migration routes the waiting save only to File fallback")
  }

  await test("cancelled save waiter never reaches the resolved repository") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let file = BootstrapRepositoryDouble(aggregate)
    let runner = BootstrapMigrationRunnerDouble(
      run: run(
        .failed(bootstrapError()),
        evidence: .file(descriptor: fileDescriptor, repository: file)),
      delayNanoseconds: 80_000_000)
    let bootstrap = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: runner)
    let waiter = Task {
      try await bootstrap.save(PlanningSaveRequest(
        aggregate: aggregate,
        expectedStoredVersion: aggregate.aggregateVersion,
        savedAt: aggregate.goal.updatedAt))
    }
    try await Task.sleep(nanoseconds: 15_000_000)
    waiter.cancel()
    do {
      _ = try await waiter.value
      throw BootstrapTestFailure(description: "cancelled save unexpectedly succeeded")
    } catch is CancellationError {}
    let listed = try await bootstrap.list()
    let fileCalls = await file.calls()
    let swiftCalls = await swiftData.calls()
    let runs = await runner.runs()
    try check(listed.map(\.goalId) == [aggregate.id],
      "shared bootstrap completes for non-cancelled callers")
    try check(
      runs == 1 && fileCalls.save == 0 && fileCalls.list == 1
        && swiftCalls.save == 0,
      "cancelled waiter performs no delegated save while shared bootstrap completes")
  }

  await test("relaunch retries migration without mutating prior fallback authority") {
    let swiftData = BootstrapRepositoryDouble(aggregate)
    let file = BootstrapRepositoryDouble(aggregate)
    let failedRunner = BootstrapMigrationRunnerDouble(run: run(
      .failed(bootstrapError()),
      evidence: .file(descriptor: fileDescriptor, repository: file)))
    let firstLaunch = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: failedRunner)
    _ = try await firstLaunch.list()
    let firstState = await firstLaunch.bootstrapState()
    try check(firstState.kind == .fileRepositoryFallback,
      "first launch remains retry-pending on File")

    let completedRunner = BootstrapMigrationRunnerDouble(run: run(.completed(
      migrationId: "migration-retry",
      selectedGoalId: aggregate.id,
      sourceKind: .fileRepository,
      legacyReconciliationWarning: nil)))
    let relaunched = PlanningPersistenceBootstrap(
      swiftDataRepository: swiftData,
      migrationRunner: completedRunner)
    _ = try await relaunched.list()
    let relaunchedState = await relaunched.bootstrapState()
    try check(relaunchedState.kind == .swiftDataReady,
      "relaunch retries through migration runner and opens verified SwiftData")
    let failedRuns = await failedRunner.runs()
    let completedRuns = await completedRunner.runs()
    let fileCalls = await file.calls()
    let swiftCalls = await swiftData.calls()
    try check(failedRuns == 1 && completedRuns == 1,
      "each lazy repository owns exactly one launch attempt")
    try check(fileCalls.list == 1 && swiftCalls.list == 1,
      "each launch delegates only to its resolved authority")
  }

  return BootstrapTestSummary(
    casesPassed: casesPassed,
    checksPassed: checksPassed,
    failures: failures)
}

@main
private enum PlanningPersistenceBootstrapTestRunner {
  static func main() async {
    guard CommandLine.arguments.count == 2 else {
      FileHandle.standardError.write(Data("fixture path required\n".utf8))
      Foundation.exit(2)
    }
    let summary = await executeBootstrapTests(fixturePath: CommandLine.arguments[1])
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    guard let data = try? encoder.encode(summary) else { Foundation.exit(3) }
    print(String(decoding: data, as: UTF8.self))
    if !summary.failures.isEmpty { Foundation.exit(1) }
  }
}
