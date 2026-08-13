import Foundation

private struct TestFailure: Error, CustomStringConvertible { let description: String }
private struct TestSummary: Codable {
  let casesPassed: Int
  let checksPassed: Int
  let failures: [String]
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
  guard condition() else { throw TestFailure(description: message) }
}

private actor RepositoryDouble: PlanningAggregateRepository {
  private var summaries: [PlanningStoredGoalSummary]
  private var aggregates: [String: PlanningContractAggregate]
  private var saveCalls = 0
  private var loadCalls = 0
  private var listCalls = 0
  private var recoverCalls = 0

  init(summaries: [PlanningStoredGoalSummary], aggregates: [String: PlanningContractAggregate]) {
    self.summaries = summaries
    self.aggregates = aggregates
  }

  func replace(summaries: [PlanningStoredGoalSummary], aggregates: [String: PlanningContractAggregate]) {
    self.summaries = summaries
    self.aggregates = aggregates
  }

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    _ = request
    saveCalls += 1
    throw TestFailure(description: "legacy file source called save")
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    loadCalls += 1
    guard let aggregate = aggregates[goalId] else {
      throw PlanningPersistenceError(
        code: .goalNotFound,
        context: PlanningPersistenceSafeContext(
          goalId: goalId, artifactId: nil, expectedVersion: nil,
          actualVersion: nil, recoveredFromVersion: nil))
    }
    return PlanningLoadResult(
      aggregate: aggregate, source: .primary, recoveredFromVersion: nil, warnings: [])
  }

  func list() async throws -> [PlanningStoredGoalSummary] {
    listCalls += 1
    return summaries
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    _ = goalId
    recoverCalls += 1
    throw TestFailure(description: "legacy file source called recover")
  }

  func counts() -> (save: Int, load: Int, list: Int, recover: Int) {
    (saveCalls, loadCalls, listCalls, recoverCalls)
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

private func event(goalId: String, version: Int) -> [String: Any] {
  let timestamp = String(format: "2026-07-22T%02d:00:00.000Z", version)
  return [
    "id": "event-\(goalId)-\(version)", "schemaVersion": "1.0.0", "entityVersion": 1,
    "createdAt": timestamp, "updatedAt": timestamp, "aggregateId": goalId,
    "aggregateVersion": version, "commandId": "command-\(goalId)-\(version)",
    "actor": "user", "eventType": "goal_updated", "entityType": "goal",
    "entityId": goalId, "fromStatus": NSNull(), "toStatus": "active",
    "payload": ["marker": "saved"], "occurredAt": timestamp,
  ]
}

private func aggregate(
  fixtureURL: URL,
  goalId: String,
  status: PlanningGoalStatus,
  version: Int = 1,
  normalizedText: String? = nil,
  stageMarker: String? = nil
) throws -> PlanningContractAggregate {
  let envelope = try JSONSerialization.jsonObject(with: Data(contentsOf: fixtureURL)) as! [String: Any]
  let fixture = envelope["value"] as! [String: Any]
  var mapping: [String: String] = [:]
  for id in entityIDs(fixture) { mapping[id] = id == "goal-1" ? goalId : "\(goalId)-\(id)" }
  var object = replacingIDs(fixture, mapping: mapping) as! [String: Any]
  object["aggregateVersion"] = version
  var goal = object["goal"] as! [String: Any]
  goal["entityVersion"] = version
  goal["normalizedText"] = normalizedText ?? "Goal \(goalId)"
  goal["status"] = status.rawValue
  goal["updatedAt"] = String(format: "2026-07-22T%02d:00:00.000Z", version)
  object["goal"] = goal
  if let stageMarker {
    var stages = object["stages"] as! [[String: Any]]
    stages[0]["title"] = stageMarker
    object["stages"] = stages
  }
  object["events"] = (1...version).map { event(goalId: goalId, version: $0) }
  object["processedCommandIds"] = (1...version).map { "command-\(goalId)-\($0)" }
  return try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
}

private func corrupt(_ aggregate: PlanningContractAggregate) throws -> PlanningContractAggregate {
  var object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate)) as! [String: Any]
  object["processedCommandIds"] = ["duplicate", "duplicate"]
  return try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
}

private func replacingEvents(
  _ aggregate: PlanningContractAggregate,
  versions: [Int]
) throws -> PlanningContractAggregate {
  var object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate)) as! [String: Any]
  object["events"] = versions.map { event(goalId: aggregate.id, version: $0) }
  return try JSONDecoder().decode(
    PlanningContractAggregate.self,
    from: JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
}

private func summary(_ aggregate: PlanningContractAggregate) -> PlanningStoredGoalSummary {
  PlanningStoredGoalSummary(
    goalId: aggregate.id, aggregateVersion: aggregate.aggregateVersion,
    normalizedText: aggregate.goal.normalizedText, goalStatus: aggregate.goal.status,
    updatedAt: aggregate.goal.updatedAt)
}

private func repository(_ aggregates: [PlanningContractAggregate]) -> RepositoryDouble {
  RepositoryDouble(
    summaries: aggregates.map(summary),
    aggregates: Dictionary(uniqueKeysWithValues: aggregates.map { ($0.id, $0) }))
}

private func selected(_ result: PlanningLegacyFileSelection) throws
  -> (PlanningSwiftDataSourceDescriptor, PlanningContractAggregate, [String])
{
  guard case let .selected(descriptor, aggregate, completedGoalIds) = result else {
    throw TestFailure(description: "expected selected, got \(result)")
  }
  return (descriptor, aggregate, completedGoalIds)
}

private func runCases(fixtureURL: URL) async -> TestSummary {
  var casesPassed = 0
  var checksPassed = 0
  var failures: [String] = []
  func run(_ name: String, _ body: () async throws -> Void) async {
    do {
      try await body()
      casesPassed += 1
    } catch {
      failures.append("\(name): \(error)")
    }
  }
  func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    try require(condition(), message)
    checksPassed += 1
  }

  await run("zero candidates") {
    let repo = repository([])
    let result = try await PlanningLegacyFileSource(repository: repo).scan()
    guard case let .noEligible(completedGoalIds) = result else {
      throw TestFailure(description: "expected noEligible")
    }
    try check(completedGoalIds.isEmpty, "zero retained ids")
    let calls = await repo.counts()
    try check(calls.list == 1 && calls.load == 0, "zero uses one list and no load")
    try check(calls.save == 0 && calls.recover == 0, "zero remains read only")
  }

  await run("active outranks draft") {
    let draft = try aggregate(fixtureURL: fixtureURL, goalId: "draft", status: .draft)
    let active = try aggregate(fixtureURL: fixtureURL, goalId: "active", status: .active)
    let repo = repository([draft, active])
    let value = try selected(try await PlanningLegacyFileSource(repository: repo).scan())
    try check(value.0.goalId == "active", "active selected")
    try check(value.0.sourceId == "file_repository:active", "stable source id")
    try check(value.0.validity == "valid", "descriptor validated")
    try check(value.1 == active, "selected aggregate retained")
  }

  await run("draft outranks paused") {
    let paused = try aggregate(fixtureURL: fixtureURL, goalId: "paused", status: .paused)
    let draft = try aggregate(fixtureURL: fixtureURL, goalId: "draft-2", status: .draft)
    let value = try selected(
      try await PlanningLegacyFileSource(repository: repository([paused, draft])).scan())
    try check(value.0.goalId == "draft-2", "draft selected over paused")
  }

  await run("completed retained while active selected") {
    let completed = try aggregate(fixtureURL: fixtureURL, goalId: "done", status: .completed)
    let active = try aggregate(fixtureURL: fixtureURL, goalId: "live", status: .active)
    let value = try selected(
      try await PlanningLegacyFileSource(repository: repository([completed, active])).scan())
    try check(value.0.goalId == "live", "completed not resumed")
    try check(value.2 == ["done"], "completed id retained")
  }

  await run("same-rank unique semantic match") {
    let alpha = try aggregate(
      fixtureURL: fixtureURL, goalId: "alpha", status: .active,
      normalizedText: "Shared Goal", stageMarker: "Matching stage")
    let beta = try aggregate(
      fixtureURL: fixtureURL, goalId: "beta", status: .active,
      normalizedText: "Shared Goal", stageMarker: "Different stage")
    let identity = try PlanningLegacyFileSource.semanticIdentity(for: alpha)
    let result = try await PlanningLegacyFileSource(repository: repository([beta, alpha])).scan(
      legacySemanticIdentity: identity)
    let value = try selected(result)
    try check(value.0.goalId == "alpha", "unique full semantic match selected")
  }

  await run("same-rank zero semantic match conflicts") {
    let alpha = try aggregate(fixtureURL: fixtureURL, goalId: "alpha-zero", status: .active)
    let beta = try aggregate(fixtureURL: fixtureURL, goalId: "beta-zero", status: .active)
    let other = try aggregate(fixtureURL: fixtureURL, goalId: "other", status: .active)
    let identity = try PlanningLegacyFileSource.semanticIdentity(for: other)
    let result = try await PlanningLegacyFileSource(repository: repository([beta, alpha])).scan(
      legacySemanticIdentity: identity)
    guard case let .selectionConflict(ids, fingerprint, _) = result else {
      throw TestFailure(description: "expected conflict")
    }
    try check(ids == ["file_repository:alpha-zero", "file_repository:beta-zero"], "conflict ids sorted")
    try check(fingerprint.count == 64, "conflict fingerprint present")
  }

  await run("same-rank multiple semantic matches conflict") {
    let alpha = try aggregate(
      fixtureURL: fixtureURL, goalId: "alpha-many", status: .active, normalizedText: "Same")
    let beta = try aggregate(
      fixtureURL: fixtureURL, goalId: "beta-many", status: .active, normalizedText: "Same")
    let identity = try PlanningLegacyFileSource.semanticIdentity(for: alpha)
    let result = try await PlanningLegacyFileSource(repository: repository([alpha, beta])).scan(
      legacySemanticIdentity: identity)
    guard case let .selectionConflict(ids, _, _) = result else {
      throw TestFailure(description: "expected multiple-match conflict")
    }
    try check(ids.count == 2, "multiple matches remain conflict")
  }

  await run("candidate-set drift blocks") {
    let alpha = try aggregate(fixtureURL: fixtureURL, goalId: "drift-alpha", status: .active)
    let repo = repository([alpha])
    let first = try selected(try await PlanningLegacyFileSource(repository: repo).scan())
    let beta = try aggregate(fixtureURL: fixtureURL, goalId: "drift-beta", status: .draft)
    await repo.replace(
      summaries: [summary(beta), summary(alpha)], aggregates: [alpha.id: alpha, beta.id: beta])
    let persisted = PlanningLegacyFilePersistedSelection(
      selectedGoalId: first.0.goalId, candidateSetFingerprint: first.0.candidateSetFingerprint)
    let result = try await PlanningLegacyFileSource(repository: repo).scan(
      persistedSelection: persisted)
    guard case let .candidateSetDrift(selectedGoalId, old, observed, ids) = result else {
      throw TestFailure(description: "expected drift")
    }
    try check(selectedGoalId == "drift-alpha", "drift binds persisted goal")
    try check(old == first.0.candidateSetFingerprint && old != observed, "drift fingerprints differ")
    try check(ids == ["file_repository:drift-alpha", "file_repository:drift-beta"], "drift ids sorted")
  }

  await run("corrupt goal fails") {
    let valid = try aggregate(fixtureURL: fixtureURL, goalId: "corrupt", status: .active)
    let invalid = try corrupt(valid)
    let repo = RepositoryDouble(summaries: [summary(valid)], aggregates: [valid.id: invalid])
    do {
      _ = try await PlanningLegacyFileSource(repository: repo).scan()
      throw TestFailure(description: "expected corrupt failure")
    } catch let error as PlanningLegacyFileSourceError {
      try check(error == .corruptGoal(goalId: "corrupt"), "corrupt error explicit")
    }
    let calls = await repo.counts()
    try check(calls.save == 0 && calls.recover == 0, "corrupt path read only")
  }

  await run("load list mismatch fails") {
    let active = try aggregate(fixtureURL: fixtureURL, goalId: "mismatch", status: .active)
    let wrong = PlanningStoredGoalSummary(
      goalId: active.id, aggregateVersion: active.aggregateVersion + 1,
      normalizedText: active.goal.normalizedText, goalStatus: active.goal.status,
      updatedAt: active.goal.updatedAt)
    let repo = RepositoryDouble(summaries: [wrong], aggregates: [active.id: active])
    do {
      _ = try await PlanningLegacyFileSource(repository: repo).scan()
      throw TestFailure(description: "expected mismatch failure")
    } catch let error as PlanningLegacyFileSourceError {
      try check(error == .loadListMismatch(goalId: "mismatch"), "mismatch explicit")
    }
  }

  await run("reversed event history is corrupt") {
    let valid = try aggregate(
      fixtureURL: fixtureURL, goalId: "reversed-events", status: .active, version: 2)
    let invalid = try replacingEvents(valid, versions: [2, 1])
    let repo = RepositoryDouble(summaries: [summary(valid)], aggregates: [valid.id: invalid])
    do {
      _ = try await PlanningLegacyFileSource(repository: repo).scan()
      throw TestFailure(description: "expected reversed history failure")
    } catch let error as PlanningLegacyFileSourceError {
      try check(error == .corruptGoal(goalId: "reversed-events"), "reversed history maps to corrupt goal")
    }
  }

  await run("gapped event history is corrupt") {
    let valid = try aggregate(
      fixtureURL: fixtureURL, goalId: "gapped-events", status: .active, version: 3)
    let invalid = try replacingEvents(valid, versions: [1, 3])
    let repo = RepositoryDouble(summaries: [summary(valid)], aggregates: [valid.id: invalid])
    do {
      _ = try await PlanningLegacyFileSource(repository: repo).scan()
      throw TestFailure(description: "expected gapped history failure")
    } catch let error as PlanningLegacyFileSourceError {
      try check(error == .corruptGoal(goalId: "gapped-events"), "gapped history maps to corrupt goal")
    }
  }

  await run("input order is irrelevant") {
    let first = try aggregate(fixtureURL: fixtureURL, goalId: "zeta", status: .draft)
    let second = try aggregate(fixtureURL: fixtureURL, goalId: "éclair", status: .active)
    let forward = try selected(
      try await PlanningLegacyFileSource(repository: repository([first, second])).scan())
    let reverse = try selected(
      try await PlanningLegacyFileSource(repository: repository([second, first])).scan())
    try check(forward.0 == reverse.0, "descriptor invariant to list order")
    try check(forward.1 == reverse.1, "aggregate invariant to list order")
  }

  await run("persisted selected-goal drift blocks") {
    let alpha = try aggregate(fixtureURL: fixtureURL, goalId: "persist-alpha", status: .active)
    let first = try selected(
      try await PlanningLegacyFileSource(repository: repository([alpha])).scan())
    let persisted = PlanningLegacyFilePersistedSelection(
      selectedGoalId: "different-goal",
      candidateSetFingerprint: first.0.candidateSetFingerprint)
    let result = try await PlanningLegacyFileSource(repository: repository([alpha])).scan(
      persistedSelection: persisted)
    guard case .candidateSetDrift = result else {
      throw TestFailure(description: "expected selected-goal drift")
    }
    checksPassed += 1
  }

  await run("persisted selection drifts when candidate disappears") {
    let alpha = try aggregate(fixtureURL: fixtureURL, goalId: "vanished", status: .active)
    let repo = repository([alpha])
    let first = try selected(try await PlanningLegacyFileSource(repository: repo).scan())
    let persisted = PlanningLegacyFilePersistedSelection(
      selectedGoalId: first.0.goalId,
      candidateSetFingerprint: first.0.candidateSetFingerprint)
    await repo.replace(summaries: [], aggregates: [:])
    let result = try await PlanningLegacyFileSource(repository: repo).scan(
      persistedSelection: persisted)
    guard case let .candidateSetDrift(selectedGoalId, old, observedValue, ids) = result else {
      throw TestFailure(description: "expected drift after candidate disappeared")
    }
    let observed: String? = observedValue
    try check(selectedGoalId == "vanished", "disappearance binds persisted goal")
    try check(old == first.0.candidateSetFingerprint && observed == nil, "empty set has nil fingerprint")
    try check(ids.isEmpty, "empty set has no candidate source ids")
  }

  return TestSummary(casesPassed: casesPassed, checksPassed: checksPassed, failures: failures)
}

@main
private enum PlanningLegacyFileSourceTests {
  static func main() async throws {
    guard CommandLine.arguments.count == 2 else { throw TestFailure(description: "fixture required") }
    let summary = await runCases(fixtureURL: URL(fileURLWithPath: CommandLine.arguments[1]))
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    print(String(data: try encoder.encode(summary), encoding: .utf8)!)
    if !summary.failures.isEmpty { throw TestFailure(description: summary.failures.joined(separator: "; ")) }
  }
}
