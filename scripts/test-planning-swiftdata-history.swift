import Foundation
import SwiftData

private struct TestFailure: Error, CustomStringConvertible { let description: String }
private struct HistorySummary: Codable {
  let casesPassed: Int
  let checksPassed: Int
  let failures: [String]
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
  guard condition() else { throw TestFailure(description: message) }
}

private func expectPersistenceError<T>(
  _ code: PlanningPersistenceErrorCode,
  _ operation: () async throws -> T
) async throws {
  do {
    _ = try await operation()
    throw TestFailure(description: "expected \(code.rawValue)")
  } catch let error as PlanningPersistenceError {
    try require(error.code == code, "expected \(code.rawValue), got \(error.code.rawValue)")
  }
}

private func expectIntegrityFailure<T>(
  _ operation: () async throws -> T
) async throws {
  do {
    _ = try await operation()
    throw TestFailure(description: "expected integrity failure")
  } catch let error as PlanningPersistenceError {
    try require(
      error.code == .integrityMismatch || error.code == .storeCorrupted,
      "expected integrity mismatch/store corrupted, got \(error.code.rawValue)")
  }
}

private func entityIDs(_ value: Any) -> Set<String> {
  if let object = value as? [String: Any] {
    var result = Set<String>()
    if let id = object["id"] as? String { result.insert(id) }
    for nested in object.values { result.formUnion(entityIDs(nested)) }
    return result
  }
  if let values = value as? [Any] {
    return values.reduce(into: Set<String>()) { $0.formUnion(entityIDs($1)) }
  }
  return []
}

private func replacingIDs(_ value: Any, mapping: [String: String]) -> Any {
  if let string = value as? String { return mapping[string] ?? string }
  if let object = value as? [String: Any] {
    return object.mapValues { replacingIDs($0, mapping: mapping) }
  }
  if let values = value as? [Any] { return values.map { replacingIDs($0, mapping: mapping) } }
  return value
}

private func event(goalId: String, version: Int, marker: String) -> [String: Any] {
  let timestamp = String(format: "2026-07-22T%02d:00:00.000Z", version)
  return [
    "id": "event-\(goalId)-\(version)", "schemaVersion": "1.0.0", "entityVersion": 1,
    "createdAt": timestamp, "updatedAt": timestamp, "aggregateId": goalId,
    "aggregateVersion": version, "commandId": "command-\(goalId)-\(version)",
    "actor": "user", "eventType": "goal_updated", "entityType": "goal",
    "entityId": goalId, "fromStatus": NSNull(), "toStatus": "active",
    "payload": ["marker": marker], "occurredAt": timestamp,
  ]
}

private func aggregate(
  fixtureURL: URL,
  goalId: String,
  version: Int,
  marker: String = "saved",
  completed: Bool = false
) throws -> PlanningContractAggregate {
  let envelope = try JSONSerialization.jsonObject(with: Data(contentsOf: fixtureURL)) as! [String: Any]
  let fixture = envelope["value"] as! [String: Any]
  var mapping: [String: String] = [:]
  for id in entityIDs(fixture) { mapping[id] = id == "goal-1" ? goalId : "\(goalId)-\(id)" }
  var object = replacingIDs(fixture, mapping: mapping) as! [String: Any]
  object["aggregateVersion"] = version
  var goal = object["goal"] as! [String: Any]
  goal["entityVersion"] = version
  goal["normalizedText"] = "Goal \(goalId)"
  goal["updatedAt"] = String(format: "2026-07-22T%02d:00:00.000Z", version)
  if completed { goal["status"] = "completed" }
  object["goal"] = goal
  object["events"] = (1...version).map {
    event(goalId: goalId, version: $0, marker: $0 == version ? marker : "saved")
  }
  let created = "2026-07-22T00:00:00.000Z"
  let updated = String(format: "2026-07-22T%02d:00:00.000Z", version)
  let stageId = (object["stages"] as! [[String: Any]])[0]["id"] as! String
  let roadmapVersionId = (object["roadmapVersions"] as! [[String: Any]])[0]["id"] as! String
  let stepId = (object["steps"] as! [[String: Any]])[0]["id"] as! String
  object["aiGenerations"] = [[
    "id": "ai-\(goalId)", "schemaVersion": "1.0.0", "entityVersion": 1,
    "createdAt": created, "updatedAt": updated, "goalId": goalId,
    "targetId": stageId, "status": "succeeded",
  ]]
  object["userCorrections"] = [[
    "id": "correction-\(goalId)", "schemaVersion": "1.0.0", "entityVersion": 1,
    "createdAt": created, "updatedAt": updated, "goalId": goalId,
    "targetId": stageId, "resultingVersionId": roadmapVersionId,
  ]]
  object["todayActionLinks"] = [[
    "id": "link-\(goalId)", "schemaVersion": "1.0.0", "entityVersion": 1,
    "createdAt": created, "updatedAt": updated, "stepId": stepId,
    "taskItemId": "task-\(goalId)",
  ]]
  object["processedCommandIds"] = (1...version).map { "command-\(goalId)-\($0)" }
  return try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
}

private func addingActiveRoadmapVersion(_ aggregate: PlanningContractAggregate) throws
  -> PlanningContractAggregate
{
  var object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate))
    as! [String: Any]
  var versions = object["roadmapVersions"] as! [[String: Any]]
  let oldID = versions[0]["id"] as! String
  let newID = "\(aggregate.id)-roadmap-version-2"
  var revision = versions[0]
  revision["id"] = newID
  revision["parentVersionId"] = oldID
  revision["changeReason"] = "v2 revision"
  revision["isActive"] = true
  versions.append(revision)
  object["roadmapVersions"] = versions
  var goal = object["goal"] as! [String: Any]
  goal["activeRoadmapVersionId"] = newID
  object["goal"] = goal
  var roadmaps = object["roadmaps"] as! [[String: Any]]
  roadmaps[0]["versionId"] = newID
  object["roadmaps"] = roadmaps
  return try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
}

private func replacingAggregate(
  _ request: PlanningSaveRequest,
  with aggregate: PlanningContractAggregate
) -> PlanningSaveRequest {
  PlanningSaveRequest(
    aggregate: aggregate, expectedStoredVersion: request.expectedStoredVersion,
    savedAt: request.savedAt)
}

private func request(
  fixtureURL: URL,
  goalId: String,
  version: Int,
  expected: Int,
  marker: String = "saved"
) throws -> PlanningSaveRequest {
  PlanningSaveRequest(
    aggregate: try aggregate(fixtureURL: fixtureURL, goalId: goalId, version: version, marker: marker),
    expectedStoredVersion: expected,
    savedAt: String(format: "2026-07-22T%02d:30:00.000Z", version))
}

private func counts(_ container: ModelContainer) throws -> (versions: Int, events: Int) {
  let context = ModelContext(container)
  context.autosaveEnabled = false
  return (
    try context.fetchCount(FetchDescriptor<PlanningRoadmapVersionRecord>()),
    try context.fetchCount(FetchDescriptor<PlanningEventRecord>()))
}

private func corruptCurrentRows(_ container: ModelContainer) throws {
  let context = ModelContext(container)
  context.autosaveEnabled = false
  let stages = try context.fetch(FetchDescriptor<PlanningStageRecord>())
  stages[0].payload = Data("{}".utf8)
  try context.save()
}

private func corruptCheckpoints(
  _ container: ModelContainer,
  where predicate: (PlanningEventRecord) -> Bool
) throws {
  let context = ModelContext(container)
  context.autosaveEnabled = false
  for event in try context.fetch(FetchDescriptor<PlanningEventRecord>())
  where PlanningSwiftDataCodec.isCheckpoint(event) && predicate(event) {
    event.payload = Data("{}".utf8)
  }
  try context.save()
}

private func importRequest(
  aggregate: PlanningContractAggregate,
  migrationId: String
) throws -> PlanningSwiftDataImportRequest {
  let aggregateObject = try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate))
    as! [String: Any]
  let destination = try PlanningSwiftDataCodec.fingerprint(
    PlanningSwiftDataCodec.encode(aggregate, migrationId: migrationId))
  let request = PlanningSwiftDataImportRequest(
    schemaVersion: "1.0.0", migrationId: migrationId,
    source: PlanningSwiftDataSourceDescriptor(
      schemaVersion: "1.0.0", sourceKind: .fileRepository,
      sourceId: "source-\(migrationId)",
      sourceFingerprint: String(repeating: "a", count: 64),
      candidateSetFingerprint: String(repeating: "c", count: 64),
      eventHistoryFingerprint: String(repeating: "e", count: 64),
      eventCount: aggregate.events.count,
      lastEventAggregateVersion: aggregate.aggregateVersion,
      goalId: aggregate.id, goalStatus: aggregate.goal.status,
      aggregateVersion: aggregate.aggregateVersion, validity: "valid",
      semanticIdentity: PlanningSwiftDataSemanticIdentity(
        normalizedGoalText: aggregate.goal.normalizedText,
        goalFingerprint: String(repeating: "f", count: 64),
        architectureAndStageIdentity:
          PlanningSwiftDataMigrationContractValidator.deriveArchitectureAndStageIdentity(
            aggregate: aggregateObject))),
    aggregate: aggregate, expectedDestinationFingerprint: destination,
    rowOwnershipField: "migrationId")
  let validation = PlanningSwiftDataMigrationContractValidator.validateImportRequest(request)
  try require(validation.ok, "test import request invalid: \(validation.errors)")
  return request
}

private func failedImportRequest(
  _ request: PlanningSwiftDataImportRequest,
  code: String = "VERIFY_FAILED",
  sourceFingerprint: String? = nil,
  destinationFingerprint: String? = nil,
  selectedGoalId: String? = nil,
  candidateSetFingerprint: String? = nil,
  preparedAt: String? = nil
) -> PlanningSwiftDataFailedImportRequest {
  PlanningSwiftDataFailedImportRequest(
    schemaVersion: request.schemaVersion,
    migrationId: request.migrationId,
    sourceFingerprint: sourceFingerprint ?? request.source.sourceFingerprint,
    destinationFingerprint: destinationFingerprint ?? request.expectedDestinationFingerprint,
    selectedGoalId: selectedGoalId ?? request.aggregate.id,
    candidateSetFingerprint: candidateSetFingerprint ?? request.source.candidateSetFingerprint,
    preparedAt: preparedAt ?? request.aggregate.goal.updatedAt,
    failure: PlanningSwiftDataRedactedError(
      category: "migrationFailure", code: code, retryable: true,
      messageKey: "planning.migration.failed"))
}

private func completedSourceConflictRequest(
  _ request: PlanningSwiftDataImportRequest,
  observed: String = String(repeating: "9", count: 64)
) -> PlanningSwiftDataCompletedSourceConflictRequest {
  PlanningSwiftDataCompletedSourceConflictRequest(
    schemaVersion: request.schemaVersion,
    migrationId: request.migrationId,
    observedSourceFingerprint: observed)
}

private func migrationLedger(_ container: ModelContainer, migrationId: String)
  throws -> PlanningSwiftDataMigrationLedger
{
  let context = ModelContext(container)
  context.autosaveEnabled = false
  let records = try context.fetch(FetchDescriptor<PlanningMigrationRecord>())
    .filter { $0.migrationId == migrationId }
  try require(records.count == 1, "expected one migration ledger")
  var object = try JSONSerialization.jsonObject(with: records[0].payload) as! [String: Any]
  object.removeValue(forKey: "contractType")
  return try JSONDecoder().decode(
    PlanningSwiftDataMigrationLedger.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
}

private func failedLedger(_ container: ModelContainer, migrationId: String)
  throws -> PlanningSwiftDataMigrationLedger
{
  try migrationLedger(container, migrationId: migrationId)
}

@discardableResult
private func markStartedLedgerFailed(
  _ container: ModelContainer,
  migrationId: String,
  ownedRecordIds: [String]? = nil
) throws -> PlanningSwiftDataMigrationLedger {
  let context = ModelContext(container)
  context.autosaveEnabled = false
  let records = try context.fetch(FetchDescriptor<PlanningMigrationRecord>())
    .filter { $0.migrationId == migrationId }
  try require(records.count == 1, "expected one migration ledger to mark failed")
  let record = records[0]
  var object = try JSONSerialization.jsonObject(with: record.payload) as! [String: Any]
  object["status"] = PlanningSwiftDataMigrationStatus.failed.rawValue
  if let ownedRecordIds { object["ownedRecordIds"] = ownedRecordIds }
  object["verifiedAt"] = NSNull()
  object["completedAt"] = NSNull()
  object["failure"] = [
    "category": "migrationFailure", "code": "CLEANUP_INTERRUPTED", "retryable": true,
    "messageKey": "planning.migration.failed",
  ]
  object["conflict"] = NSNull()
  record.status = PlanningSwiftDataMigrationStatus.failed.rawValue
  record.payload = try JSONSerialization.data(
    withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
  try context.save()
  return try migrationLedger(container, migrationId: migrationId)
}

private func invalidImportRequest(
  _ request: PlanningSwiftDataImportRequest,
  goalId: String? = nil,
  destinationFingerprint: String? = nil,
  ownership: String? = nil,
  goalFingerprint: String? = nil,
  architectureIdentity: String? = nil
) -> PlanningSwiftDataImportRequest {
  let source = request.source
  let semantic = source.semanticIdentity
  return PlanningSwiftDataImportRequest(
    schemaVersion: request.schemaVersion, migrationId: request.migrationId,
    source: PlanningSwiftDataSourceDescriptor(
      schemaVersion: source.schemaVersion, sourceKind: source.sourceKind,
      sourceId: source.sourceId, sourceFingerprint: source.sourceFingerprint,
      candidateSetFingerprint: source.candidateSetFingerprint,
      eventHistoryFingerprint: source.eventHistoryFingerprint,
      eventCount: source.eventCount,
      lastEventAggregateVersion: source.lastEventAggregateVersion,
      goalId: goalId ?? source.goalId, goalStatus: source.goalStatus,
      aggregateVersion: source.aggregateVersion, validity: source.validity,
      semanticIdentity: PlanningSwiftDataSemanticIdentity(
        normalizedGoalText: semantic.normalizedGoalText,
        goalFingerprint: goalFingerprint ?? semantic.goalFingerprint,
        architectureAndStageIdentity: architectureIdentity
          ?? semantic.architectureAndStageIdentity)),
    aggregate: request.aggregate,
    expectedDestinationFingerprint: destinationFingerprint
      ?? request.expectedDestinationFingerprint,
    rowOwnershipField: ownership ?? request.rowOwnershipField)
}

private func aggregateWithCollision(
  _ incoming: PlanningContractAggregate,
  stored: PlanningContractAggregate,
  collection: String
) throws -> PlanningContractAggregate {
  var object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(incoming))
    as! [String: Any]
  let storedObject = try JSONSerialization.jsonObject(with: JSONEncoder().encode(stored))
    as! [String: Any]
  let incomingID: String
  let storedID: String
  if collection == "goal" {
    incomingID = incoming.id
    storedID = stored.id
  } else {
    incomingID = (object[collection] as! [[String: Any]])[0]["id"] as! String
    storedID = (storedObject[collection] as! [[String: Any]])[0]["id"] as! String
  }
  object = replacingIDs(object, mapping: [incomingID: storedID]) as! [String: Any]
  return try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
}

private func migrationCounts(_ container: ModelContainer) throws -> (
  goals: Int, events: Int, migrations: Int
) {
  let context = ModelContext(container)
  context.autosaveEnabled = false
  return (
    try context.fetchCount(FetchDescriptor<PlanningGoalRecord>()),
    try context.fetchCount(FetchDescriptor<PlanningEventRecord>()),
    try context.fetchCount(FetchDescriptor<PlanningMigrationRecord>()))
}

private enum CompletedImportDamage: String {
  case missing, extra, tampered
}

private func damageCompletedImport(
  _ container: ModelContainer,
  migrationId: String,
  damage: CompletedImportDamage
) throws {
  let context = ModelContext(container)
  context.autosaveEnabled = false
  switch damage {
  case .missing:
    let record = try context.fetch(FetchDescriptor<PlanningStepRecord>())
      .first { $0.migrationId == migrationId }!
    context.delete(record)
  case .extra:
    let source = try context.fetch(FetchDescriptor<PlanningStepRecord>())
      .first { $0.migrationId == migrationId }!
    context.insert(try PlanningStepRecord(
      id: "extra-owned-step-\(migrationId)",
      metadata: PlanningSwiftDataRecordMetadataValues(
        schemaVersion: source.schemaVersion,
        entityVersion: source.entityVersion,
        createdAt: source.createdAt,
        updatedAt: source.updatedAt,
        migrationId: migrationId),
      milestoneId: "unattached-milestone-\(migrationId)",
      generationId: source.generationId,
      order: source.order,
      status: source.status,
      payload: source.payload))
  case .tampered:
    let record = try context.fetch(FetchDescriptor<PlanningGoalRecord>())
      .first { $0.migrationId == migrationId }!
    record.payload = Data("{}".utf8)
  }
  try context.save()
}

private enum ImportOutcome: Equatable { case success, failure(PlanningPersistenceErrorCode) }

private func importOutcome(
  _ repository: PlanningSwiftDataRepository,
  _ request: PlanningSwiftDataImportRequest
) async -> ImportOutcome {
  do {
    _ = try await repository.importValidatedAggregate(request)
    return .success
  } catch let error as PlanningPersistenceError {
    return .failure(error.code)
  } catch { return .failure(.ioOperationFailed) }
}

@main
@MainActor
private enum PlanningSwiftDataHistoryTests {
  static func main() async throws {
    let fixtureURL = URL(fileURLWithPath: CommandLine.arguments[1])
    var checksPassed = 0
    var casesPassed = 0
    var failures: [String] = []

    func run(_ name: String, _ operation: () async throws -> Int) async {
      do {
        checksPassed += try await operation()
        casesPassed += 1
      } catch { failures.append("\(name):\(error)") }
    }

    await run("ordinary-command-idempotency-and-immutable-history") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let v1 = try request(fixtureURL: fixtureURL, goalId: "goal-history", version: 1, expected: 0)
      let first = try await repository.save(v1)
      let before = try counts(container)
      let read = ModelContext(container)
      read.autosaveEnabled = false
      let originalVersionPayload = try read.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())[0].payload
      let originalEventPayload = try read.fetch(FetchDescriptor<PlanningEventRecord>())
        .first(where: { !PlanningSwiftDataCodec.isCheckpoint($0) })!.payload

      let repeated = try await repository.save(v1)
      let afterRepeat = try counts(container)
      try require(repeated.commitHash == first.commitHash, "repeat returns persisted fingerprint")
      try require(repeated.storedVersion == 1 && repeated.committedAt == v1.savedAt, "repeat receipt")
      try require(afterRepeat == before, "repeat appends no rows")

      let mismatch = try request(
        fixtureURL: fixtureURL, goalId: "goal-history", version: 1, expected: 0,
        marker: "same-command-different-content")
      try await expectPersistenceError(.integrityMismatch) { try await repository.save(mismatch) }

      let v2 = try request(fixtureURL: fixtureURL, goalId: "goal-history", version: 2, expected: 1)
      _ = try await repository.save(v2)
      let finalRead = ModelContext(container)
      finalRead.autosaveEnabled = false
      let versions = try finalRead.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())
      let events = try finalRead.fetch(FetchDescriptor<PlanningEventRecord>())
      try require(versions.count == 1 && versions[0].payload == originalVersionPayload, "same immutable version retained")
      try require(events.filter { !PlanningSwiftDataCodec.isCheckpoint($0) }.count == 2, "new event appended")
      try require(events.first(where: { $0.id == "event-goal-history-1" })?.payload == originalEventPayload, "old event unchanged")
      let beforeDelayedReplay = try counts(container)
      let delayed = try await repository.save(v1)
      let afterDelayedReplay = try counts(container)
      try require(delayed == first, "delayed v1 replay returns original receipt")
      try require(afterDelayedReplay == beforeDelayedReplay, "delayed replay writes nothing")
      return 9
    }

    await run("recover-latest-valid-checkpoint") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let v1 = try request(fixtureURL: fixtureURL, goalId: "goal-recover", version: 1, expected: 0)
      let v2 = try request(fixtureURL: fixtureURL, goalId: "goal-recover", version: 2, expected: 1)
      _ = try await repository.save(v1)
      _ = try await repository.save(v2)
      let before = try counts(container)
      try corruptCurrentRows(container)
      let receipt = try await repository.recover(goalId: "goal-recover")
      let loaded = try await repository.load(goalId: "goal-recover")
      let after = try counts(container)
      try require(receipt.goalId == "goal-recover" && receipt.restoredVersion == 2, "latest recovery receipt")
      try require(receipt.quarantinedArtifactIds.isEmpty && !receipt.indexRebuilt, "no file artifacts")
      try require(receipt.warnings.map(\.code) == [.recoveredFromHistoricalCommit], "recovery warning")
      try require(loaded.aggregate == v2.aggregate, "latest checkpoint restores current rows")
      try require(after == before, "recovery preserves immutable history")
      return 5
    }

    await run("recover-falls-back-to-older-checkpoint") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let v1 = try request(fixtureURL: fixtureURL, goalId: "goal-older", version: 1, expected: 0)
      _ = try await repository.save(v1)
      let rawV2 = try request(
        fixtureURL: fixtureURL, goalId: "goal-older", version: 2, expected: 1)
      let v2 = try replacingAggregate(
        rawV2, with: addingActiveRoadmapVersion(rawV2.aggregate))
      _ = try await repository.save(v2)
      let before = try counts(container)
      try require(before.versions == 2, "v2 physically appends RoadmapVersion")
      try corruptCurrentRows(container)
      try corruptCheckpoints(container) { $0.aggregateVersion == 2 }
      let receipt = try await repository.recover(goalId: "goal-older")
      let loaded = try await repository.load(goalId: "goal-older")
      let after = try counts(container)
      try require(receipt.restoredVersion == 1, "falls back to version one")
      try require(loaded.aggregate == v1.aggregate, "older checkpoint rebuilds current rows")
      try require(after == before, "future immutable rows retained")
      try require(receipt.warnings.map(\.code) == [.recoveredFromHistoricalCommit], "older warning")
      return 5
    }

    await run("recover-without-valid-checkpoint-is-read-only") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      _ = try await repository.save(
        request(fixtureURL: fixtureURL, goalId: "goal-broken", version: 1, expected: 0))
      try corruptCurrentRows(container)
      try corruptCheckpoints(container) { _ in true }
      let before = try counts(container)
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.recover(goalId: "goal-broken")
      }
      let after = try counts(container)
      try require(after == before, "failed recovery writes nothing")
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.load(goalId: "goal-broken")
      }
      return 3
    }

    await run("recover-recreates-missing-current-root") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let v1 = try request(fixtureURL: fixtureURL, goalId: "goal-missing-root", version: 1, expected: 0)
      _ = try await repository.save(v1)
      let before = try counts(container)
      let context = ModelContext(container)
      context.autosaveEnabled = false
      for goal in try context.fetch(FetchDescriptor<PlanningGoalRecord>()) { context.delete(goal) }
      try context.save()
      let recovered = try await repository.recover(goalId: "goal-missing-root")
      let loaded = try await repository.load(goalId: "goal-missing-root")
      let after = try counts(container)
      try require(recovered.restoredVersion == 1, "missing root recovered")
      try require(loaded.aggregate == v1.aggregate, "checkpoint recreates root and graph")
      try require(after == before, "missing-root recovery preserves immutable history")
      let read = ModelContext(container)
      let rootCount = try read.fetchCount(FetchDescriptor<PlanningGoalRecord>())
      try require(rootCount == 1, "one root recreated")
      return 4
    }

    await run("replay-validates-physical-historical-rows") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let v1 = try request(fixtureURL: fixtureURL, goalId: "goal-replay-history", version: 1, expected: 0)
      _ = try await repository.save(v1)
      let rawV2 = try request(
        fixtureURL: fixtureURL, goalId: "goal-replay-history", version: 2, expected: 1)
      let v2 = try replacingAggregate(
        rawV2, with: addingActiveRoadmapVersion(rawV2.aggregate))
      _ = try await repository.save(v2)

      let corrupt = ModelContext(container)
      corrupt.autosaveEnabled = false
      let checkpointV2 = try corrupt.fetch(FetchDescriptor<PlanningEventRecord>()).first {
        PlanningSwiftDataCodec.isCheckpointRecord($0) && $0.aggregateVersion == 2
      }!
      let checkpointPayload = checkpointV2.payload
      checkpointV2.payload = Data("{}".utf8)
      try corrupt.save()
      try corruptCurrentRows(container)
      _ = try await repository.recover(goalId: "goal-replay-history")

      let damageHistory = ModelContext(container)
      damageHistory.autosaveEnabled = false
      let restoredCheckpoint = try damageHistory.fetch(FetchDescriptor<PlanningEventRecord>()).first {
        PlanningSwiftDataCodec.isCheckpointRecord($0) && $0.aggregateVersion == 2
      }!
      restoredCheckpoint.payload = checkpointPayload
      for version in try damageHistory.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())
      where version.id.hasSuffix("roadmap-version-2") { damageHistory.delete(version) }
      try damageHistory.save()
      let before = try counts(container)
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.save(v2)
      }
      let after = try counts(container)
      try require(after == before, "damaged replay writes nothing")
      return 2
    }

    await run("prepared-high-version-import-verify-complete") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-import", version: 3)
      let migration = try importRequest(aggregate: imported, migrationId: "migration-high")
      let prepared = try await repository.importValidatedAggregate(migration)
      try require(prepared.kind == "prepared", "prepared receipt kind")
      try require(prepared.destinationFingerprint == migration.expectedDestinationFingerprint, "prepared fingerprint")
      try require(!(prepared.ownedRecordIds ?? []).isEmpty, "prepared owns rows")
      let preparedCounts = try migrationCounts(container)
      try require(preparedCounts == (1, 4, 1), "high version and full event history inserted")
      let fresh = try await repository.verifyPreparedImport(migrationId: migration.migrationId)
      try require(fresh.kind == "verified" && fresh.verificationContext == "fresh_context", "fresh verification")
      try require(fresh.verifiedFingerprint == migration.expectedDestinationFingerprint, "fresh fingerprint equality")
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.save(
          request(fixtureURL: fixtureURL, goalId: "goal-import", version: 4, expected: 3))
      }
      let immutableBefore = try counts(container)
      let completed: PlanningSwiftDataImportReceipt
      do {
        completed = try await repository.completePreparedImport(migrationId: migration.migrationId)
      } catch { throw TestFailure(description: "complete failed: \(error)") }
      try require(completed.kind == "completed", "completed receipt kind")
      try require(completed.verifiedFingerprint == completed.completedFingerprint, "completed fingerprint equality")
      let immutableAfter = try counts(container)
      try require(immutableAfter == immutableBefore, "transaction B changes no history rows")
      let v4: PlanningSaveRequest
      v4 = try request(fixtureURL: fixtureURL, goalId: "goal-import", version: 4, expected: 3)
      let v4Receipt: PlanningCommitReceipt
      do {
        v4Receipt = try await repository.save(
          v4)
      } catch { throw TestFailure(description: "post-complete save failed: \(error)") }
      let beforeImmediate = try counts(container)
      let immediateV4 = try await repository.save(v4)
      let afterImmediate = try counts(container)
      try require(immediateV4 == v4Receipt && afterImmediate == beforeImmediate, "v4 exact repeat")
      _ = try await repository.save(
        request(fixtureURL: fixtureURL, goalId: "goal-import", version: 5, expected: 4))
      let beforeDelayed = try counts(container)
      let delayedV4 = try await repository.save(v4)
      let afterDelayed = try counts(container)
      try require(delayedV4 == v4Receipt && afterDelayed == beforeDelayed, "delayed v4 repeat")
      let loaded = try await repository.load(goalId: "goal-import")
      try require(loaded.aggregate.aggregateVersion == 5, "completed migration allows ordinary saves")
      try require(loaded.aggregate.events.count == 5, "ordinary event continuity preserved")
      return 14
    }

    await run("discard-retry-and-import-rollback") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(fixtureURL: fixtureURL, goalId: "goal-discard", version: 2)
      let migration = try importRequest(aggregate: imported, migrationId: "migration-discard")
      let prepared = try await repository.importValidatedAggregate(migration)
      let discarded = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      try require(discarded.kind == "discarded" && discarded.retryAllowed == true, "discard receipt")
      try require(
        Set(discarded.discardedOwnedRecordIds ?? []) == Set(prepared.ownedRecordIds ?? []),
        "cleanup deletes exactly the 12 aggregate-owned record kinds")
      let afterDiscard = try migrationCounts(container)
      try require(afterDiscard == (0, 0, 1), "discard retains durable started marker")
      let rebuilt = PlanningSwiftDataRepository(modelContainer: container)
      let durable = try await rebuilt.currentMigrationLedger()
      try require(durable?.status == .started, "rebuilt repository observes started cleanup marker")
      let repeated = try await rebuilt.discardPreparedImport(migrationId: migration.migrationId)
      try require(repeated.discardedOwnedRecordIds == [], "discard retry is idempotent")
      let afterRepeated = try migrationCounts(container)
      try require(afterRepeated == (0, 0, 1), "idempotent discard retains the same marker")
      let failed = try await rebuilt.recordFailedImport(failedImportRequest(migration))
      try require(failed.status == .failed, "cleanup marker transitions to failed")
      _ = try await rebuilt.discardPreparedImport(migrationId: migration.migrationId)
      let afterFailedDiscard = try await rebuilt.currentMigrationLedger()
      try require(afterFailedDiscard == nil, "failed discard enables explicit retry")

      await rebuilt.setSaveFailureHook { throw TestFailure(description: "injected import failure") }
      try await expectPersistenceError(.ioOperationFailed) {
        try await rebuilt.importValidatedAggregate(migration)
      }
      let afterFailure = try migrationCounts(container)
      try require(afterFailure == (0, 0, 0), "failed import rolls back")
      await rebuilt.setSaveFailureHook {}
      let retried = try await rebuilt.importValidatedAggregate(migration)
      try require(retried.kind == "prepared", "retry prepares")
      let afterRetry = try migrationCounts(container)
      try require(afterRetry == (1, 3, 1), "retry inserts exactly once")
      return 11
    }

    await run("started-discard-save-failure-rolls-back-and-retries-on-same-actor") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-started-discard-rollback", version: 2)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-started-discard-rollback")
      _ = try await repository.importValidatedAggregate(migration)
      let beforeLedger = try await repository.currentMigrationLedger()
      let beforeCounts = try migrationCounts(container)
      await repository.setSaveFailureHook {
        throw TestFailure(description: "started discard save failure")
      }
      try await expectPersistenceError(.ioOperationFailed) {
        try await repository.discardPreparedImport(migrationId: migration.migrationId)
      }
      let afterLedger = try await repository.currentMigrationLedger()
      let afterCounts = try migrationCounts(container)
      try require(afterLedger == beforeLedger, "same actor refetches the started ledger after rollback")
      try require(afterCounts == beforeCounts, "started discard rollback restores every owned row")
      await repository.setSaveFailureHook {}
      let retried = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      try require(
        Set(retried.discardedOwnedRecordIds ?? []) == Set(beforeLedger?.ownedRecordIds ?? []),
        "same actor retry deletes the original owned rows")
      let finalCounts = try migrationCounts(container)
      try require(finalCounts == (0, 0, 1), "started marker remains after retry")
      return 4
    }

    await run("failed-ledger-requires-cleanup-and-is-idempotent") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-ledger", version: 2)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-failed-ledger")
      let failure = failedImportRequest(migration)
      _ = try await repository.importValidatedAggregate(migration)
      let beforeRejected = try migrationCounts(container)
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.recordFailedImport(failure)
      }
      let afterRejected = try migrationCounts(container)
      try require(afterRejected == beforeRejected, "started rows remain untouched")
      _ = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      let afterCleanup = try migrationCounts(container)
      try require(afterCleanup == (0, 0, 1), "cleanup transaction retains started marker")
      let mismatchedBindings = [
        failedImportRequest(migration, sourceFingerprint: String(repeating: "1", count: 64)),
        failedImportRequest(migration, destinationFingerprint: String(repeating: "2", count: 64)),
        failedImportRequest(migration, selectedGoalId: "another-goal"),
        failedImportRequest(migration, candidateSetFingerprint: String(repeating: "3", count: 64)),
        failedImportRequest(migration, preparedAt: "2026-07-22T23:00:00.000Z"),
      ]
      for mismatched in mismatchedBindings {
        try await expectPersistenceError(.integrityMismatch) {
          try await repository.recordFailedImport(mismatched)
        }
      }
      let afterMismatches = try await repository.currentMigrationLedger()
      try require(afterMismatches?.status == .started, "binding mismatch cannot replace marker")
      let recorded = try await repository.recordFailedImport(failure)
      try require(recorded.status == .failed && recorded.ownedRecordIds.isEmpty, "failed ledger recorded")
      let persisted = try failedLedger(container, migrationId: migration.migrationId)
      try require(persisted == recorded && persisted.failure == failure.failure, "failed ledger contract persists")
      let repeated = try await repository.recordFailedImport(failure)
      try require(repeated == recorded, "identical failed request is idempotent")
      let residueContext = ModelContext(container)
      residueContext.autosaveEnabled = false
      let residue = try PlanningSwiftDataCodec.encode(
        imported, migrationId: migration.migrationId).events[0]
      residueContext.insert(residue)
      try residueContext.save()
      let beforeResidueReplay = try migrationCounts(container)
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.recordFailedImport(failure)
      }
      let afterResidueReplay = try migrationCounts(container)
      try require(afterResidueReplay == beforeResidueReplay, "residual owned row remains untouched")
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.recordFailedImport(failedImportRequest(migration, code: "OTHER"))
      }
      let afterCollision = try failedLedger(container, migrationId: migration.migrationId)
      try require(afterCollision == recorded,
                  "different failed request cannot overwrite")
      return 16
    }

    await run("cleanup-to-failed-ledger-resumes-after-crash") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-resume", version: 1)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-failed-resume")
      let failure = failedImportRequest(migration)
      _ = try await repository.importValidatedAggregate(migration)
      _ = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      let crashWindow = try migrationCounts(container)
      try require(crashWindow == (0, 0, 1), "crash window retains durable cleanup marker")
      let rebuilt = PlanningSwiftDataRepository(modelContainer: container)
      let marker = try await rebuilt.currentMigrationLedger()
      try require(marker?.status == .started, "rebuild recovers cleanup marker")
      let resumed = try await rebuilt.recordFailedImport(failure)
      try require(resumed.status == .failed, "retry records failure after crash window")
      let afterResume = try migrationCounts(container)
      try require(afterResume == (0, 0, 1), "only failed ledger remains")
      let current = try await rebuilt.currentMigrationLedger()
      try require(current == resumed, "current ledger returns validated failed state")
      return 5
    }

    await run("failed-ledger-save-rollback-is-retryable") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-rollback", version: 1)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-failed-rollback")
      let failure = failedImportRequest(migration)
      _ = try await repository.importValidatedAggregate(migration)
      _ = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      await repository.setSaveFailureHook { throw TestFailure(description: "failed-ledger save") }
      try await expectPersistenceError(.ioOperationFailed) {
        try await repository.recordFailedImport(failure)
      }
      let afterRollback = try migrationCounts(container)
      try require(afterRollback == (0, 0, 1), "failed-ledger save retains started marker")
      let rebuilt = PlanningSwiftDataRepository(modelContainer: container)
      let marker = try await rebuilt.currentMigrationLedger()
      try require(marker?.status == .started, "rollback marker survives repository rebuild")
      await rebuilt.setSaveFailureHook {}
      let retry = try await rebuilt.recordFailedImport(failure)
      try require(retry.status == .failed, "failed-ledger retry succeeds")
      return 4
    }

    await run("failed-ledger-discard-removes-marker-for-explicit-retry") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-discard", version: 1)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-failed-discard")
      _ = try await repository.importValidatedAggregate(migration)
      _ = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      _ = try await repository.recordFailedImport(failedImportRequest(migration))
      let discarded = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      try require(discarded.discardedOwnedRecordIds == [], "failed discard removes no aggregate rows")
      let current = try await repository.currentMigrationLedger()
      try require(current == nil, "failed discard removes ledger")
      let retried = try await repository.importValidatedAggregate(migration)
      try require(retried.kind == "prepared", "explicit retry can prepare again")
      return 3
    }

    await run("failed-with-owned-discard-cleans-and-rewrites-empty-ledger-atomically") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-owned", version: 2)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-failed-owned")
      _ = try await repository.importValidatedAggregate(migration)
      let failedBefore = try markStartedLedgerFailed(
        container, migrationId: migration.migrationId)
      try require(!failedBefore.ownedRecordIds.isEmpty, "failed crash marker retains owned IDs")

      let receipt = try await repository.discardPreparedImport(
        migrationId: migration.migrationId)
      let failedAfter = try await repository.currentMigrationLedger()
      try require(
        Set(receipt.discardedOwnedRecordIds ?? []) == Set(failedBefore.ownedRecordIds),
        "receipt reports exactly the deleted aggregate IDs")
      try require(
        failedAfter?.status == .failed && failedAfter?.ownedRecordIds == [],
        "same transaction rewrites failed ledger to empty ownership")
      try require(
        failedAfter?.schemaVersion == failedBefore.schemaVersion
          && failedAfter?.migrationId == failedBefore.migrationId
          && failedAfter?.sourceFingerprint == failedBefore.sourceFingerprint
          && failedAfter?.destinationFingerprint == failedBefore.destinationFingerprint
          && failedAfter?.selectedGoalId == failedBefore.selectedGoalId
          && failedAfter?.candidateSetFingerprint == failedBefore.candidateSetFingerprint
          && failedAfter?.preparedAt == failedBefore.preparedAt
          && failedAfter?.failure == failedBefore.failure,
        "cleanup preserves every failed-ledger binding and failure field")
      let afterCleanupCounts = try migrationCounts(container)
      try require(afterCleanupCounts == (0, 0, 1), "only empty failed marker remains")

      _ = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      let removedMarker = try await repository.currentMigrationLedger()
      try require(removedMarker == nil, "next retry removes empty marker")
      return 5
    }

    await run("failed-with-owned-discard-rejects-absent-or-mismatched-owned-rows") {
      let absentContainer = try PlanningSwiftDataContainerFactory.makeInMemory()
      let absentRepository = PlanningSwiftDataRepository(modelContainer: absentContainer)
      let absentAggregate = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-owned-absent", version: 1)
      let absentMigration = try importRequest(
        aggregate: absentAggregate, migrationId: "migration-failed-owned-absent")
      _ = try await absentRepository.importValidatedAggregate(absentMigration)
      let started = try await absentRepository.currentMigrationLedger()!
      _ = try await absentRepository.discardPreparedImport(migrationId: absentMigration.migrationId)
      let absentFailed = try markStartedLedgerFailed(
        absentContainer, migrationId: absentMigration.migrationId,
        ownedRecordIds: started.ownedRecordIds)
      let absentCounts = try migrationCounts(absentContainer)
      try await expectIntegrityFailure {
        try await absentRepository.discardPreparedImport(migrationId: absentMigration.migrationId)
      }
      let absentAfterLedger = try await absentRepository.currentMigrationLedger()
      let absentAfterCounts = try migrationCounts(absentContainer)
      try require(
        absentAfterLedger == absentFailed && absentAfterCounts == absentCounts,
        "missing owned rows are store corruption and cannot delete the marker")

      let mismatchContainer = try PlanningSwiftDataContainerFactory.makeInMemory()
      let mismatchRepository = PlanningSwiftDataRepository(modelContainer: mismatchContainer)
      let mismatchAggregate = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-owned-mismatch", version: 1)
      let mismatchMigration = try importRequest(
        aggregate: mismatchAggregate, migrationId: "migration-failed-owned-mismatch")
      _ = try await mismatchRepository.importValidatedAggregate(mismatchMigration)
      let mismatchStarted = try await mismatchRepository.currentMigrationLedger()!
      let mismatchedIDs = Array(mismatchStarted.ownedRecordIds.dropLast())
      let mismatchFailed = try markStartedLedgerFailed(
        mismatchContainer, migrationId: mismatchMigration.migrationId,
        ownedRecordIds: mismatchedIDs)
      let mismatchCounts = try migrationCounts(mismatchContainer)
      try await expectIntegrityFailure {
        try await mismatchRepository.discardPreparedImport(migrationId: mismatchMigration.migrationId)
      }
      let mismatchAfterLedger = try await mismatchRepository.currentMigrationLedger()
      let mismatchAfterCounts = try migrationCounts(mismatchContainer)
      try require(
        mismatchAfterLedger == mismatchFailed && mismatchAfterCounts == mismatchCounts,
        "owned-ID mismatch rejects without deleting rows or marker")

      let duplicateContainer = try PlanningSwiftDataContainerFactory.makeInMemory()
      let duplicateRepository = PlanningSwiftDataRepository(modelContainer: duplicateContainer)
      let duplicateAggregate = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-owned-duplicate", version: 1)
      let duplicateMigration = try importRequest(
        aggregate: duplicateAggregate, migrationId: "migration-failed-owned-duplicate")
      _ = try await duplicateRepository.importValidatedAggregate(duplicateMigration)
      let duplicateFailed = try markStartedLedgerFailed(
        duplicateContainer, migrationId: duplicateMigration.migrationId)
      let duplicateContext = ModelContext(duplicateContainer)
      duplicateContext.autosaveEnabled = false
      let duplicateEvent = try PlanningSwiftDataCodec.encode(
        duplicateAggregate, migrationId: duplicateMigration.migrationId).events[0]
      duplicateContext.insert(duplicateEvent)
      try duplicateContext.save()
      let duplicateCounts = try migrationCounts(duplicateContainer)
      try await expectIntegrityFailure {
        try await duplicateRepository.discardPreparedImport(
          migrationId: duplicateMigration.migrationId)
      }
      let duplicateAfterLedger = try await duplicateRepository.currentMigrationLedger()
      let duplicateAfterCounts = try migrationCounts(duplicateContainer)
      try require(
        duplicateAfterLedger == duplicateFailed && duplicateAfterCounts == duplicateCounts,
        "duplicate actual row ID is a count mismatch and rolls back every pending deletion")
      return 6
    }

    await run("failed-with-owned-cleanup-save-failure-rolls-back-and-retries-on-same-actor") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-owned-rollback", version: 2)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-failed-owned-rollback")
      _ = try await repository.importValidatedAggregate(migration)
      let failed = try markStartedLedgerFailed(container, migrationId: migration.migrationId)
      let before = try migrationCounts(container)
      await repository.setSaveFailureHook {
        throw TestFailure(description: "failed-owned cleanup save failure")
      }
      try await expectPersistenceError(.ioOperationFailed) {
        try await repository.discardPreparedImport(migrationId: migration.migrationId)
      }
      let rollbackLedger = try await repository.currentMigrationLedger()
      let rollbackCounts = try migrationCounts(container)
      try require(
        rollbackLedger == failed && rollbackCounts == before,
        "rollback and refetch restore owned rows and failed marker on the same actor")
      await repository.setSaveFailureHook {}
      let retry = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      let after = try await repository.currentMigrationLedger()
      try require(
        Set(retry.discardedOwnedRecordIds ?? []) == Set(failed.ownedRecordIds)
          && after?.status == .failed && after?.ownedRecordIds == [],
        "same actor retry completes bounded cleanup and empty-ledger rewrite")
      return 3
    }

    await run("failed-discard-save-failure-rolls-back-and-retries-on-same-actor") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-failed-discard-rollback", version: 1)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-failed-discard-rollback")
      _ = try await repository.importValidatedAggregate(migration)
      _ = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      let failed = try await repository.recordFailedImport(failedImportRequest(migration))
      let beforeCounts = try migrationCounts(container)
      await repository.setSaveFailureHook {
        throw TestFailure(description: "failed discard save failure")
      }
      try await expectPersistenceError(.ioOperationFailed) {
        try await repository.discardPreparedImport(migrationId: migration.migrationId)
      }
      let afterLedger = try await repository.currentMigrationLedger()
      let afterCounts = try migrationCounts(container)
      try require(afterLedger == failed, "same actor refetches the failed ledger after rollback")
      try require(afterCounts == beforeCounts, "failed discard rollback retains its marker")
      await repository.setSaveFailureHook {}
      _ = try await repository.discardPreparedImport(migrationId: migration.migrationId)
      let finalLedger = try await repository.currentMigrationLedger()
      try require(finalLedger == nil, "same actor retry removes the failed marker")
      return 3
    }

    await run("completed-source-change-records-derived-conflict-idempotently") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-source-conflict", version: 2)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-source-conflict")
      _ = try await repository.importValidatedAggregate(migration)
      _ = try await repository.verifyPreparedImport(migrationId: migration.migrationId)
      _ = try await repository.completePreparedImport(migrationId: migration.migrationId)
      let completed = try migrationLedger(container, migrationId: migration.migrationId)
      let beforeAggregate = try await repository.load(goalId: imported.id)
      let beforeCounts = try migrationCounts(container)
      try require(completed.status == .completed, "precondition is completed")

      let request = completedSourceConflictRequest(migration)
      let conflict = try await repository.recordCompletedSourceConflict(request)
      try require(
        conflict.status == .conflict
          && conflict.conflict?.observedSourceFingerprint == request.observedSourceFingerprint,
        "completed becomes typed conflict")
      try require(
        conflict.conflict?.migrationId == completed.migrationId
          && conflict.conflict?.selectedGoalId == completed.selectedGoalId
          && conflict.conflict?.completedAt == completed.completedAt
          && conflict.conflict?.completedSourceFingerprint == completed.sourceFingerprint
          && conflict.conflict?.candidateSetFingerprint == completed.candidateSetFingerprint,
        "conflict fields derive only from completed ledger")
      try require(
        conflict.ownedRecordIds == completed.ownedRecordIds
          && conflict.verifiedAt == completed.verifiedAt
          && conflict.completedAt == completed.completedAt
          && conflict.destinationFingerprint == completed.destinationFingerprint,
        "authority evidence and ownership are preserved")
      let storedConflict = try migrationLedger(
        container, migrationId: migration.migrationId)
      try require(storedConflict == conflict, "conflict ledger persists")
      let afterAggregate = try await repository.load(goalId: imported.id)
      try require(afterAggregate == beforeAggregate, "owned aggregate rows are unchanged")
      let afterCounts = try migrationCounts(container)
      try require(afterCounts == beforeCounts, "row counts unchanged")
      let repeated = try await repository.recordCompletedSourceConflict(request)
      let repeatedCounts = try migrationCounts(container)
      try require(
        repeated == conflict && repeatedCounts == beforeCounts,
        "same request is idempotent")
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.recordCompletedSourceConflict(
          completedSourceConflictRequest(
            migration, observed: String(repeating: "8", count: 64)))
      }
      let afterCollision = try migrationLedger(
        container, migrationId: migration.migrationId)
      try require(afterCollision == conflict, "different observation cannot overwrite conflict")
      return 10
    }

    await run("completed-source-conflict-rejects-invalid-ledger-state-or-fingerprint") {
      let noLedgerContainer = try PlanningSwiftDataContainerFactory.makeInMemory()
      let noLedgerRepository = PlanningSwiftDataRepository(modelContainer: noLedgerContainer)
      let aggregateValue = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-conflict-state", version: 1)
      let migration = try importRequest(
        aggregate: aggregateValue, migrationId: "migration-conflict-state")
      let conflict = completedSourceConflictRequest(migration)
      try await expectPersistenceError(.goalNotFound) {
        try await noLedgerRepository.recordCompletedSourceConflict(conflict)
      }

      _ = try await noLedgerRepository.importValidatedAggregate(migration)
      try await expectPersistenceError(.integrityMismatch) {
        try await noLedgerRepository.recordCompletedSourceConflict(conflict)
      }
      _ = try await noLedgerRepository.discardPreparedImport(migrationId: migration.migrationId)
      _ = try await noLedgerRepository.recordFailedImport(failedImportRequest(migration))
      try await expectPersistenceError(.integrityMismatch) {
        try await noLedgerRepository.recordCompletedSourceConflict(conflict)
      }

      let completedContainer = try PlanningSwiftDataContainerFactory.makeInMemory()
      let completedRepository = PlanningSwiftDataRepository(modelContainer: completedContainer)
      _ = try await completedRepository.importValidatedAggregate(migration)
      _ = try await completedRepository.verifyPreparedImport(migrationId: migration.migrationId)
      _ = try await completedRepository.completePreparedImport(migrationId: migration.migrationId)
      try await expectPersistenceError(.aggregateInvalid) {
        try await completedRepository.recordCompletedSourceConflict(
          completedSourceConflictRequest(
            migration, observed: migration.source.sourceFingerprint))
      }
      try await expectPersistenceError(.aggregateInvalid) {
        try await completedRepository.recordCompletedSourceConflict(
          completedSourceConflictRequest(
            migration, observed: String(repeating: "A", count: 64)))
      }
      return 5
    }

    await run("completed-source-conflict-save-rollback-is-retryable") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-conflict-rollback", version: 1)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-conflict-rollback")
      _ = try await repository.importValidatedAggregate(migration)
      _ = try await repository.verifyPreparedImport(migrationId: migration.migrationId)
      _ = try await repository.completePreparedImport(migrationId: migration.migrationId)
      let before = try migrationLedger(container, migrationId: migration.migrationId)
      let beforeCounts = try migrationCounts(container)
      await repository.setSaveFailureHook { throw TestFailure(description: "conflict save") }
      try await expectPersistenceError(.ioOperationFailed) {
        try await repository.recordCompletedSourceConflict(
          completedSourceConflictRequest(migration))
      }
      let afterRollback = try migrationLedger(
        container, migrationId: migration.migrationId)
      try require(afterRollback == before, "save failure restores completed ledger")
      let afterRollbackCounts = try migrationCounts(container)
      try require(afterRollbackCounts == beforeCounts, "save failure changes no rows")
      await repository.setSaveFailureHook {}
      let retry = try await repository.recordCompletedSourceConflict(
        completedSourceConflictRequest(migration))
      try require(retry.status == .conflict, "retry records conflict")
      return 4
    }

    await run("completed-source-conflict-rejects-missing-extra-or-tampered-owned-data") {
      for damage in [CompletedImportDamage.missing, .extra, .tampered] {
        let container = try PlanningSwiftDataContainerFactory.makeInMemory()
        let repository = PlanningSwiftDataRepository(modelContainer: container)
        let imported = try aggregate(
          fixtureURL: fixtureURL,
          goalId: "goal-conflict-damage-\(damage.rawValue)",
          version: 1)
        let migration = try importRequest(
          aggregate: imported,
          migrationId: "migration-conflict-damage-\(damage.rawValue)")
        _ = try await repository.importValidatedAggregate(migration)
        _ = try await repository.verifyPreparedImport(migrationId: migration.migrationId)
        _ = try await repository.completePreparedImport(migrationId: migration.migrationId)
        let completed = try migrationLedger(container, migrationId: migration.migrationId)
        try damageCompletedImport(
          container, migrationId: migration.migrationId, damage: damage)
        let damagedCounts = try migrationCounts(container)
        try await expectIntegrityFailure {
          try await repository.recordCompletedSourceConflict(
            completedSourceConflictRequest(migration))
        }
        let after = try migrationLedger(container, migrationId: migration.migrationId)
        try require(after == completed, "\(damage.rawValue) leaves completed ledger unchanged")
        let afterCounts = try migrationCounts(container)
        try require(
          afterCounts == damagedCounts,
          "\(damage.rawValue) rejection writes nothing")
      }
      return 9
    }

    await run("conflict-idempotent-replay-revalidates-owned-data") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-conflict-replay-damage", version: 1)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-conflict-replay-damage")
      _ = try await repository.importValidatedAggregate(migration)
      _ = try await repository.verifyPreparedImport(migrationId: migration.migrationId)
      _ = try await repository.completePreparedImport(migrationId: migration.migrationId)
      let request = completedSourceConflictRequest(migration)
      let conflict = try await repository.recordCompletedSourceConflict(request)
      try damageCompletedImport(
        container, migrationId: migration.migrationId, damage: .tampered)
      let damagedCounts = try migrationCounts(container)
      try await expectIntegrityFailure {
        try await repository.recordCompletedSourceConflict(request)
      }
      let after = try migrationLedger(container, migrationId: migration.migrationId)
      try require(after == conflict, "damaged replay leaves conflict ledger unchanged")
      let afterCounts = try migrationCounts(container)
      try require(
        afterCounts == damagedCounts,
        "damaged replay writes nothing")
      return 3
    }

    await run("corrupt-completed-ledger-blocks-ordinary-save") {
      typealias Mutation = (inout [String: Any], PlanningMigrationRecord) -> Void
      let mutations: [(String, Mutation)] = [
        ("empty-owned", { payload, _ in payload["ownedRecordIds"] = [] }),
        ("duplicate-owned", { payload, _ in
          let first = (payload["ownedRecordIds"] as! [String])[0]
          payload["ownedRecordIds"] = [first, first]
        }),
        ("nil-verified", { payload, _ in payload["verifiedAt"] = NSNull() }),
        ("bad-verified", { payload, _ in payload["verifiedAt"] = "bad-time" }),
        ("out-of-order", { payload, _ in
          payload["verifiedAt"] = "2026-07-22T02:00:00.000Z"
          payload["completedAt"] = "2026-07-22T01:00:00.000Z"
        }),
        ("metadata-time", { _, record in
          record.createdAt = "2026-07-22T00:00:00.000Z"
        }),
        ("unknown-top-key", { payload, _ in payload["unexpected"] = "forbidden" }),
        ("reserved-contract-type", { payload, _ in
          payload["contractType"] = "migrationLedger"
        }),
      ]
      for (name, mutate) in mutations {
        let container = try PlanningSwiftDataContainerFactory.makeInMemory()
        let repository = PlanningSwiftDataRepository(modelContainer: container)
        let goalId = "goal-ledger-\(name)"
        let imported = try aggregate(fixtureURL: fixtureURL, goalId: goalId, version: 1)
        let migration = try importRequest(
          aggregate: imported, migrationId: "migration-ledger-\(name)")
        _ = try await repository.importValidatedAggregate(migration)
        _ = try await repository.verifyPreparedImport(migrationId: migration.migrationId)
        _ = try await repository.completePreparedImport(migrationId: migration.migrationId)
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let ledger = try context.fetch(FetchDescriptor<PlanningMigrationRecord>())[0]
        var payload = try JSONSerialization.jsonObject(with: ledger.payload) as! [String: Any]
        mutate(&payload, ledger)
        ledger.payload = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
        try context.save()
        let before = try counts(container)
        try await expectPersistenceError(.storeCorrupted) {
          try await repository.save(
            request(fixtureURL: fixtureURL, goalId: goalId, version: 2, expected: 1))
        }
        let after = try counts(container)
        try require(after == before, "\(name) corrupt ledger writes nothing")
      }
      return 16
    }

    await run("duplicate-ledger-current-read-and-discard-fail-before-deletion") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(fixtureURL: fixtureURL, goalId: "goal-duplicate-ledger", version: 1)
      let migration = try importRequest(aggregate: imported, migrationId: "migration-duplicate")
      _ = try await repository.importValidatedAggregate(migration)
      let context = ModelContext(container)
      context.autosaveEnabled = false
      let original = try context.fetch(FetchDescriptor<PlanningMigrationRecord>())[0]
      let duplicate = try PlanningMigrationRecord(
        id: original.id,
        metadata: PlanningSwiftDataRecordMetadataValues(
          schemaVersion: original.schemaVersion, entityVersion: original.entityVersion,
          createdAt: original.createdAt, updatedAt: original.updatedAt,
          migrationId: original.migrationId),
        selectedGoalId: original.selectedGoalId,
        status: PlanningSwiftDataMigrationStatus.completed.rawValue,
        sourceFingerprint: original.sourceFingerprint,
        destinationFingerprint: original.destinationFingerprint,
        candidateSetFingerprint: original.candidateSetFingerprint,
        payload: original.payload)
      context.insert(duplicate)
      try context.save()
      let before = try migrationCounts(container)
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.currentMigrationLedger()
      }
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.discardPreparedImport(migrationId: migration.migrationId)
      }
      let after = try migrationCounts(container)
      try require(after == before && after.migrations == 2, "duplicate ledgers remain untouched")
      return 3
    }

    await run("multiple-global-ledgers-block-ordinary-save") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let goalId = "goal-global-ledger-save"
      let imported = try aggregate(fixtureURL: fixtureURL, goalId: goalId, version: 1)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-global-ledger-save")
      _ = try await repository.importValidatedAggregate(migration)
      _ = try await repository.verifyPreparedImport(migrationId: migration.migrationId)
      _ = try await repository.completePreparedImport(migrationId: migration.migrationId)
      let context = ModelContext(container)
      context.autosaveEnabled = false
      let original = try context.fetch(FetchDescriptor<PlanningMigrationRecord>())[0]
      let duplicateId = "migration-global-ledger-save-duplicate"
      var payload = try JSONSerialization.jsonObject(with: original.payload) as! [String: Any]
      payload["migrationId"] = duplicateId
      let duplicate = try PlanningMigrationRecord(
        id: duplicateId,
        metadata: PlanningSwiftDataRecordMetadataValues(
          schemaVersion: original.schemaVersion,
          entityVersion: original.entityVersion,
          createdAt: original.createdAt,
          updatedAt: original.updatedAt,
          migrationId: duplicateId),
        selectedGoalId: original.selectedGoalId,
        status: original.status,
        sourceFingerprint: original.sourceFingerprint,
        destinationFingerprint: original.destinationFingerprint,
        candidateSetFingerprint: original.candidateSetFingerprint,
        payload: try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]))
      context.insert(duplicate)
      try context.save()
      let before = try counts(container)
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.save(
          request(fixtureURL: fixtureURL, goalId: goalId, version: 2, expected: 1))
      }
      let after = try counts(container)
      try require(after == before, "global ledger corruption blocks ordinary writes atomically")
      return 1
    }

    await run("current-ledger-rejects-corrupt-payload") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-current-corrupt", version: 1)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-current-corrupt")
      _ = try await repository.importValidatedAggregate(migration)
      let context = ModelContext(container)
      context.autosaveEnabled = false
      let record = try context.fetch(FetchDescriptor<PlanningMigrationRecord>())[0]
      var payload = try JSONSerialization.jsonObject(with: record.payload) as! [String: Any]
      payload["unexpected"] = true
      record.payload = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
      try context.save()
      let before = try migrationCounts(container)
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.currentMigrationLedger()
      }
      let after = try migrationCounts(container)
      try require(after == before, "corrupt current-ledger read is side-effect free")
      return 2
    }

    await run("completed-and-conflict-ledgers-refuse-discard") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(
        fixtureURL: fixtureURL, goalId: "goal-terminal-discard", version: 1)
      let migration = try importRequest(
        aggregate: imported, migrationId: "migration-terminal-discard")
      _ = try await repository.importValidatedAggregate(migration)
      _ = try await repository.verifyPreparedImport(migrationId: migration.migrationId)
      _ = try await repository.completePreparedImport(migrationId: migration.migrationId)
      let completedCounts = try migrationCounts(container)
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.discardPreparedImport(migrationId: migration.migrationId)
      }
      let afterCompletedDiscard = try migrationCounts(container)
      try require(afterCompletedDiscard == completedCounts, "completed discard writes nothing")
      _ = try await repository.recordCompletedSourceConflict(
        completedSourceConflictRequest(migration))
      let conflictCounts = try migrationCounts(container)
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.discardPreparedImport(migrationId: migration.migrationId)
      }
      let afterConflictDiscard = try migrationCounts(container)
      try require(afterConflictDiscard == conflictCounts, "conflict discard writes nothing")
      return 4
    }

    await run("concurrent-import-collision-is-atomic") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let imported = try aggregate(fixtureURL: fixtureURL, goalId: "goal-race", version: 2)
      let first = try importRequest(aggregate: imported, migrationId: "migration-race-a")
      let second = try importRequest(aggregate: imported, migrationId: "migration-race-b")
      async let a = importOutcome(repository, first)
      async let b = importOutcome(repository, second)
      let outcomes = await [a, b]
      try require(
        outcomes.filter { $0 == .success }.count == 1
          && outcomes.filter { $0 == .failure(.integrityMismatch) }.count == 1,
        "one import wins and one immutable collision fails: \(outcomes)")
      let after = try migrationCounts(container)
      try require(after == (1, 3, 1), "collision rollback leaves one preparation")
      return 2
    }

    await run("typed-import-validator-rejects-invalid-bindings") {
      let aggregate = try aggregate(fixtureURL: fixtureURL, goalId: "goal-typed", version: 1)
      let valid = try importRequest(aggregate: aggregate, migrationId: "migration-typed")
      let binding = PlanningSwiftDataMigrationContractValidator.validateImportRequest(
        invalidImportRequest(valid, goalId: "other-goal"))
      let fingerprint = PlanningSwiftDataMigrationContractValidator.validateImportRequest(
        invalidImportRequest(valid, goalFingerprint: "not-a-fingerprint"))
      let ownership = PlanningSwiftDataMigrationContractValidator.validateImportRequest(
        invalidImportRequest(valid, ownership: "owner"))
      let architecture = PlanningSwiftDataMigrationContractValidator.validateImportRequest(
        invalidImportRequest(valid, architectureIdentity: "drifted"))
      try require(binding.errors.contains("AGGREGATE_ID_MISMATCH"), "typed binding rejected")
      try require(fingerprint.errors.contains("INVALID_FINGERPRINT"), "typed fingerprint rejected")
      try require(ownership.errors.contains("MIGRATION_OWNERSHIP_REQUIRED"), "typed ownership rejected")
      try require(
        architecture.errors.contains("ARCHITECTURE_STAGE_IDENTITY_MISMATCH"),
        "typed architecture identity rejected")
      let hashA = String(repeating: "a", count: 64)
      let hashB = String(repeating: "b", count: 64)
      let hashC = String(repeating: "c", count: 64)
      let preparedAt = "2026-07-22T01:00:00.000Z"
      var failed: [String: Any] = [
        "contractType": "migrationLedger", "schemaVersion": "1.0.0",
        "migrationId": "migration-failed", "status": "failed",
        "sourceFingerprint": hashA, "destinationFingerprint": hashB,
        "selectedGoalId": "goal-failed", "candidateSetFingerprint": hashC,
        "ownedRecordIds": [], "preparedAt": preparedAt, "verifiedAt": NSNull(),
        "completedAt": NSNull(), "conflict": NSNull(),
        "failure": [
          "category": "migrationFailure", "code": "FAILED", "retryable": true,
          "messageKey": "migration.failed", "unexpected": true,
        ],
      ]
      let failedValidation = PlanningSwiftDataMigrationContractValidator.validatePayload(failed)
      try require(failedValidation.errors.contains("INVALID_FAILURE"), "nested failure extra key rejected")
      failed["migrationId"] = "migration-conflict"
      failed["status"] = "conflict"
      failed["ownedRecordIds"] = ["owned-1"]
      failed["verifiedAt"] = preparedAt
      failed["completedAt"] = preparedAt
      failed["failure"] = NSNull()
      failed["conflict"] = [
        "migrationId": "migration-conflict", "selectedGoalId": "goal-failed",
        "completedAt": preparedAt, "completedSourceFingerprint": hashA,
        "observedSourceFingerprint": hashB, "candidateSetFingerprint": hashC,
        "blocking": true, "readOnly": true, "overwriteAllowed": false,
        "unexpected": true,
      ]
      let conflictValidation = PlanningSwiftDataMigrationContractValidator.validatePayload(failed)
      try require(
        conflictValidation.errors.contains("INVALID_SOURCE_CONFLICT"),
        "nested conflict extra key rejected")
      return 6
    }

    await run("all-aggregate-kind-cross-goal-collisions-rollback") {
      let collections = [
        "goal", "roadmapVersions", "roadmaps", "stages", "quests", "milestones", "steps",
        "positioningSessions", "aiGenerations", "events", "userCorrections",
        "todayActionLinks",
      ]
      for collection in collections {
        let container = try PlanningSwiftDataContainerFactory.makeInMemory()
        let repository = PlanningSwiftDataRepository(modelContainer: container)
        let stored = try aggregate(
          fixtureURL: fixtureURL, goalId: "goal-stored-\(collection)", version: 1,
          completed: true)
        _ = try await repository.save(
          PlanningSaveRequest(
            aggregate: stored, expectedStoredVersion: 0,
            savedAt: "2026-07-22T01:30:00.000Z"))
        let incoming = try aggregate(
          fixtureURL: fixtureURL, goalId: "goal-incoming-\(collection)", version: 1)
        let collision = try aggregateWithCollision(
          incoming, stored: stored, collection: collection)
        let migration = try importRequest(
          aggregate: collision, migrationId: "migration-collision-\(collection)")
        let before = try migrationCounts(container)
        try await expectPersistenceError(.integrityMismatch) {
          try await repository.importValidatedAggregate(migration)
        }
        let after = try migrationCounts(container)
        try require(after == before, "\(collection) collision rollback")
      }
      return 12
    }

    let summary = HistorySummary(casesPassed: casesPassed, checksPassed: checksPassed, failures: failures.sorted())
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    print(String(decoding: try encoder.encode(summary), as: UTF8.self))
    if !failures.isEmpty { exit(1) }
  }
}
