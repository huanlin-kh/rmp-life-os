import Foundation

@main
enum ResultClarificationSessionFacadeTests {
    static func main() {
        testBeautyUnknownDirection()
        testMoneyExcludesWeakCandidates()
        testWeightLossConcreteMetrics()
        testWealthSwitchFromActiveResult()
        testFamilyHarmonyFreeInputNoLoop()
        print("PASS result clarification session facade")
    }

    private static func testBeautyUnknownDirection() {
        let facade = ResultClarificationSessionFacade(initialInput: "")
        let turn = facade.submit("我想变美但是不知道做什么")
        precondition(turn.state.currentDomain == .appearance)
        precondition(turn.candidates.allSatisfy { $0.domain == .appearance })
        precondition(!turn.candidates.isEmpty)
    }

    private static func testMoneyExcludesWeakCandidates() {
        let facade = ResultClarificationSessionFacade(initialInput: "")
        let turn = facade.submit("我想赚钱但是不知道做什么")
        let texts = turn.candidates.map(\.text)
        precondition(!texts.contains("找到赚钱方向"))
        precondition(!texts.contains("获得收入"))
    }

    private static func testWeightLossConcreteMetrics() {
        let facade = ResultClarificationSessionFacade(initialInput: "")
        let turn = facade.submit("我想减肥但是坚持不下来")
        let texts = turn.candidates.map(\.text)
        precondition(texts.contains("减重10斤"))
        precondition(!texts.contains("达到目标体重"))
    }

    private static func testWealthSwitchFromActiveResult() {
        var state = GoalSessionState.fresh(input: "减重10斤")
        state.currentDomain = .healthManagement
        state.currentResult = "减重10斤"
        state.stage = .confirmingResult
        state.roundCount = 2

        let facade = ResultClarificationSessionFacade(
            initialInput: "减重10斤",
            state: state
        )

        let pending = facade.submit("我想赚钱")
        precondition(pending.state.overlay?.isGoalSwitchPending == true)

        let updated = facade.submit("我想财富自由")
        if case .goalSwitchPending(let p) = updated.state.overlay {
            precondition(p.pendingNewGoal == "我想财富自由")
            precondition(p.updateCount == 2)
        } else {
            preconditionFailure("expected pending overlay")
        }

        let switched = facade.chooseSwitch(.discardAndSwitch)
        precondition(switched.state.currentGoalText == "我想财富自由")
        precondition(switched.state.overlay == nil)
        precondition(switched.state.hasSwitchImmunity)
    }

    private static func testFamilyHarmonyFreeInputNoLoop() {
        let facade = ResultClarificationSessionFacade(initialInput: "家庭和睦")
        facade.submit("家庭和睦")
        facade.enterFreeInput()
        let turn = facade.submit("想家庭合睦")
        precondition(turn.state.overlay == nil)
        precondition(turn.state.overlay?.isGoalSwitchPending != true)
        precondition(!turn.reply.contains("切换目标"))
    }
}
