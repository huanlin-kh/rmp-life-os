import SwiftUI

@MainActor
struct PlanningMockFlowContainer: View {
    private let entrySession: PlanningApplicationSession
    @StateObject private var existingFlow: PlanningExistingFlowBridge
    @State private var entryAuthorization: PlanningEntryAuthorizationResult?
    @State private var didFinish = false

    let onTodayActionConfirmed: () -> Void

    init(onTodayActionConfirmed: @escaping () -> Void) {
        let runtime = PlanningApplicationComposition.makeDefaultRuntime()
        entrySession = runtime.entrySession
        _existingFlow = StateObject(wrappedValue: runtime.existingFlow)
        self.onTodayActionConfirmed = onTodayActionConfirmed
    }

    var body: some View {
        ZStack {
            switch existingFlow.viewState.presentation {
            case let .goalInput(presentation):
                PlanningMockGoalInputPage(presentation: presentation) { goal, deadline, context in
                    Task { @MainActor in
                        let requestID = "entry:\(UUID().uuidString)"
                        let result = await entrySession.authorizeStartPlanning(requestId: requestID)
                        entryAuthorization = result
                        guard case .authorized = result else { return }
                        existingFlow.submitGoal(goal: goal, deadline: deadline, optionalContext: context)
                    }
                }
            case let .goalUnderstanding(presentation):
                PlanningMockGoalUnderstandingPage(
                    presentation: presentation,
                    onConfirm: { existingFlow.confirmGoalUnderstanding() },
                    onReinterpret: { existingFlow.reinterpretGoal() }
                )
            case let .stageSelection(presentation):
                PlanningMockStageSelectionPage(presentation: presentation) { stageID in
                    existingFlow.selectStage(stageID)
                }
            case let .positionFollowUp(presentation):
                PlanningMockPositionFollowUpPage(presentation: presentation) { questionID, optionID in
                    existingFlow.answerPositionFollowUp(questionID: questionID, optionID: optionID)
                }
            case let .questGeneration(presentation):
                PlanningMockQuestGenerationPage(presentation: presentation)
            case let .currentQuest(presentation):
                PlanningMockCurrentQuestPage(presentation: presentation) { questID in
                    existingFlow.enterCurrentQuest(questID)
                }
            case let .milestones(presentation):
                PlanningMockMilestonesPage(presentation: presentation) { milestoneID in
                    existingFlow.openMilestone(milestoneID)
                }
            case let .steps(presentation):
                PlanningMockStepsPage(presentation: presentation) { stepID in
                    existingFlow.addStepToToday(stepID)
                }
            case let .todayAction(presentation):
                PlanningMockTodayActionPage(presentation: presentation) {
                    finishIfNeeded()
                }
            }

            PlanningMockStatusOverlay(
                status: existingFlow.viewState.status,
                error: existingFlow.viewState.error,
                onRetry: { existingFlow.retryActiveRequest() }
            )
        }
        .task {
            let requestID = "resume-entry:\(UUID().uuidString)"
            let result = await entrySession.authorizeStartPlanning(requestId: requestID)
            entryAuthorization = result
            guard case .authorized = result else { return }
            await existingFlow.resumeLatest()
        }
        .onChange(of: existingFlow.viewState.route) { _, route in
            if route == .todayAction { finishIfNeeded() }
        }
    }

    private func finishIfNeeded() {
        guard !didFinish else { return }
        didFinish = true
        onTodayActionConfirmed()
    }
}
