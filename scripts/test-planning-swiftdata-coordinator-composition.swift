import Foundation
import SwiftData

struct ExpeditionGeneratedLevel: Equatable {
  let order: Int
  var title: String
  var detail: String
  var estimatedMinutes: Int
  var milestoneSteps: [String]?
}

struct StartingPointCurrentPosition: Equatable {
  let currentMilestone: String
  let completed: [String]
  let uncompleted: [String]
  let confidence: Double
}

struct ExpeditionTerritorySnapshot: Equatable {
  var customDisplayName: String?
  var ultimateGoal: String
  var pathMilestones: [String]
  var startingPointPosition: StartingPointCurrentPosition?
  var generatedLevels: [ExpeditionGeneratedLevel]

  static func empty() -> ExpeditionTerritorySnapshot {
    ExpeditionTerritorySnapshot(
      customDisplayName: nil,
      ultimateGoal: "",
      pathMilestones: [],
      startingPointPosition: nil,
      generatedLevels: [])
  }
}

@MainActor
protocol ExpeditionBlueprintAuthoritativeProjectionPublishing {
  func publish(_ snapshot: ExpeditionTerritorySnapshot)
}

@MainActor
private final class SnapshotRecorder: ExpeditionBlueprintAuthoritativeProjectionPublishing {
  private(set) var snapshots: [ExpeditionTerritorySnapshot] = []
  func publish(_ snapshot: ExpeditionTerritorySnapshot) { snapshots.append(snapshot) }
}

@MainActor
enum PlanningCoordinatorExpeditionProjectionCapability {
  static let publisher: any ExpeditionBlueprintAuthoritativeProjectionPublishing = SnapshotRecorder()
}

private struct CompositionTestFailure: Error, CustomStringConvertible {
  let description: String
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
  guard condition() else { throw CompositionTestFailure(description: message) }
}

private struct AggregateFixture: Decodable {
  let value: PlanningContractAggregate
}

private struct ThrowingGenerator: PlanningMockGenerating {
  func generate(_ request: PlanningMockRequest) async throws -> PlanningMockCandidateEnvelope {
    throw PlanningMockRuntimeError.emptyCandidate
  }
}

private struct FixedCompositionClock: PlanningClock {
  func nowISO8601() -> String { "2026-07-15T08:00:00Z" }
  func wait(milliseconds: Int) async throws {}
}

private actor CompositionRepository: PlanningAggregateRepository {
  private var aggregate: PlanningContractAggregate?
  private let failSave: Bool
  private let failLoad: Bool
  private let failList: Bool
  private let listDelayNanoseconds: UInt64

  init(
    aggregate: PlanningContractAggregate? = nil,
    failSave: Bool = false,
    failLoad: Bool = false,
    failList: Bool = false,
    listDelayNanoseconds: UInt64 = 0
  ) {
    self.aggregate = aggregate
    self.failSave = failSave
    self.failLoad = failLoad
    self.failList = failList
    self.listDelayNanoseconds = listDelayNanoseconds
  }

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    if failSave { throw CompositionTestFailure(description: "injected save failure") }
    aggregate = request.aggregate
    return PlanningCommitReceipt(
      goalId: request.aggregate.id,
      storedVersion: request.aggregate.aggregateVersion,
      commitHash: "test",
      committedAt: request.savedAt,
      warnings: [])
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    if failLoad { throw CompositionTestFailure(description: "injected load failure") }
    guard let aggregate, aggregate.id == goalId else {
      throw CompositionTestFailure(description: "missing aggregate")
    }
    return PlanningLoadResult(
      aggregate: aggregate, source: .primary,
      recoveredFromVersion: nil, warnings: [])
  }

  func list() async throws -> [PlanningGoalSummary] {
    if listDelayNanoseconds > 0 {
      try await Task.sleep(nanoseconds: listDelayNanoseconds)
    }
    if failList { throw CompositionTestFailure(description: "injected list failure") }
    guard let aggregate else { return [] }
    return [PlanningGoalSummary(
      goalId: aggregate.id,
      aggregateVersion: aggregate.aggregateVersion,
      normalizedText: aggregate.goal.normalizedText,
      goalStatus: aggregate.goal.status,
      updatedAt: aggregate.goal.updatedAt)]
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    throw CompositionTestFailure(description: "unsupported recovery")
  }
}

@MainActor
private final class AggregateProjectionRecorder: PlanningAggregateProjectionPublishing {
  private(set) var aggregates: [PlanningContractAggregate] = []
  func publish(_ aggregate: PlanningContractAggregate) { aggregates.append(aggregate) }
}

private struct FailingContainerBuilder: PlanningSwiftDataContainerBuilding {
  func makeContainer(
    schema: Schema,
    migrationPlan: any SchemaMigrationPlan.Type,
    configuration: ModelConfiguration
  ) throws -> ModelContainer {
    throw CompositionTestFailure(description: "injected container failure")
  }
}

@main
private enum PlanningSwiftDataCoordinatorCompositionTests {
  @MainActor
  static func main() async throws {
    guard CommandLine.arguments.count == 2 else {
      throw CompositionTestFailure(description: "missing fixture path")
    }
    let fixtureURL = URL(fileURLWithPath: CommandLine.arguments[1])
    let fixture = try JSONDecoder().decode(
      AggregateFixture.self,
      from: Data(contentsOf: fixtureURL))
    var casesPassed = 0
    var checksPassed = 0

    let snapshotRecorder = SnapshotRecorder()
    PlanningCoordinatorAggregateProjectionAdapter(publisher: snapshotRecorder)
      .publish(fixture.value)
    let snapshot = try requireValue(snapshotRecorder.snapshots.last, "projection missing")
    try require(snapshot.customDisplayName == "上架应用", "display name not authoritative")
    try require(snapshot.ultimateGoal == "上架应用", "goal not projected")
    try require(snapshot.pathMilestones == ["阶段 1", "阶段 2", "阶段 3"], "stages not ordered")
    try require(snapshot.startingPointPosition == StartingPointCurrentPosition(
      currentMilestone: "阶段 2", completed: ["阶段 1"],
      uncompleted: ["阶段 3"], confidence: 0.9), "position not projected")
    try require(snapshot.generatedLevels.first == ExpeditionGeneratedLevel(
      order: 1, title: "里程碑 1", detail: "结果 1", estimatedMinutes: 30,
      milestoneSteps: ["步骤 1", "步骤 2"]), "milestone and steps not projected")
    let mixedHistory = try adversarialAggregate(fixtureURL: fixtureURL)
    PlanningCoordinatorAggregateProjectionAdapter(publisher: snapshotRecorder)
      .publish(mixedHistory)
    let filtered = try requireValue(snapshotRecorder.snapshots.last, "filtered projection missing")
    try require(
      filtered.pathMilestones == ["阶段 0", "阶段 1", "阶段 2", "阶段 3", "阶段 4"],
      "historical Roadmap stages leaked or active stages were not ordered")
    try require(filtered.startingPointPosition == StartingPointCurrentPosition(
      currentMilestone: "阶段 2", completed: ["阶段 0", "阶段 1"],
      uncompleted: ["阶段 3", "阶段 4"], confidence: 0.9),
      "position used history or session ID order")
    try require(
      filtered.generatedLevels.map(\.title) == ["里程碑 1", "里程碑 2", "里程碑 3"],
      "historical Quest milestones leaked or active milestones were not ordered")
    try require(
      filtered.generatedLevels.first?.milestoneSteps == ["步骤 1", "步骤 2"],
      "historical or physically ordered Steps leaked")
    PlanningCoordinatorAggregateProjectionAdapter(publisher: snapshotRecorder)
      .publish(reorderedAggregate(mixedHistory))
    try require(
      snapshotRecorder.snapshots.last == filtered,
      "projection changed with physical aggregate ordering")
    casesPassed += 1
    checksPassed += 10

    let successfulPublisher = AggregateProjectionRecorder()
    let successful = PlanningCoordinator(
      repository: CompositionRepository(), generator: ThrowingGenerator(),
      clock: FixedCompositionClock(), todayLinker: PlanningMockTodayActionLinker(),
      projectionPublisher: successfulPublisher,
      goalInput: PlanningMockScenarioGoalInput(goal: "目标", deadline: "期限", optionalContext: nil))
    await successful.send(submitCommand(id: "save-success"))
    try require(successfulPublisher.aggregates.map(\.aggregateVersion) == [1],
      "successful save did not publish")
    casesPassed += 1
    checksPassed += 1

    let failedSavePublisher = AggregateProjectionRecorder()
    let failedSave = PlanningCoordinator(
      repository: CompositionRepository(failSave: true), generator: ThrowingGenerator(),
      clock: FixedCompositionClock(), todayLinker: PlanningMockTodayActionLinker(),
      projectionPublisher: failedSavePublisher,
      goalInput: PlanningMockScenarioGoalInput(goal: "目标", deadline: "期限", optionalContext: nil))
    await failedSave.send(submitCommand(id: "save-failure"))
    try require(failedSavePublisher.aggregates.isEmpty, "failed save published")
    casesPassed += 1
    checksPassed += 1

    let loadedPublisher = AggregateProjectionRecorder()
    let loaded = PlanningCoordinator(
      repository: CompositionRepository(aggregate: fixture.value), generator: ThrowingGenerator(),
      clock: FixedCompositionClock(), todayLinker: PlanningMockTodayActionLinker(),
      projectionPublisher: loadedPublisher)
    await loaded.resume(goalId: fixture.value.id)
    try require(loadedPublisher.aggregates == [fixture.value], "successful load did not publish")
    casesPassed += 1
    checksPassed += 1

    let failedLoadPublisher = AggregateProjectionRecorder()
    let failedLoad = PlanningCoordinator(
      repository: CompositionRepository(aggregate: fixture.value, failLoad: true),
      generator: ThrowingGenerator(), clock: FixedCompositionClock(),
      todayLinker: PlanningMockTodayActionLinker(), projectionPublisher: failedLoadPublisher)
    await failedLoad.resume(goalId: fixture.value.id)
    try require(failedLoadPublisher.aggregates.isEmpty, "failed load published")
    casesPassed += 1
    checksPassed += 1

    let noMainline = PlanningCoordinator(
      repository: CompositionRepository(), generator: ThrowingGenerator(),
      clock: FixedCompositionClock(), todayLinker: PlanningMockTodayActionLinker())
    let noMainlineResult = await noMainline.resumeLatest()
    try require(noMainlineResult == .noMainline,
      "empty repository did not report noMainline")
    casesPassed += 1
    checksPassed += 1

    let resumed = PlanningCoordinator(
      repository: CompositionRepository(
        aggregate: fixture.value, listDelayNanoseconds: 50_000_000),
      generator: ThrowingGenerator(),
      clock: FixedCompositionClock(), todayLinker: PlanningMockTodayActionLinker())
    let resumedResult = await resumed.resumeLatest()
    try require(resumedResult == .resumed,
      "existing aggregate did not report resumed")
    casesPassed += 1
    checksPassed += 1

    let failedList = PlanningCoordinator(
      repository: CompositionRepository(failList: true), generator: ThrowingGenerator(),
      clock: FixedCompositionClock(), todayLinker: PlanningMockTodayActionLinker())
    let failedListResult = await failedList.resumeLatest()
    try require(failedListResult == .unavailable,
      "list failure was misreported as noMainline")
    casesPassed += 1
    checksPassed += 1

    let latestFailedLoad = PlanningCoordinator(
      repository: CompositionRepository(aggregate: fixture.value, failLoad: true),
      generator: ThrowingGenerator(), clock: FixedCompositionClock(),
      todayLinker: PlanningMockTodayActionLinker())
    let failedLoadResult = await latestFailedLoad.resumeLatest()
    try require(failedLoadResult == .unavailable,
      "latest load failure was misreported as noMainline")
    casesPassed += 1
    checksPassed += 1

    let invalidPresentation = try presenterInvalidAggregate(fixtureURL: fixtureURL)
    let presenterFailure = PlanningCoordinator(
      repository: CompositionRepository(aggregate: invalidPresentation),
      generator: ThrowingGenerator(), clock: FixedCompositionClock(),
      todayLinker: PlanningMockTodayActionLinker())
    let presenterFailureResult = await presenterFailure.resumeLatest()
    try require(presenterFailureResult == .unavailable,
      "presenter failure did not fail closed as unavailable")
    try require(presenterFailure.aggregate == nil,
      "presenter failure installed an invalid aggregate")
    casesPassed += 1
    checksPassed += 2

    let unavailable = PlanningPersistenceProductionComposition.makeRepository(
      baseDirectory: FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true),
      containerBuilder: FailingContainerBuilder())
    do {
      _ = try await unavailable.load(goalId: fixture.value.id)
      throw CompositionTestFailure(description: "construction failure stayed writable")
    } catch let error as PlanningPersistenceBootstrapError {
      try require(error.code == .unavailable, "construction failure was not unavailable")
    }
    casesPassed += 1
    checksPassed += 1

    print("Planning SwiftData Coordinator composition: \(casesPassed) cases, \(checksPassed) checks PASS")
  }

  private static func submitCommand(id: String) -> PlanningMockFlowCommand {
    PlanningMockFlowCommand(
      schemaVersion: "1.0.0", commandId: id, goalId: nil,
      expectedAggregateVersion: nil, occurredAt: "2026-07-15T08:00:00Z",
      type: .submitGoal,
      payload: .object([
        "goal": .string("目标"), "deadline": .string("期限"), "optionalContext": .null,
      ]))
  }

  private static func reorderedAggregate(
    _ value: PlanningContractAggregate
  ) -> PlanningContractAggregate {
    PlanningContractAggregate(
      id: value.id, schemaVersion: value.schemaVersion,
      aggregateVersion: value.aggregateVersion, goal: value.goal,
      roadmapVersions: Array(value.roadmapVersions.reversed()),
      roadmaps: Array(value.roadmaps.reversed()),
      stages: Array(value.stages.reversed()),
      quests: Array(value.quests.reversed()),
      milestones: Array(value.milestones.reversed()),
      steps: Array(value.steps.reversed()),
      positioningSessions: value.positioningSessions.reversed().map {
        PlanningContractPositioningSession(
          id: $0.id, schemaVersion: $0.schemaVersion, entityVersion: $0.entityVersion,
          createdAt: $0.createdAt, updatedAt: $0.updatedAt, goalId: $0.goalId,
          roadmapVersionId: $0.roadmapVersionId,
          primarySelectionStageId: $0.primarySelectionStageId, answers: $0.answers,
          currentQuestionIndex: $0.currentQuestionIndex,
          completedStageIds: Array($0.completedStageIds.reversed()),
          currentStageId: $0.currentStageId,
          upcomingStageIds: Array($0.upcomingStageIds.reversed()),
          confidence: $0.confidence, followUpReason: $0.followUpReason,
          status: $0.status)
      },
      aiGenerations: value.aiGenerations, userCorrections: value.userCorrections,
      events: value.events, todayActionLinks: value.todayActionLinks,
      processedCommandIds: value.processedCommandIds)
  }

  private static func adversarialAggregate(
    fixtureURL: URL
  ) throws -> PlanningContractAggregate {
    guard var root = try JSONSerialization.jsonObject(
      with: Data(contentsOf: fixtureURL)) as? [String: Any],
      var value = root["value"] as? [String: Any],
      let originalStages = value["stages"] as? [[String: Any]],
      let originalVersions = value["roadmapVersions"] as? [[String: Any]],
      let originalRoadmaps = value["roadmaps"] as? [[String: Any]],
      let originalSessions = value["positioningSessions"] as? [[String: Any]],
      let originalQuests = value["quests"] as? [[String: Any]],
      let originalMilestones = value["milestones"] as? [[String: Any]],
      let originalSteps = value["steps"] as? [[String: Any]]
    else { throw CompositionTestFailure(description: "fixture shape changed") }

    var stageZero = originalStages[0]
    stageZero["id"] = "stage-0"
    stageZero["title"] = "阶段 0"
    stageZero["order"] = 0
    stageZero["status"] = "completed"
    var stageFour = originalStages[2]
    stageFour["id"] = "stage-4"
    stageFour["title"] = "阶段 4"
    stageFour["order"] = 4
    var historicalStage = originalStages[0]
    historicalStage["id"] = "historical-stage"
    historicalStage["roadmapId"] = "historical-roadmap"
    historicalStage["title"] = "历史阶段"
    value["stages"] = [
      historicalStage, stageFour, originalStages[2], stageZero,
      originalStages[1], originalStages[0],
    ]

    var historicalVersion = originalVersions[0]
    historicalVersion["id"] = "historical-version"
    historicalVersion["roadmapId"] = "historical-roadmap"
    historicalVersion["isActive"] = false
    value["roadmapVersions"] = [historicalVersion, originalVersions[0]]

    var historicalRoadmap = originalRoadmaps[0]
    historicalRoadmap["id"] = "historical-roadmap"
    historicalRoadmap["versionId"] = "historical-version"
    historicalRoadmap["activeStageId"] = "historical-stage"
    value["roadmaps"] = [historicalRoadmap, originalRoadmaps[0]]

    var activeSession = originalSessions[0]
    activeSession["completedStageIds"] = ["stage-1", "stage-0"]
    activeSession["upcomingStageIds"] = ["stage-4", "stage-3"]
    var historicalSession = originalSessions[0]
    historicalSession["id"] = "historical-positioning"
    historicalSession["roadmapVersionId"] = "historical-version"
    historicalSession["primarySelectionStageId"] = "historical-stage"
    historicalSession["currentStageId"] = "historical-stage"
    historicalSession["completedStageIds"] = []
    historicalSession["upcomingStageIds"] = []
    historicalSession["updatedAt"] = "2026-07-14T12:00:00.000Z"
    value["positioningSessions"] = [activeSession, historicalSession]

    var historicalQuest = originalQuests[0]
    historicalQuest["id"] = "historical-quest"
    historicalQuest["roadmapVersionId"] = "historical-version"
    historicalQuest["stageId"] = "historical-stage"
    historicalQuest["title"] = "历史关卡"
    value["quests"] = [historicalQuest, originalQuests[0]]

    var historicalMilestone = originalMilestones[0]
    historicalMilestone["id"] = "historical-milestone"
    historicalMilestone["questId"] = "historical-quest"
    historicalMilestone["title"] = "历史里程碑"
    value["milestones"] = [
      historicalMilestone, originalMilestones[2],
      originalMilestones[0], originalMilestones[1],
    ]

    var historicalStep = originalSteps[0]
    historicalStep["id"] = "historical-step"
    historicalStep["milestoneId"] = "historical-milestone"
    historicalStep["title"] = "历史步骤"
    value["steps"] = [historicalStep, originalSteps[1], originalSteps[0]]

    root["value"] = value
    return try JSONDecoder().decode(
      AggregateFixture.self,
      from: JSONSerialization.data(withJSONObject: root)).value
  }

  private static func presenterInvalidAggregate(
    fixtureURL: URL
  ) throws -> PlanningContractAggregate {
    guard var root = try JSONSerialization.jsonObject(
      with: Data(contentsOf: fixtureURL)) as? [String: Any],
      var value = root["value"] as? [String: Any],
      var goal = value["goal"] as? [String: Any],
      var versions = value["roadmapVersions"] as? [[String: Any]],
      var latest = versions.last,
      var snapshot = latest["snapshot"] as? [String: Any]
    else { throw CompositionTestFailure(description: "fixture shape changed") }
    goal["status"] = "draft"
    value["goal"] = goal
    value["stages"] = []
    snapshot["summaryPath"] = "invalid-presentation"
    latest["snapshot"] = snapshot
    versions[versions.count - 1] = latest
    value["roadmapVersions"] = versions
    root["value"] = value
    return try JSONDecoder().decode(
      AggregateFixture.self,
      from: JSONSerialization.data(withJSONObject: root)).value
  }
}

private func requireValue<T>(_ value: T?, _ message: String) throws -> T {
  guard let value else { throw CompositionTestFailure(description: message) }
  return value
}
