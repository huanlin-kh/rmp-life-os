import SwiftUI

@MainActor
struct PlanningMockFlowContainer: View {
    @StateObject private var coordinator: PlanningCoordinator
    @State private var didFinish = false
    private let resumeLatestOnAppear: Bool

    let onTodayActionConfirmed: () -> Void

    init(onTodayActionConfirmed: @escaping () -> Void) {
        self.resumeLatestOnAppear = true
        _coordinator = StateObject(wrappedValue: PlanningCoordinator.makeDefaultMockFlow())
        self.onTodayActionConfirmed = onTodayActionConfirmed
    }

    init(coordinator: PlanningCoordinator, resumeLatestOnAppear: Bool = true, onTodayActionConfirmed: @escaping () -> Void) {
        self.resumeLatestOnAppear = resumeLatestOnAppear
        _coordinator = StateObject(wrappedValue: coordinator)
        self.onTodayActionConfirmed = onTodayActionConfirmed
    }

    var body: some View {
        ZStack {
            switch coordinator.viewState.presentation {
            case let .goalInput(presentation):
                PlanningMockGoalInputPage(presentation: presentation) { goal, deadline, context in
                    send(.submitGoal, goalId: nil, payload: .object([
                        "goal": .string(goal),
                        "deadline": .string(deadline),
                        "optionalContext": context.map(PlanningJSONValue.string) ?? .null,
                    ]))
                }
            case let .goalUnderstanding(presentation):
                PlanningMockGoalUnderstandingPage(
                    presentation: presentation,
                    onConfirm: { send(.confirmGoalUnderstanding, payload: .object([:])) },
                    onReinterpret: { send(.reinterpretGoal, payload: .object([:])) }
                )
            case let .stageSelection(presentation):
                PlanningMockStageSelectionPage(presentation: presentation) { stageId in
                    send(.selectStage, payload: .object([
                        "stageId": stageId.map(PlanningJSONValue.string) ?? .null,
                    ]))
                }
            case let .positionFollowUp(presentation):
                PlanningMockPositionFollowUpPage(presentation: presentation) { questionId, optionId in
                    send(.answerPositionFollowUp, payload: .object([
                        "questionId": .string(questionId), "optionId": .string(optionId),
                    ]))
                }
            case let .questGeneration(presentation):
                PlanningMockQuestGenerationPage(presentation: presentation)
            case let .currentQuest(presentation):
                PlanningMockCurrentQuestPage(presentation: presentation) { questId in
                    send(.enterCurrentQuest, payload: .object(["questId": .string(questId)]))
                }
            case let .milestones(presentation):
                PlanningMockMilestonesPage(presentation: presentation) { milestoneId in
                    send(.openMilestone, payload: .object(["milestoneId": .string(milestoneId)]))
                }
            case let .steps(presentation):
                PlanningMockStepsPage(presentation: presentation) { stepId in
                    send(.addStepToToday, payload: .object(["stepId": .string(stepId)]))
                }
            case let .todayAction(presentation):
                PlanningMockTodayActionPage(presentation: presentation) {
                    finishIfNeeded()
                }
            }

            PlanningMockStatusOverlay(
                status: coordinator.viewState.status,
                error: coordinator.viewState.error,
                onRetry: { send(.retryActiveRequest, payload: .object([:])) }
            )
        }
        .task {
            guard resumeLatestOnAppear else { return }
            await coordinator.resumeLatest()
        }
        .onChange(of: coordinator.viewState.route) { _, route in
            if route == .todayAction { finishIfNeeded() }
        }
    }

    private func send(
        _ type: PlanningMockFlowCommandType,
        goalId: String? = nil,
        payload: PlanningJSONValue
    ) {
        let command = PlanningMockFlowCommand(
            schemaVersion: "1.0.0",
            commandId: "ui:\(UUID().uuidString)",
            goalId: goalId ?? coordinator.aggregate?.id,
            expectedAggregateVersion: coordinator.aggregate?.aggregateVersion,
            occurredAt: ISO8601DateFormatter().string(from: Date()),
            type: type,
            payload: payload
        )
        Task { await coordinator.send(command) }
    }

    private func finishIfNeeded() {
        guard !didFinish else { return }
        didFinish = true
        onTodayActionConfirmed()
    }
}
