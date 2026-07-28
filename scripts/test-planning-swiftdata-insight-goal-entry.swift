import Foundation

enum TaskItemSource: String, Codable, CaseIterable {
  case expedition = "远征"
  case cognitionBreakdown = "认知拆解"
  case taskBreakdown = "任务拆解"
  case reframe = "转念"
}

struct ExpeditionGeneratedLevel: Equatable {
  let order: Int
  let title: String
  let detail: String
  let estimatedMinutes: Int
  let milestoneSteps: [String]?

  init(
    order: Int,
    title: String,
    detail: String,
    estimatedMinutes: Int,
    milestoneSteps: [String]? = nil
  ) {
    self.order = order
    self.title = title
    self.detail = detail
    self.estimatedMinutes = estimatedMinutes
    self.milestoneSteps = milestoneSteps
  }
}

@MainActor
final class ExpeditionBlueprintStore {
  static let shared = ExpeditionBlueprintStore()

  private(set) var calls: [String] = []
  private var names: [TaskItemSource: String] = [:]

  func reset(names: [TaskItemSource: String] = [:]) {
    calls = []
    self.names = names
  }

  func displayName(for source: TaskItemSource) -> String { names[source] ?? "" }
  func updateDisplayName(_ name: String, for source: TaskItemSource) {
    calls.append("updateDisplayName:\(source.rawValue)")
    names[source] = name
  }
  func updatePlan(ultimateGoal: String, pathMilestones: [String], for source: TaskItemSource) {
    calls.append("updatePlan:\(source.rawValue)")
  }
  func setGeneratedLevels(_ levels: [ExpeditionGeneratedLevel], for source: TaskItemSource) {
    calls.append("setGeneratedLevels:\(source.rawValue)")
  }
}

enum BlueprintStrategyAdvisor {
  static func createdSources(from raw: String) -> [TaskItemSource] {
    raw.split(separator: ",").compactMap { TaskItemSource(rawValue: String($0)) }
  }
}

private struct Failure: Error, CustomStringConvertible { let description: String }
private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
  guard condition() else { throw Failure(description: message) }
}

@main
struct InsightGoalEntryTests {
  @MainActor
  static func main() async throws {
    let defaults = UserDefaults.standard
    let createdKey = InsightGoalBlueprintBridge.createdSourcesStorageKey
    defer { defaults.removeObject(forKey: createdKey) }
    var cases = 0
    var checks = 0

    defaults.removeObject(forKey: createdKey)
    ExpeditionBlueprintStore.shared.reset()
    let expedition = InsightGoalBlueprintBridge.openDecision(
      for: .keyActions(order: 0), goalText: "Ship", expectedGoal: "Ship well")
    guard case .openCoordinator = expedition else {
      throw Failure(description: "first expedition slot did not route to Coordinator")
    }
    try require(ExpeditionBlueprintStore.shared.calls.isEmpty, "expedition reached Store mutation")
    try require(defaults.string(forKey: createdKey) == nil, "expedition changed legacy slot bookkeeping")
    cases += 1; checks += 3

    let legacySources: [TaskItemSource] = [.cognitionBreakdown, .taskBreakdown, .reframe]
    for source in legacySources {
      defaults.set(
        ([TaskItemSource.expedition] + Array(legacySources.prefix { $0 != source }))
          .map(\.rawValue).joined(separator: ","),
        forKey: createdKey)
      ExpeditionBlueprintStore.shared.reset()
      let decision = InsightGoalBlueprintBridge.openDecision(
        for: .levelDetail(order: 0), goalText: "A legacy goal", expectedGoal: "")
      guard case let .openLegacyBlueprint(payload) = decision else {
        throw Failure(description: "\(source.rawValue) did not retain legacy navigation")
      }
      try require(payload["sourceRaw"] as? String == source.rawValue, "wrong legacy source payload")
      try require(payload["levelOrder"] as? Int == 1, "legacy payload did not clamp level order")
      try require(payload["routeTab"] as? Int == 0, "legacy payload changed route tab")
      try require(
        ExpeditionBlueprintStore.shared.calls == [
          "updateDisplayName:\(source.rawValue)",
          "updatePlan:\(source.rawValue)",
          "setGeneratedLevels:\(source.rawValue)",
        ],
        "legacy Store behavior changed")
      cases += 1; checks += 4
    }

    defaults.set(TaskItemSource.expedition.rawValue, forKey: createdKey)
    ExpeditionBlueprintStore.shared.reset(names: [.cognitionBreakdown: "Same goal"])
    let existing = InsightGoalBlueprintBridge.openDecision(
      for: .fullMap, goalText: "Same goal", expectedGoal: "")
    guard case let .openLegacyBlueprint(payload) = existing else {
      throw Failure(description: "existing non-expedition slot did not retain navigation")
    }
    try require(payload["sourceRaw"] as? String == TaskItemSource.cognitionBreakdown.rawValue, "name match changed")
    try require(ExpeditionBlueprintStore.shared.calls.count == 3, "name-matched legacy slot did not update")
    cases += 1; checks += 2

    let requestState = InsightPlanningGoalEntryRequestState()
    let coordinatorA = NSObject()
    let coordinatorB = NSObject()
    let requestA = UUID()
    let requestB = UUID()
    requestState.open(requestID: requestA, coordinator: coordinatorA)
    let delayedA = Task { @MainActor in
      try await Task.sleep(nanoseconds: 50_000_000)
      return requestState.accepts(requestID: requestA, coordinator: coordinatorA)
    }
    requestState.clear()
    requestState.open(requestID: requestB, coordinator: coordinatorB)
    let delayedAAccepted = try await delayedA.value
    try require(!delayedAAccepted, "stale A result overwrote reopened B entry")
    try require(requestState.accepts(requestID: requestB, coordinator: coordinatorB),
      "current B result was rejected")
    requestState.clear()
    try require(!requestState.accepts(requestID: requestB, coordinator: coordinatorB),
      "result was accepted after returning from the entry")
    cases += 1; checks += 3

    print("\(cases) cases, \(checks) checks PASS")
  }
}
