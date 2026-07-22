import Foundation
import SwiftData

private struct TestFailure: Error, CustomStringConvertible {
  let description: String
}

private struct InjectedSaveFailure: Error {}

private struct RepositorySummary: Codable {
  let checksPassed: Int
  let failures: [String]
  let casesPassed: Int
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

private func event(
  goalId: String,
  version: Int,
  marker: String,
  commandSuffix: String? = nil
) -> [String: Any] {
  let timestamp = String(format: "2026-07-22T%02d:00:00.000Z", version)
  return [
    "id": "event-\(goalId)-\(version)",
    "schemaVersion": "1.0.0",
    "entityVersion": 1,
    "createdAt": timestamp,
    "updatedAt": timestamp,
    "aggregateId": goalId,
    "aggregateVersion": version,
    "commandId": "command-\(goalId)-\(version)\(commandSuffix.map { "-\($0)" } ?? "")",
    "actor": "user",
    "eventType": "goal_updated",
    "entityType": "goal",
    "entityId": goalId,
    "fromStatus": NSNull(),
    "toStatus": "active",
    "payload": ["marker": marker],
    "occurredAt": timestamp,
  ]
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
  if let values = value as? [Any] {
    return values.map { replacingIDs($0, mapping: mapping) }
  }
  return value
}

private func aggregate(
  fixtureURL: URL,
  goalId: String,
  version: Int,
  marker: String = "saved",
  commandSuffix: String? = nil,
  completed: Bool = false,
  corruptRoadmapVersion: Bool = false,
  corruptOldEvent: Bool = false
) throws -> PlanningContractAggregate {
  let envelope =
    try JSONSerialization.jsonObject(with: Data(contentsOf: fixtureURL)) as! [String: Any]
  let fixture = envelope["value"] as! [String: Any]
  let ids = entityIDs(fixture)
  var mapping: [String: String] = [:]
  for id in ids { mapping[id] = id == "goal-1" ? goalId : "\(goalId)-\(id)" }
  var object = replacingIDs(fixture, mapping: mapping) as! [String: Any]
  object["aggregateVersion"] = version
  var goal = object["goal"] as! [String: Any]
  goal["entityVersion"] = version
  goal["normalizedText"] = "Goal \(goalId)"
  goal["updatedAt"] = String(format: "2026-07-22T%02d:00:00.000Z", version)
  if completed { goal["status"] = "completed" }
  object["goal"] = goal
  object["events"] = (1...version).map {
    event(
      goalId: goalId,
      version: $0,
      marker: corruptOldEvent && $0 == 1 ? "changed-history" : ($0 == version ? marker : "saved"),
      commandSuffix: $0 == version ? commandSuffix : nil
    )
  }
  object["processedCommandIds"] = (1...version).map {
    "command-\(goalId)-\($0)\($0 == version ? commandSuffix.map { "-\($0)" } ?? "" : "")"
  }
  if corruptRoadmapVersion {
    var versions = object["roadmapVersions"] as! [[String: Any]]
    versions[0]["changeReason"] = "changed-confirmed-history"
    object["roadmapVersions"] = versions
  }
  guard JSONSerialization.isValidJSONObject(object) else {
    throw TestFailure(description: "fixture mutation is not JSON compatible")
  }
  return try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
}

private func request(
  fixtureURL: URL,
  goalId: String,
  version: Int,
  expected: Int,
  marker: String = "saved",
  commandSuffix: String? = nil,
  completed: Bool = false,
  corruptRoadmapVersion: Bool = false,
  corruptOldEvent: Bool = false
) throws -> PlanningSaveRequest {
  PlanningSaveRequest(
    aggregate: try aggregate(
      fixtureURL: fixtureURL,
      goalId: goalId,
      version: version,
      marker: marker,
      commandSuffix: commandSuffix,
      completed: completed,
      corruptRoadmapVersion: corruptRoadmapVersion,
      corruptOldEvent: corruptOldEvent),
    expectedStoredVersion: expected,
    savedAt: String(format: "2026-07-22T%02d:30:00.000Z", version))
}

private func replacingAggregate(
  _ request: PlanningSaveRequest,
  with aggregate: PlanningContractAggregate
) -> PlanningSaveRequest {
  PlanningSaveRequest(
    aggregate: aggregate,
    expectedStoredVersion: request.expectedStoredVersion,
    savedAt: request.savedAt)
}

private func addingRoadmapVersion(_ request: PlanningSaveRequest) throws -> PlanningSaveRequest {
  var object =
    try JSONSerialization.jsonObject(
      with: JSONEncoder().encode(request.aggregate)) as! [String: Any]
  var versions = object["roadmapVersions"] as! [[String: Any]]
  var revision = versions[0]
  revision["id"] = "\(request.aggregate.id)-roadmap-version-revision"
  revision["parentVersionId"] = versions[0]["id"]
  revision["changeReason"] = "v2 revision"
  revision["isActive"] = false
  versions.append(revision)
  object["roadmapVersions"] = versions
  let aggregate = try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
  return replacingAggregate(request, with: aggregate)
}

private func replacingOldRoadmapVersion(_ request: PlanningSaveRequest) throws
  -> PlanningSaveRequest
{
  let appended = try addingRoadmapVersion(request)
  var object =
    try JSONSerialization.jsonObject(
      with: JSONEncoder().encode(appended.aggregate)) as! [String: Any]
  var versions = object["roadmapVersions"] as! [[String: Any]]
  let oldID = versions[0]["id"] as! String
  let newID = versions[1]["id"] as! String
  object = replacingIDs(object, mapping: [oldID: newID]) as! [String: Any]
  versions = object["roadmapVersions"] as! [[String: Any]]
  versions.removeFirst()
  versions[0]["parentVersionId"] = NSNull()
  versions[0]["isActive"] = true
  object["roadmapVersions"] = versions
  let aggregate = try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
  return replacingAggregate(request, with: aggregate)
}

private func expectedFingerprint(_ aggregate: PlanningContractAggregate) throws -> String {
  try PlanningSwiftDataCodec.fingerprint(
    PlanningSwiftDataCodec.encode(aggregate, migrationId: nil))
}

private func removingLatestEvent(_ request: PlanningSaveRequest) throws -> PlanningSaveRequest {
  var object =
    try JSONSerialization.jsonObject(
      with: JSONEncoder().encode(request.aggregate)) as! [String: Any]
  var events = object["events"] as! [[String: Any]]
  events.removeLast()
  object["events"] = events
  let aggregate = try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
  return PlanningSaveRequest(
    aggregate: aggregate,
    expectedStoredVersion: request.expectedStoredVersion,
    savedAt: request.savedAt)
}

private func removingOldestEvent(_ request: PlanningSaveRequest) throws -> PlanningSaveRequest {
  var object =
    try JSONSerialization.jsonObject(
      with: JSONEncoder().encode(request.aggregate)) as! [String: Any]
  var events = object["events"] as! [[String: Any]]
  events.removeFirst()
  object["events"] = events
  let aggregate = try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
  return PlanningSaveRequest(
    aggregate: aggregate,
    expectedStoredVersion: request.expectedStoredVersion,
    savedAt: request.savedAt)
}

private func saveOutcome(
  _ repository: PlanningSwiftDataRepository,
  _ request: PlanningSaveRequest
) async -> PlanningPersistenceErrorCode? {
  do {
    _ = try await repository.save(request)
    return nil
  } catch let error as PlanningPersistenceError {
    return error.code
  } catch {
    return .ioOperationFailed
  }
}

private func counts(_ container: ModelContainer) throws -> (goals: Int, versions: Int, events: Int)
{
  let context = ModelContext(container)
  context.autosaveEnabled = false
  return (
    try context.fetchCount(FetchDescriptor<PlanningGoalRecord>()),
    try context.fetchCount(FetchDescriptor<PlanningRoadmapVersionRecord>()),
    try context.fetchCount(FetchDescriptor<PlanningEventRecord>())
  )
}

@main
@MainActor
private enum PlanningSwiftDataRepositoryTests {
  static func main() async throws {
    let fixtureURL = URL(fileURLWithPath: CommandLine.arguments[1])
    var checksPassed = 0
    var casesPassed = 0
    var failures: [String] = []

    func run(_ name: String, _ operation: () async throws -> Int) async {
      do {
        checksPassed += try await operation()
        casesPassed += 1
      } catch {
        failures.append("\(name):\(error)")
      }
    }

    await run("first-next-load-history") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let v1 = try request(fixtureURL: fixtureURL, goalId: "goal-a", version: 1, expected: 0)
      let first = try await repository.save(v1)
      let expectedV1Fingerprint = try expectedFingerprint(v1.aggregate)
      try require(first.commitHash == expectedV1Fingerprint, "v1 persisted fingerprint")
      try require(first.committedAt == v1.savedAt && first.warnings.isEmpty, "v1 receipt")
      let relaunched = PlanningSwiftDataRepository(modelContainer: container)
      let relaunchedLoad = try await relaunched.load(goalId: "goal-a")
      let relaunchedFingerprint = try expectedFingerprint(relaunchedLoad.aggregate)
      try require(
        relaunchedFingerprint == first.commitHash,
        "fresh actor recomputes v1 fingerprint")

      let v2 = try addingRoadmapVersion(
        request(
          fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1, marker: "v2"))
      let second = try await repository.save(v2)
      let loaded = try await repository.load(goalId: "goal-a")
      let storedCounts = try counts(container)
      let expectedV2Fingerprint = try expectedFingerprint(v2.aggregate)
      try require(second.commitHash == expectedV2Fingerprint, "v2 persisted fingerprint")
      try require(loaded.aggregate == v2.aggregate && loaded.source == .primary, "v2 primary load")
      try require(loaded.warnings.isEmpty && loaded.recoveredFromVersion == nil, "load is clean")
      try require(storedCounts.versions == 2, "old RoadmapVersion retained and revision appended")
      try require(storedCounts.events == 4, "two domain Events and two checkpoints retained")
      return 8
    }

    await run("stale-and-concurrent") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      _ = try await repository.save(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 1, expected: 0))
      try await expectPersistenceError(.versionConflict) {
        try await repository.save(
          request(fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 0))
      }
      let missingDelta = try removingLatestEvent(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1))
      try await expectPersistenceError(.eventSequenceInvalid) {
        try await repository.save(missingDelta)
      }
      let a = try request(
        fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1, marker: "writer-a")
      let b = try request(
        fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1, marker: "writer-b",
        commandSuffix: "writer-b")
      async let first = saveOutcome(repository, a)
      async let second = saveOutcome(repository, b)
      let outcomes = await [first, second]
      let loaded = try await repository.load(goalId: "goal-a")
      try require(outcomes.filter { $0 == nil }.count == 1, "one concurrent writer succeeds")
      try require(
        outcomes.compactMap { $0 } == [.versionConflict],
        "one writer is stale: \(outcomes)")
      try require(loaded.aggregate.aggregateVersion == 2, "winner persisted")
      return 5
    }

    await run("stable-list-and-graph-isolation") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      let b = try request(
        fixtureURL: fixtureURL, goalId: "goal-b", version: 1, expected: 0, completed: true)
      let a = try request(fixtureURL: fixtureURL, goalId: "goal-a", version: 1, expected: 0)
      _ = try await repository.save(b)
      _ = try await repository.save(a)
      let first = try await repository.list()
      let second = try await repository.list()
      let loadedA = try await repository.load(goalId: "goal-a")
      let loadedB = try await repository.load(goalId: "goal-b")
      try await expectPersistenceError(.aggregateInvalid) {
        try await repository.save(
          request(fixtureURL: fixtureURL, goalId: "goal-c", version: 1, expected: 0))
      }
      try require(first == second, "list is stable")
      try require(first.map(\.goalId) == ["goal-a", "goal-b"], "list uses codepoint order")
      try require(loadedA.aggregate == a.aggregate, "goal-a graph isolated")
      try require(loadedB.aggregate == b.aggregate, "goal-b graph isolated")
      return 5
    }

    await run("rollback-fresh-refetch-retry") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      _ = try await repository.save(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 1, expected: 0))
      await repository.setSaveFailureHook { throw InjectedSaveFailure() }
      try await expectPersistenceError(.ioOperationFailed) {
        try await repository.save(
          request(fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1))
      }
      let fresh = ModelContext(container)
      fresh.autosaveEnabled = false
      let goals = try fresh.fetch(FetchDescriptor<PlanningGoalRecord>())
      try require(
        goals.count == 1 && goals[0].aggregateVersion == 1, "fresh context sees rolled-back v1")
      let afterRollback = try await repository.load(goalId: "goal-a")
      try require(afterRollback.aggregate.aggregateVersion == 1, "actor remains at v1")
      await repository.setSaveFailureHook {}
      _ = try await repository.save(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1))
      let afterRetry = try await repository.load(goalId: "goal-a")
      try require(afterRetry.aggregate.aggregateVersion == 2, "retry succeeds")
      return 4
    }

    await run("immutable-collisions") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      _ = try await repository.save(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 1, expected: 0))
      let missingHistory = try removingOldestEvent(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1))
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.save(missingHistory)
      }
      let missingRoadmapVersion = try replacingOldRoadmapVersion(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1))
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.save(missingRoadmapVersion)
      }
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.save(
          request(
            fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1,
            corruptRoadmapVersion: true))
      }
      try await expectPersistenceError(.integrityMismatch) {
        try await repository.save(
          request(
            fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1,
            corruptOldEvent: true))
      }
      let storedCounts = try counts(container)
      let loaded = try await repository.load(goalId: "goal-a")
      try require(
        storedCounts.versions == 1 && storedCounts.events == 2, "failed collisions preserve history"
      )
      try require(loaded.aggregate.aggregateVersion == 1, "collision rollback")
      return 6
    }

    await run("stored-corruption-save-fails-closed") {
      let goalContainer = try PlanningSwiftDataContainerFactory.makeInMemory()
      let goalRepository = PlanningSwiftDataRepository(modelContainer: goalContainer)
      _ = try await goalRepository.save(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 1, expected: 0))
      let goalContext = ModelContext(goalContainer)
      goalContext.autosaveEnabled = false
      let goals = try goalContext.fetch(FetchDescriptor<PlanningGoalRecord>())
      goals[0].payload = Data("{}".utf8)
      try goalContext.save()
      try await expectPersistenceError(.storeCorrupted) {
        try await goalRepository.save(
          request(fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1))
      }

      let duplicateContainer = try PlanningSwiftDataContainerFactory.makeInMemory()
      let duplicateRepository = PlanningSwiftDataRepository(modelContainer: duplicateContainer)
      _ = try await duplicateRepository.save(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 1, expected: 0))
      let duplicateContext = ModelContext(duplicateContainer)
      duplicateContext.autosaveEnabled = false
      let events = try duplicateContext.fetch(FetchDescriptor<PlanningEventRecord>())
      let original = events[0]
      let duplicate = try PlanningEventRecord(
        id: original.id,
        metadata: PlanningSwiftDataRecordMetadataValues(
          schemaVersion: original.schemaVersion,
          entityVersion: original.entityVersion,
          createdAt: original.createdAt,
          updatedAt: original.updatedAt,
          migrationId: original.migrationId),
        aggregateId: original.aggregateId,
        aggregateVersion: original.aggregateVersion,
        commandId: original.commandId,
        entityId: original.entityId,
        payload: original.payload)
      duplicateContext.insert(duplicate)
      try duplicateContext.save()
      try await expectPersistenceError(.storeCorrupted) {
        try await duplicateRepository.save(
          request(fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1))
      }

      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      _ = try await repository.save(
        request(fixtureURL: fixtureURL, goalId: "goal-a", version: 1, expected: 0))
      let corruptingContext = ModelContext(container)
      corruptingContext.autosaveEnabled = false
      let stages = try corruptingContext.fetch(FetchDescriptor<PlanningStageRecord>())
      stages[0].payload = Data("{}".utf8)
      try corruptingContext.save()
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.save(
          request(fixtureURL: fixtureURL, goalId: "goal-a", version: 2, expected: 1))
      }
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.load(goalId: "goal-a")
      }
      return 4
    }

    await run("missing-and-recover-fail-closed") {
      let container = try PlanningSwiftDataContainerFactory.makeInMemory()
      let repository = PlanningSwiftDataRepository(modelContainer: container)
      try await expectPersistenceError(.goalNotFound) {
        try await repository.load(goalId: "missing")
      }
      try await expectPersistenceError(.storeCorrupted) {
        try await repository.recover(goalId: "missing")
      }
      let summaries = try await repository.list()
      try require(summaries.isEmpty, "empty list")
      return 3
    }

    let summary = RepositorySummary(
      checksPassed: checksPassed,
      failures: failures.sorted(),
      casesPassed: casesPassed)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    print(String(decoding: try encoder.encode(summary), as: UTF8.self))
    if !failures.isEmpty { exit(1) }
  }
}
