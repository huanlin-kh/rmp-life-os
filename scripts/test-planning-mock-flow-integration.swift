import Foundation

private struct IntegrationFailure: Error, CustomStringConvertible {
    let description: String
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else { throw IntegrationFailure(description: message) }
}

private actor WaitRecorder {
    private var values: [Int] = []
    func record(_ value: Int) { values.append(value) }
    func recorded() -> [Int] { values }
}

private struct FixedClock: PlanningClock {
    let recorder: WaitRecorder
    func nowISO8601() -> String { "2026-07-15T08:00:00Z" }
    func wait(milliseconds: Int) async throws { await recorder.record(milliseconds) }
}

private actor TodayRecorder: PlanningMockTodayActionLinking {
    private var stepIds: [String] = []
    func createTaskItemID(stepId: String, requestId _: String) async throws -> String {
        stepIds.append(stepId)
        return "mock-task-\(stepId)"
    }
    func recorded() -> [String] { stepIds }
}

private actor FailingRepository: PlanningAggregateRepository {
    private let base: PlanningFileRepository
    private let failAtSave: Int?
    private var saves = 0

    init(base: PlanningFileRepository, failAtSave: Int?) {
        self.base = base
        self.failAtSave = failAtSave
    }

    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
        saves += 1
        if saves == failAtSave {
            throw PlanningPersistenceError(
                code: .ioOperationFailed,
                context: PlanningPersistenceSafeContext(
                    goalId: request.aggregate.id, artifactId: nil,
                    expectedVersion: request.expectedStoredVersion,
                    actualVersion: nil, recoveredFromVersion: nil
                )
            )
        }
        return try await base.save(request)
    }

    func load(goalId: String) async throws -> PlanningLoadResult { try await base.load(goalId: goalId) }
    func list() async throws -> [PlanningGoalSummary] { try await base.list() }
    func recover(goalId: String) async throws -> PlanningRecoveryResult { try await base.recover(goalId: goalId) }
}

@MainActor
private struct Harness {
    let coordinator: PlanningCoordinator
    let repository: FailingRepository
    let adapter: PlanningMockAdapter
    let waits: WaitRecorder
    let today: TodayRecorder
    let input: PlanningMockScenarioGoalInput
}

@MainActor
private func harness(
    scenarioId: String,
    caseId: String,
    root: URL,
    resources: URL,
    behaviors: [PlanningMockAdapterBehavior] = [],
    failAtSave: Int? = nil
) throws -> Harness {
    let catalog = PlanningMockScenarioCatalog(loader: .directory(resources))
    let scenario = try catalog.scenario(id: scenarioId)
    let caseRoot = root.appendingPathComponent(caseId, isDirectory: true)
    let fileRepository = PlanningFileRepository(
        rootURL: caseRoot,
        protectionHook: { _ in },
        transactionIDProvider: { UUID().uuidString },
        isoTimeProvider: { "2026-07-15T08:00:00Z" }
    )
    let repository = FailingRepository(base: fileRepository, failAtSave: failAtSave)
    let adapter = PlanningMockAdapter(scenario: scenario, behaviors: behaviors)
    let waits = WaitRecorder()
    let today = TodayRecorder()
    let coordinator = PlanningCoordinator(
        repository: repository,
        generator: adapter,
        clock: FixedClock(recorder: waits),
        todayLinker: today,
        goalInput: scenario.goalInput
    )
    return Harness(
        coordinator: coordinator, repository: repository, adapter: adapter,
        waits: waits, today: today, input: scenario.goalInput
    )
}

private func command(
    _ type: PlanningMockFlowCommandType,
    id: String,
    goalId: String?,
    version: Int?,
    payload: PlanningJSONValue
) -> PlanningMockFlowCommand {
    PlanningMockFlowCommand(
        schemaVersion: "1.0.0", commandId: id, goalId: goalId,
        expectedAggregateVersion: version, occurredAt: "2026-07-15T08:00:00Z",
        type: type, payload: payload
    )
}

@MainActor
private func submit(_ harness: Harness, id: String) async {
    await harness.coordinator.send(command(
        .submitGoal, id: id, goalId: nil, version: nil,
        payload: .object([
            "goal": .string(harness.input.goal),
            "deadline": .string(harness.input.deadline),
            "optionalContext": harness.input.optionalContext.map(PlanningJSONValue.string) ?? .null,
        ])
    ))
}

@MainActor
private func confirm(_ harness: Harness, id: String) async {
    await harness.coordinator.send(command(
        .confirmGoalUnderstanding, id: id,
        goalId: harness.coordinator.aggregate?.id,
        version: harness.coordinator.aggregate?.aggregateVersion,
        payload: .object([:])
    ))
}

@MainActor
private func select(_ harness: Harness, id: String, stageId: String?) async {
    await harness.coordinator.send(command(
        .selectStage, id: id, goalId: harness.coordinator.aggregate?.id,
        version: harness.coordinator.aggregate?.aggregateVersion,
        payload: .object(["stageId": stageId.map(PlanningJSONValue.string) ?? .null])
    ))
}

@MainActor
private func answer(_ harness: Harness, id: String) async {
    await harness.coordinator.send(command(
        .answerPositionFollowUp, id: id, goalId: harness.coordinator.aggregate?.id,
        version: harness.coordinator.aggregate?.aggregateVersion,
        payload: .object(["questionId": .string("question-core-flow"), "optionId": .string("option-partial")])
    ))
}

@MainActor
private func enterQuest(_ harness: Harness, id: String) async {
    let questId = harness.coordinator.aggregate?.quests.first(where: { $0.status == .active })?.id ?? ""
    await harness.coordinator.send(command(
        .enterCurrentQuest, id: id, goalId: harness.coordinator.aggregate?.id,
        version: harness.coordinator.aggregate?.aggregateVersion,
        payload: .object(["questId": .string(questId)])
    ))
}

@MainActor
private func openMilestone(_ harness: Harness, id: String) async {
    let milestoneId = harness.coordinator.aggregate?.milestones.sorted(by: { $0.order < $1.order }).first?.id ?? ""
    await harness.coordinator.send(command(
        .openMilestone, id: id, goalId: harness.coordinator.aggregate?.id,
        version: harness.coordinator.aggregate?.aggregateVersion,
        payload: .object(["milestoneId": .string(milestoneId)])
    ))
}

@MainActor
private func addToday(_ harness: Harness, id: String) async {
    let stepId = harness.coordinator.aggregate?.steps.sorted(by: { $0.order < $1.order }).first?.id ?? ""
    await harness.coordinator.send(command(
        .addStepToToday, id: id, goalId: harness.coordinator.aggregate?.id,
        version: harness.coordinator.aggregate?.aggregateVersion,
        payload: .object(["stepId": .string(stepId)])
    ))
}

@MainActor
private func advanceToQuest(_ harness: Harness, prefix: String, stageId: String) async {
    await submit(harness, id: "\(prefix)-submit")
    await confirm(harness, id: "\(prefix)-confirm")
    await select(harness, id: "\(prefix)-select", stageId: stageId)
}

@MainActor
private func advanceToSteps(_ harness: Harness, prefix: String, stageId: String) async {
    await advanceToQuest(harness, prefix: prefix, stageId: stageId)
    if harness.coordinator.viewState.route == .positionFollowUp {
        await answer(harness, id: "\(prefix)-answer")
    }
    await enterQuest(harness, id: "\(prefix)-enter")
    await openMilestone(harness, id: "\(prefix)-open")
}

@main
private enum PlanningMockFlowIntegrationTestMain {
    @MainActor
    static func main() async throws {
        var failures: [String] = []
        var passed = 0
        guard CommandLine.arguments.count == 3 else {
            print(#"{"failures":["missing paths"],"passed":0}"#)
            exit(1)
        }
        let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let resources = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)

        func run(_ name: String, _ operation: @MainActor () async throws -> Void) async {
            do {
                try await operation()
                passed += 1
            } catch {
                failures.append("\(name): \(error)")
            }
        }

        await run("happy path") {
            let h = try harness(scenarioId: "happy-path", caseId: "happy", root: root, resources: resources)
            await advanceToSteps(h, prefix: "happy", stageId: "stage-2")
            await addToday(h, id: "happy-today")
            try require(h.coordinator.viewState.route == .todayAction, "expected Today route")
            try require(h.coordinator.aggregate?.aggregateVersion == 8, "expected version 8")
        }

        await run("follow-up path") {
            let h = try harness(scenarioId: "follow-up-path", caseId: "follow", root: root, resources: resources)
            await advanceToQuest(h, prefix: "follow", stageId: "stage-2")
            try require(h.coordinator.viewState.route == .positionFollowUp, "expected follow-up")
            await answer(h, id: "follow-answer")
            try require(h.coordinator.viewState.route == .currentQuest, "expected current Quest")
        }

        await run("none of these") {
            let h = try harness(scenarioId: "happy-path", caseId: "none", root: root, resources: resources)
            await submit(h, id: "none-submit")
            await confirm(h, id: "none-confirm")
            await select(h, id: "none-select", stageId: nil)
            try require(h.coordinator.viewState.route == .currentQuest, "none path did not resolve")
        }

        await run("duplicate goal") {
            let h = try harness(scenarioId: "happy-path", caseId: "duplicate", root: root, resources: resources)
            await submit(h, id: "duplicate-submit")
            let version = h.coordinator.aggregate?.aggregateVersion
            await submit(h, id: "duplicate-submit")
            try require(h.coordinator.aggregate?.aggregateVersion == version, "duplicate mutated aggregate")
        }

        await run("empty analysis") {
            let h = try harness(scenarioId: "happy-path", caseId: "empty", root: root, resources: resources, behaviors: [.empty])
            await submit(h, id: "empty-submit")
            try require(h.coordinator.viewState.status == .failed, "empty candidate not failed")
            try require(h.coordinator.flowState.error?.code == .emptyResult, "wrong empty error")
        }

        await run("malformed candidate") {
            let h = try harness(scenarioId: "happy-path", caseId: "malformed", root: root, resources: resources, behaviors: [.malformed])
            await submit(h, id: "malformed-submit")
            try require(h.coordinator.flowState.error?.code == .invalidCandidate, "wrong malformed error")
        }

        await run("timeout") {
            let h = try harness(scenarioId: "happy-path", caseId: "timeout", root: root, resources: resources, behaviors: [.timeout])
            await submit(h, id: "timeout-submit")
            try require(h.coordinator.flowState.error?.code == .timedOut, "wrong timeout error")
        }

        await run("retry request identity") {
            let h = try harness(scenarioId: "happy-path", caseId: "retry", root: root, resources: resources, behaviors: [.timeout, .normal])
            await submit(h, id: "retry-submit")
            await h.coordinator.send(command(
                .retryActiveRequest, id: "retry-command", goalId: h.coordinator.aggregate?.id,
                version: h.coordinator.aggregate?.aggregateVersion, payload: .object([:])
            ))
            let ids = await h.adapter.recordedRequestIds()
            try require(ids.count == 2 && ids[0] != ids[1], "retry reused request id")
            try require(h.coordinator.viewState.route == .goalUnderstanding, "retry did not recover")
        }

        await run("stale discarded") {
            let h = try harness(scenarioId: "happy-path", caseId: "stale", root: root, resources: resources, behaviors: [.stale])
            await submit(h, id: "stale-submit")
            try require(h.coordinator.aggregate?.aggregateVersion == 1, "stale changed aggregate")
            try require(h.coordinator.viewState.route == .goalInput, "stale changed route")
            try require(h.coordinator.viewState.status == .stale, "stale status missing")
        }

        await run("save failure rollback") {
            let h = try harness(scenarioId: "happy-path", caseId: "save-failure", root: root, resources: resources, failAtSave: 2)
            let confirmed = h.coordinator.viewState
            await submit(h, id: "save-submit")
            try require(h.coordinator.viewState == confirmed, "failed save published state")
        }

        await run("resume stage selection") {
            let h = try harness(scenarioId: "happy-path", caseId: "resume-stage", root: root, resources: resources)
            await submit(h, id: "resume-stage-submit")
            await confirm(h, id: "resume-stage-confirm")
            let resumed = PlanningCoordinator(
                repository: h.repository, generator: h.adapter,
                clock: FixedClock(recorder: h.waits), todayLinker: h.today
            )
            await resumed.resume(goalId: h.coordinator.aggregate?.id)
            try require(resumed.viewState.route == .stageSelection, "wrong stage resume route")
        }

        await run("resume current Quest") {
            let h = try harness(scenarioId: "happy-path", caseId: "resume-quest", root: root, resources: resources)
            await advanceToQuest(h, prefix: "resume-quest", stageId: "stage-2")
            let resumed = PlanningCoordinator(
                repository: h.repository, generator: h.adapter,
                clock: FixedClock(recorder: h.waits), todayLinker: h.today
            )
            await resumed.resume(goalId: h.coordinator.aggregate?.id)
            try require(resumed.viewState.route == .currentQuest, "wrong Quest resume route")
        }

        await run("one milestone steps") {
            let h = try harness(scenarioId: "happy-path", caseId: "one-milestone", root: root, resources: resources)
            await advanceToSteps(h, prefix: "one", stageId: "stage-2")
            let milestoneIds = Set(h.coordinator.aggregate?.steps.map(\.milestoneId) ?? [])
            try require(milestoneIds.count == 1, "generated future milestone steps")
        }

        await run("Today idempotency") {
            let h = try harness(scenarioId: "happy-path", caseId: "today", root: root, resources: resources)
            await advanceToSteps(h, prefix: "today", stageId: "stage-2")
            await addToday(h, id: "today-first")
            await addToday(h, id: "today-second")
            try require(h.coordinator.aggregate?.todayActionLinks.count == 1, "duplicate Today link")
            let linkedSteps = await h.today.recorded()
            try require(linkedSteps.count == 1, "duplicate TaskItem")
        }

        await run("minimum transition") {
            let h = try harness(scenarioId: "happy-path", caseId: "clock", root: root, resources: resources)
            await advanceToQuest(h, prefix: "clock", stageId: "stage-2")
            let waits = await h.waits.recorded()
            try require(waits.contains(3000), "missing 3 second wait")
        }

        await run("offline dependencies") {
            let h = try harness(scenarioId: "happy-path", caseId: "offline", root: root, resources: resources)
            await submit(h, id: "offline-submit")
            let networkCalls = await h.adapter.recordedNetworkCallCount()
            try require(networkCalls == 0, "network call recorded")
        }

        let output: [String: Any] = ["failures": failures.sorted(), "passed": passed]
        let data = try JSONSerialization.data(withJSONObject: output, options: [.sortedKeys])
        print(String(decoding: data, as: UTF8.self))
        if !failures.isEmpty { exit(1) }
    }
}
