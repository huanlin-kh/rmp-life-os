import Foundation

@main
enum ResultClarificationSessionReducerTests {
    static func main() {
        testWealthSwitchFlow()
        testFamilyHarmonyFreeInputLoop()
        testAbandonWarningOnIncompleteClarification()
        testDirectSwitchPhrases()
        print("PASS result clarification session reducer")
    }

    private static func wealthCandidates() -> [ResultCandidate] {
        [
            ResultCandidate(
                id: ResultCandidateID(rawValue: "wealth.side"),
                domain: .wealthIncome,
                text: "获得副业收入",
                completionKind: .amount
            ),
            ResultCandidate(
                id: ResultCandidateID(rawValue: "wealth.monthly"),
                domain: .wealthIncome,
                text: "月收入达到1万元",
                completionKind: .amount
            ),
        ]
    }

    private static func testWealthSwitchFlow() {
        let reducer = ResultClarificationSessionReducer()
        var state = GoalSessionState.fresh(input: "我想获得副业收入")
        state.currentDomain = .wealthIncome
        state.stage = .choosingResult
        state.candidates = wealthCandidates()
        state.roundCount = 1

        let detected = reducer.reduce(state, .userSubmitted("我想摆脱负债"))
        precondition(detected.state.overlay?.isGoalSwitchPending == true)
        if case .goalSwitchPending(let pending) = detected.state.overlay {
            precondition(pending.pendingNewGoal == "我想摆脱负债")
        } else {
            preconditionFailure("expected goalSwitchPending overlay")
        }

        let updated = reducer.reduce(detected.state, .userSubmitted("我想财富自由"))
        if case .goalSwitchPending(let pending) = updated.state.overlay {
            precondition(pending.pendingNewGoal == "我想财富自由")
            precondition(pending.updateCount == 2)
        } else {
            preconditionFailure("expected updated pending overlay")
        }

        let continued = reducer.reduce(updated.state, .switchChoice(.continueCurrent))
        precondition(continued.state.stage == .choosingResult)
        precondition(continued.state.overlay == nil)
        precondition(continued.state.candidates == state.candidates)

        let switched = reducer.reduce(updated.state, .switchChoice(.discardAndSwitch))
        precondition(switched.state.goalId != state.goalId)
        precondition(switched.state.currentGoalText == "我想财富自由")
        precondition(switched.state.stage == .choosingResult)
        precondition(switched.state.overlay == nil)
        precondition(switched.state.hasSwitchImmunity)
    }

    private static func testFamilyHarmonyFreeInputLoop() {
        let reducer = ResultClarificationSessionReducer()
        var state = GoalSessionState.fresh(input: "家庭和睦")
        state.currentGoalText = "家庭和睦"
        state.currentDomain = .marriageFamily
        state.stage = .choosingResult
        state.roundCount = 1
        state.overlay = .awaitingFreeInput(
            prompt: "请直接用一句话描述：你真正想达成的具体结果是…"
        )

        let turn = reducer.reduce(state, .userSubmitted("想家庭合睦"))
        precondition(turn.state.overlay == nil, "free input must clear overlay")
        precondition(turn.state.stage != .goalSwitchPending)
        precondition(turn.state.overlay?.isGoalSwitchPending != true)
        if let output = turn.output {
            precondition(output != .confirmGoalSwitch(currentGoal: "", pendingGoal: "", updated: false))
        }
        precondition(turn.state.hasSwitchImmunity)
    }

    private static func testAbandonWarningOnIncompleteClarification() {
        let reducer = ResultClarificationSessionReducer()
        var state = GoalSessionState.fresh(input: "我想考过教师资格证")
        state.currentDomain = .examCertification
        state.stage = .exploring
        state.roundCount = 1

        let turn = reducer.reduce(state, .userSubmitted("我想家庭和睦"))
        precondition(turn.state.overlay?.isAbandonWarning == true)
        precondition(turn.output == .confirmAbandonWarning(
            currentGoal: "我想考过教师资格证",
            pendingGoal: "我想家庭和睦"
        ))
    }

    private static func testDirectSwitchPhrases() {
        let reducer = ResultClarificationSessionReducer()
        var state = GoalSessionState.fresh(input: "我想赚钱")
        state.currentDomain = .wealthIncome
        state.stage = .choosingResult
        state.roundCount = 1
        state.overlay = .goalSwitchPending(
            PendingGoalSwitch.make(
                pendingNewGoal: "我想财富自由",
                preservedStage: .choosingResult
            )
        )
        state.stage = .goalSwitchPending

        for phrase in ["换成这个", "改成这个", "就这个", "不要原来的", "直接切换"] {
            let turn = reducer.reduce(state, .userSubmitted(phrase))
            precondition(turn.state.currentGoalText == "我想财富自由", "phrase=\(phrase)")
            precondition(turn.state.overlay == nil, "phrase=\(phrase)")
        }
    }
}
