import Combine
import Foundation

@MainActor
final class PlanningExistingFlowBridge: ObservableObject {
    private let coordinator: PlanningCoordinator
    private var coordinatorObservation: AnyCancellable?
    private var activeTask: Task<Void, Never>?

    var viewState: PlanningMockFlowViewState { coordinator.viewState }

    init(coordinator: PlanningCoordinator) {
        self.coordinator = coordinator
        coordinatorObservation = coordinator.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    func resumeLatest() async {
        _ = await coordinator.resumeLatest()
    }

    func submitGoal(goal: String, deadline: String, optionalContext: String?) {
        send(
            .submitGoal,
            goalId: nil,
            payload: .object([
                "goal": .string(goal),
                "deadline": .string(deadline),
                "optionalContext": optionalContext.map(PlanningJSONValue.string) ?? .null,
            ])
        )
    }

    func confirmGoalUnderstanding() {
        send(.confirmGoalUnderstanding, payload: .object([:]))
    }

    func reinterpretGoal() {
        send(.reinterpretGoal, payload: .object([:]))
    }

    func selectStage(_ stageID: String?) {
        send(
            .selectStage,
            payload: .object(["stageId": stageID.map(PlanningJSONValue.string) ?? .null])
        )
    }

    func answerPositionFollowUp(questionID: String, optionID: String) {
        send(
            .answerPositionFollowUp,
            payload: .object([
                "questionId": .string(questionID),
                "optionId": .string(optionID),
            ])
        )
    }

    func enterCurrentQuest(_ questID: String) {
        send(.enterCurrentQuest, payload: .object(["questId": .string(questID)]))
    }

    func openMilestone(_ milestoneID: String) {
        send(.openMilestone, payload: .object(["milestoneId": .string(milestoneID)]))
    }

    func addStepToToday(_ stepID: String) {
        send(.addStepToToday, payload: .object(["stepId": .string(stepID)]))
    }

    func retryActiveRequest() {
        send(.retryActiveRequest, payload: .object([:]))
    }

    private func send(
        _ type: PlanningMockFlowCommandType,
        goalId: String? = nil,
        payload: PlanningJSONValue
    ) {
        activeTask?.cancel()
        let command = PlanningMockFlowCommand(
            schemaVersion: "1.0.0",
            commandId: "application:\(UUID().uuidString)",
            goalId: goalId ?? coordinator.aggregate?.id,
            expectedAggregateVersion: coordinator.aggregate?.aggregateVersion,
            occurredAt: ISO8601DateFormatter().string(from: Date()),
            type: type,
            payload: payload
        )
        activeTask = Task { [weak self] in
            await self?.coordinator.send(command)
        }
    }
}
