import Combine
import Foundation

@MainActor
final class PlanningExistingFlowBridge: ObservableObject {
    private let coordinator: PlanningCoordinator
    private let governanceAudit: any GovernanceAuditRecording
    private var coordinatorObservation: AnyCancellable?
    private var activeTask: Task<Void, Never>?

    var viewState: PlanningMockFlowViewState { coordinator.viewState }

    init(
        coordinator: PlanningCoordinator,
        governanceAudit: any GovernanceAuditRecording = GovernanceAuditComposition.live
    ) {
        self.coordinator = coordinator
        self.governanceAudit = governanceAudit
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
            guard let self,
                  await recordGovernanceEvent(for: command) else { return }
            await coordinator.send(command)
        }
    }

    private func recordGovernanceEvent(for command: PlanningMockFlowCommand) async -> Bool {
        switch command.type {
        case .confirmGoalUnderstanding, .selectStage, .answerPositionFollowUp,
             .enterCurrentQuest, .openMilestone, .addStepToToday:
            break
        case .submitGoal, .reinterpretGoal, .retryActiveRequest, .navigateBack, .resume:
            return true
        }
        do {
            _ = try await governanceAudit.record(GovernanceAuditDraft(
                eventId: UUID().uuidString,
                eventType: .humanDecision,
                occurredAt: command.occurredAt,
                actorType: .human,
                actorReference: "planning-user",
                sessionId: "planning-existing-flow",
                requestId: command.commandId,
                correlationId: command.goalId ?? command.commandId,
                causationId: command.commandId,
                inputVersion: command.expectedAggregateVersion,
                outputVersion: nil,
                resultStatus: .accepted,
                reasonCode: "human_decision_recorded",
                source: "planning_existing_flow_bridge",
                metadata: ["operation": command.type.rawValue]
            ))
            return true
        } catch {
            return false
        }
    }
}
