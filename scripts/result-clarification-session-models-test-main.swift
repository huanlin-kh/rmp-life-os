import Foundation

@main
enum ResultClarificationSessionModelsTests {
    static func main() {
        testFreshSession()
        testConvergedInvariant()
        testGoalSwitchOverlayInvariant()
        testAbandonWarningOverlay()
        testAwaitingFreeInputOverlay()
        testCandidateDomainMismatch()
        testSwitchImmunity()
        testAllDomainsCount()
        print("PASS result clarification session models")
    }

    private static func testFreshSession() {
        let state = GoalSessionState.fresh(input: "我想赚钱")
        precondition(state.currentGoalText == "我想赚钱")
        precondition(state.stage == .classifyingDomain)
        precondition(state.currentDomain == nil)
        precondition(state.currentResult == nil)
        precondition(state.overlay == nil)
        precondition(state.revision == 0)
        precondition(state.switchImmunityRevision == nil)
        precondition(state.validateInvariants().isEmpty)
    }

    private static func testConvergedInvariant() {
        var invalid = GoalSessionState.fresh(input: "我想赚钱")
        invalid.stage = .converged
        precondition(invalid.validateInvariants() == [.convergedWithoutResult])

        invalid.currentResult = "获得第一笔副业收入"
        precondition(invalid.validateInvariants().isEmpty)
    }

    private static func testGoalSwitchOverlayInvariant() {
        var pendingStage = GoalSessionState.fresh(input: "我想赚钱")
        pendingStage.stage = .goalSwitchPending
        precondition(pendingStage.validateInvariants() == [.pendingStageWithoutOverlay])

        var withOverlay = GoalSessionState.fresh(input: "我想赚钱")
        withOverlay.stage = .exploring
        withOverlay.overlay = .goalSwitchPending(
            PendingGoalSwitch.make(pendingNewGoal: "我想财富自由", preservedStage: .exploring)
        )
        precondition(withOverlay.validateInvariants() == [.overlayGoalSwitchWithoutPendingStage])

        withOverlay.stage = .goalSwitchPending
        precondition(withOverlay.validateInvariants().isEmpty)
    }

    private static func testAbandonWarningOverlay() {
        var state = GoalSessionState.fresh(input: "我想考教师资格证")
        state.stage = .exploring
        state.roundCount = 1
        state.overlay = .abandonWarning(
            PendingGoalSwitch.make(
                pendingNewGoal: "我想家庭和睦",
                preservedStage: .exploring
            )
        )
        precondition(state.validateInvariants().isEmpty)

        state.stage = .converged
        state.currentResult = "通过教师资格证考试"
        precondition(state.validateInvariants() == [.abandonWarningAtInvalidStage])
    }

    private static func testAwaitingFreeInputOverlay() {
        var state = GoalSessionState.fresh(input: "家庭和睦")
        state.stage = .choosingResult
        state.overlay = .awaitingFreeInput(
            prompt: "请直接用一句话描述：你真正想达成的具体结果是…"
        )
        precondition(state.validateInvariants().isEmpty)
        precondition(state.overlay?.isAwaitingFreeInput == true)

        state.stage = .converged
        state.currentResult = "建立和睦家庭关系"
        precondition(state.validateInvariants() == [.freeInputAtTerminalStage])
    }

    private static func testCandidateDomainMismatch() {
        var state = GoalSessionState.fresh(input: "我想变美")
        state.currentDomain = .appearance
        state.stage = .choosingResult
        state.candidates = [
            ResultCandidate(
                id: ResultCandidateID(rawValue: "appearance.skin"),
                domain: .appearance,
                text: "改善皮肤",
                completionKind: .status
            ),
            ResultCandidate(
                id: ResultCandidateID(rawValue: "wealth_income.side"),
                domain: .wealthIncome,
                text: "获得副业收入",
                completionKind: .amount
            ),
        ]
        precondition(state.validateInvariants() == [.candidateDomainMismatch])
    }

    private static func testSwitchImmunity() {
        var state = GoalSessionState.fresh(input: "家庭和睦")
        state.switchImmunityRevision = 3
        state.revision = 2
        precondition(state.hasSwitchImmunity)

        state.revision = 3
        precondition(state.hasSwitchImmunity)

        state.revision = 4
        precondition(!state.hasSwitchImmunity)

        state.switchImmunityRevision = 99
        precondition(state.validateInvariants() == [.switchImmunityRevisionOutOfRange])
    }

    private static func testAllDomainsCount() {
        precondition(ResultDomain.allCases.count == 21)
        precondition(ResultDomain.marriageFamily.rawValue == "marriage_family")
        precondition(ResultDomain.examCertification.rawValue == "exam_certification")
    }
}
