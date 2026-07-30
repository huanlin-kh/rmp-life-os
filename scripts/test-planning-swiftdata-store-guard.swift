import Foundation

enum TaskItemSource: String, Codable, Equatable {
  case expedition = "远征"
  case taskBreakdown = "任务拆解"
  case reframe = "转念"
  case cognitionBreakdown = "认知拆解"
  case expeditionP2 = "远征-2"
  case taskBreakdownP2 = "任务拆解-2"
  case reframeP2 = "转念-2"
  case cognitionBreakdownP2 = "认知拆解-2"
}

struct TaskItem {
  let id: String
  let source: TaskItemSource
  let name: String
  let attachedCardSteps: [String]?
}

struct GoalCapabilityNode: Codable, Equatable {
  let id: String; let title: String; let description: String; let dependsOn: String?
}
struct GoalMilestone: Codable, Equatable {
  let id: String; let title: String; let completionCriteria: String; let evidence: [String]
}
struct GoalDecomposition: Codable, Equatable {
  let goalDomain: String; let goalType: String
  let capabilityTree: [GoalCapabilityNode]; let milestones: [GoalMilestone]
  let positionSeeds: [String]
}
struct GoalPathText: Codable, Equatable { let text: String }
struct GoalPathStage: Codable, Equatable {
  let id: String; let title: String; let summary: String
  let dependsOn: [String]; let completionEvidence: [GoalPathText]
}
struct GoalPathPositioningSeed: Codable, Equatable {
  let questionIntent: String; let evidenceDimensions: [String]
}
struct GoalPathSummaryNode: Codable, Equatable { let title: String; let summary: String }
struct GoalPathUnderstanding: Codable, Equatable { let normalizedGoal: String }
struct GoalPathArchitectureDecision: Codable, Equatable { let pathType: String }
struct GoalPathArchitecture: Codable, Equatable {
  let goalUnderstanding: GoalPathUnderstanding
  let pathArchitecture: GoalPathArchitectureDecision
  let stages: [GoalPathStage]
  let summaryPath: [GoalPathSummaryNode]
  let positioningSeeds: [GoalPathPositioningSeed]
}
struct GoalReadinessProfile: Codable, Equatable { let originalGoal: String }
struct StartingPointCurrentPosition: Codable, Equatable { let currentMilestone: String }
struct SummaryGrowthPathNode: Codable, Equatable { let title: String; let description: String }
struct SummaryGrowthPath: Codable, Equatable { let summaryPath: [SummaryGrowthPathNode] }

enum LegacyGoalDecompositionAdapter {
  static func make(from architecture: GoalPathArchitecture) -> GoalDecomposition {
    GoalDecomposition(
      goalDomain: architecture.goalUnderstanding.normalizedGoal,
      goalType: architecture.pathArchitecture.pathType,
      capabilityTree: architecture.stages.map {
        GoalCapabilityNode(id: $0.id, title: $0.title, description: $0.summary, dependsOn: $0.dependsOn.first)
      },
      milestones: architecture.stages.map {
        GoalMilestone(id: $0.id, title: $0.title, completionCriteria: $0.summary, evidence: $0.completionEvidence.map(\.text))
      },
      positionSeeds: architecture.positioningSeeds.map {
        "\($0.questionIntent)（关注：\($0.evidenceDimensions.joined(separator: "、"))）"
      })
  }

  static func makeSummary(from architecture: GoalPathArchitecture) -> SummaryGrowthPath {
    SummaryGrowthPath(summaryPath: architecture.summaryPath.map {
      SummaryGrowthPathNode(title: $0.title, description: $0.summary)
    })
  }
}

enum ExpeditionLevelFocusTargetStore {
  static func requiredSeconds(source: TaskItemSource, order: Int, fallbackMinutes: Int) -> Int {
    fallbackMinutes * 60
  }
}
enum ExpeditionStepFocusBridge {
  static func stepTargetSecondsEffective(
    source: TaskItemSource, order: Int, stepIndex: Int, stepCount: Int,
    levelEstimatedMinutes: Int
  ) -> Int { max(1, levelEstimatedMinutes * 60 / max(1, stepCount)) }
  static func accumulatedSeconds(source: TaskItemSource, order: Int, stepIndex: Int) -> Int { 0 }
}

private struct TestFailure: Error, CustomStringConvertible { let description: String }
private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
  guard condition() else { throw TestFailure(description: message) }
}

private struct MutationCase {
  let name: String
  let apply: (ExpeditionBlueprintStore, TaskItemSource) -> Void
}

@MainActor
private func architecture() -> GoalPathArchitecture {
  GoalPathArchitecture(
    goalUnderstanding: GoalPathUnderstanding(normalizedGoal: "ship"),
    pathArchitecture: GoalPathArchitectureDecision(pathType: "linear"),
    stages: [GoalPathStage(
      id: "stage-1", title: "Foundation", summary: "Build", dependsOn: [],
      completionEvidence: [GoalPathText(text: "Done")])],
    summaryPath: [GoalPathSummaryNode(title: "Foundation", summary: "Build")],
    positioningSeeds: [GoalPathPositioningSeed(
      questionIntent: "Locate", evidenceDimensions: ["artifact"])]
  )
}

@MainActor
private func mutationCases() -> [MutationCase] {
  let path = architecture()
  let decomposition = LegacyGoalDecompositionAdapter.make(from: path)
  return [
    MutationCase(name: "updateDisplayName") { $0.updateDisplayName("Renamed", for: $1) },
    MutationCase(name: "updatePlan") { $0.updatePlan(ultimateGoal: "Ship", pathMilestones: ["One"], for: $1) },
    MutationCase(name: "updateGoalDecomposition") { $0.updateGoalDecomposition(decomposition, ultimateGoal: "Ship", for: $1) },
    MutationCase(name: "updateGoalPathArchitecture") { $0.updateGoalPathArchitecture(path, ultimateGoal: "Ship", for: $1) },
    MutationCase(name: "updateAcceptedGoalPathArchitecture") {
      $0.updateAcceptedGoalPathArchitecture(
        path, profile: GoalReadinessProfile(originalGoal: "Ship"),
        goalFingerprint: "fingerprint", for: $1)
    },
    MutationCase(name: "updateSummaryGrowthPath") {
      $0.updateSummaryGrowthPath(SummaryGrowthPath(summaryPath: [
        SummaryGrowthPathNode(title: "One", description: "First")]), for: $1)
    },
    MutationCase(name: "updateStartingPointPosition") {
      $0.updateStartingPointPosition(StartingPointCurrentPosition(currentMilestone: "One"), for: $1)
    },
    MutationCase(name: "updateGoalResearchContext") {
      $0.updateGoalResearchContext(
        dailyTimeInvestment: "30m", biggestObstacle: "Time",
        whyWantToComplete: "Impact", ultimateGoal: "Ship", for: $1)
    },
    MutationCase(name: "updateQuickDirectionJSON") { $0.updateQuickDirectionJSON("{}", for: $1) },
    MutationCase(name: "updateStrategicDiagnosisJSON") { $0.updateStrategicDiagnosisJSON("{}", for: $1) },
    MutationCase(name: "updateRawBlueprintPlanJSON") { $0.updateRawBlueprintPlanJSON("{}", for: $1) },
    MutationCase(name: "replaceChat") {
      $0.replaceChat([ExpeditionChatMessage(id: "chat", role: "user", content: "Hi", createdAt: 1)], for: $1)
    },
    MutationCase(name: "appendChat") {
      $0.appendChat(ExpeditionChatMessage(id: "chat", role: "user", content: "Hi", createdAt: 1), for: $1)
    },
    MutationCase(name: "replaceChatMessageContent") {
      $0.replaceChatMessageContent(id: "seed-chat", content: "Changed", for: $1)
    },
    MutationCase(name: "setGeneratedLevels") {
      $0.setGeneratedLevels([ExpeditionGeneratedLevel(
        order: 1, title: "One", detail: "Do", estimatedMinutes: 15, milestoneSteps: ["Act"])], for: $1)
    },
    MutationCase(name: "appendAdaptiveFeedback") { $0.appendAdaptiveFeedback("too hard", for: $1) },
    MutationCase(name: "appendRouteGenerationAuditLog") {
      $0.appendRouteGenerationAuditLog(ExpeditionRouteGenerationAuditLog(
        id: "audit", createdAt: 1, firstRoundFailureReason: "invalid",
        secondRoundSuccess: true, finalFallbackRatio: 0), for: $1)
    },
    MutationCase(name: "removeTerritory") { $0.removeTerritory(for: $1) },
  ]
}

private func seededRoot() -> ExpeditionBlueprintRoot {
  var expedition = ExpeditionTerritorySnapshot.empty()
  expedition.customDisplayName = "Legacy expedition"
  expedition.chatMessages = [ExpeditionChatMessage(
    id: "seed-chat", role: "assistant", content: "Before", createdAt: 0)]
  var other = ExpeditionTerritorySnapshot.empty()
  other.customDisplayName = "Legacy other"
  other.chatMessages = expedition.chatMessages
  return ExpeditionBlueprintRoot(territories: [
    TaskItemSource.expedition.rawValue: expedition,
    TaskItemSource.taskBreakdown.rawValue: other,
  ])
}

private func makeDefaults(_ label: String) throws -> (UserDefaults, String, Data) {
  let suite = "planning-swiftdata-store-guard.\(label).\(UUID().uuidString)"
  guard let defaults = UserDefaults(suiteName: suite) else {
    throw TestFailure(description: "could not create defaults suite")
  }
  defaults.removePersistentDomain(forName: suite)
  let key = "expedition_blueprint_v1"
  let data = try JSONEncoder().encode(seededRoot())
  defaults.set(data, forKey: key)
  return (defaults, key, data)
}

@main
struct PlanningSwiftDataStoreGuardTests {
  @MainActor
  static func main() throws {
    var casesPassed = 0
    var checksPassed = 0
    var failures: [String] = []

    for mutation in mutationCases() {
      do {
        let (defaults, key, originalData) = try makeDefaults("blocked.\(mutation.name)")
        let store = ExpeditionBlueprintStore(planningSwiftDataStoreGuardTesting: defaults)
        let originalRoot = store.root
        mutation.apply(store, .expedition)
        try require(store.root == originalRoot, "changed expedition root")
        try require(defaults.data(forKey: key) == originalData, "wrote UserDefaults")
        try require(
          store.lastLegacyWriteRejection?.operation == mutation.name,
          "did not expose its rejection diagnostic")
        checksPassed += 3
        casesPassed += 1
      } catch {
        failures.append("\(mutation.name): \(error)")
      }
    }
    if !failures.isEmpty {
      for failure in failures { print("RED \(failure)") }
      throw TestFailure(description: "\(failures.count) expedition mutators are not fail closed")
    }

    for mutation in mutationCases() {
      let (defaults, key, originalData) = try makeDefaults("non-expedition.\(mutation.name)")
      let store = ExpeditionBlueprintStore(planningSwiftDataStoreGuardTesting: defaults)
      let originalRoot = store.root
      mutation.apply(store, .taskBreakdown)
      try require(store.root != originalRoot, "\(mutation.name) changed non-expedition behavior")
      try require(defaults.data(forKey: key) != originalData, "\(mutation.name) did not persist non-expedition")
      try require(store.lastLegacyWriteRejection == nil, "\(mutation.name) emitted false rejection")
      checksPassed += 3
      casesPassed += 1
    }

    let bootstrapStates = [
      "unknown", "bootstrapping", "ready", "fileFallback", "userDefaultsReadOnly",
      "selectionConflict", "recovery", "unavailable",
    ]
    let lifecycleWriters = ["onAppear", "onDisappear", "onChange", "staleAICompletion"]
    for state in bootstrapStates {
      for writer in lifecycleWriters {
        let (defaults, key, originalData) = try makeDefaults("\(state).\(writer)")
        let store = ExpeditionBlueprintStore(planningSwiftDataStoreGuardTesting: defaults)
        let originalRoot = store.root
        store.updatePlan(ultimateGoal: "stale", pathMilestones: [writer], for: .expedition)
        try require(store.root == originalRoot, "\(state)/\(writer) found a startup write window")
        try require(defaults.data(forKey: key) == originalData, "\(state)/\(writer) persisted")
        checksPassed += 2
        casesPassed += 1
      }
    }

    let (projectionDefaults, projectionKey, projectionData) = try makeDefaults("projection")
    let projectionStore = ExpeditionBlueprintStore(
      planningSwiftDataStoreGuardTesting: projectionDefaults)
    let otherBefore = projectionStore.snapshot(for: .taskBreakdown)
    var projection = ExpeditionTerritorySnapshot.empty()
    projection.customDisplayName = "Authoritative"
    projection.ultimateGoal = "Coordinator goal"
    let projectionPublisher =
      PlanningCoordinatorExpeditionProjectionCapability.makeForTesting(projectionStore)
    projectionPublisher.publish(projection)
    try require(projectionStore.snapshot(for: .expedition) == projection, "projection not published")
    try require(projectionStore.snapshot(for: .taskBreakdown) == otherBefore, "projection changed another territory")
    try require(projectionDefaults.data(forKey: projectionKey) == projectionData, "projection persisted")
    let projectedRoot = projectionStore.root
    projectionStore.updateDisplayName("stale legacy", for: .expedition)
    try require(projectionStore.root == projectedRoot, "projection enabled a legacy mutator")
    try require(projectionDefaults.data(forKey: projectionKey) == projectionData, "post-projection mutator persisted")
    projectionStore.updateDisplayName("Updated other", for: .taskBreakdown)
    try require(
      projectionStore.snapshot(for: .expedition) == projection,
      "non-expedition mutation removed in-memory projection")
    let persistedData = try requireData(projectionDefaults.data(forKey: projectionKey))
    let persistedRoot = try JSONDecoder().decode(ExpeditionBlueprintRoot.self, from: persistedData)
    try require(
      persistedRoot.territories[TaskItemSource.expedition.rawValue]
        == seededRoot().territories[TaskItemSource.expedition.rawValue],
      "non-expedition mutation indirectly persisted authoritative projection")
    try require(
      persistedRoot.territories[TaskItemSource.taskBreakdown.rawValue]?.customDisplayName
        == "Updated other",
      "non-expedition mutation was not persisted")
    checksPassed += 8
    casesPassed += 1

    let absentSuite = "planning-swiftdata-store-guard.absent.\(UUID().uuidString)"
    guard let absentDefaults = UserDefaults(suiteName: absentSuite) else {
      throw TestFailure(description: "could not create absent defaults suite")
    }
    absentDefaults.removePersistentDomain(forName: absentSuite)
    let absentKey = "expedition_blueprint_v1"
    var absentRoot = ExpeditionBlueprintRoot(territories: [:])
    absentRoot.territories[TaskItemSource.taskBreakdown.rawValue] =
      seededRoot().territories[TaskItemSource.taskBreakdown.rawValue]
    absentDefaults.set(try JSONEncoder().encode(absentRoot), forKey: absentKey)
    let absentStore = ExpeditionBlueprintStore(
      planningSwiftDataStoreGuardTesting: absentDefaults)
    var absentProjection = ExpeditionTerritorySnapshot.empty()
    absentProjection.ultimateGoal = "In-memory only"
    PlanningCoordinatorExpeditionProjectionCapability.makeForTesting(absentStore)
      .publish(absentProjection)
    absentStore.updateDisplayName("Updated absent other", for: .taskBreakdown)
    let absentPersisted = try JSONDecoder().decode(
      ExpeditionBlueprintRoot.self,
      from: requireData(absentDefaults.data(forKey: absentKey)))
    try require(
      absentPersisted.territories[TaskItemSource.expedition.rawValue] == nil,
      "persist invented a legacy expedition key that was absent at initialization")
    try require(
      absentPersisted.territories[TaskItemSource.taskBreakdown.rawValue]?.customDisplayName
        == "Updated absent other",
      "absent-case non-expedition mutation was not persisted")
    try require(
      absentStore.snapshot(for: .expedition) == absentProjection,
      "absent-case persist removed in-memory projection")
    checksPassed += 3
    casesPassed += 1

    print("Planning SwiftData Store guard: \(casesPassed) cases, \(checksPassed) checks PASS")
  }
}

private func requireData(_ data: Data?) throws -> Data {
  guard let data else { throw TestFailure(description: "missing persisted root") }
  return data
}
