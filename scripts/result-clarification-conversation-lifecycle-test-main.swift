import Foundation

@main
enum ResultClarificationConversationLifecycleTests {
    static func main() {
        let root = URL(
            fileURLWithPath: ProcessInfo.processInfo.environment["RC_TEST_ROOT"]
                ?? FileManager.default.currentDirectoryPath
        )
        ResultClarificationCaseLibrary.configureDataDirectory(
            root.appendingPathComponent("mylifeos/mylifeos/Data")
        )

        assertConfirmedResultClosesOldSessionBeforeNextGoal()

        print("PASS result clarification conversation lifecycle")
    }

    private static func assertConfirmedResultClosesOldSessionBeforeNextGoal() {
        var turn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚到1000万",
            initialWish: "我想赚到1000万"
        )

        if !turn.canProceedToValidation {
            turn = ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: "A",
                initialWish: "我想赚到1000万",
                priorLocal: turn.localState
            )
        }
        precondition(
            turn.canProceedToValidation,
            "结果确认后应进入验证目标：stage=\(turn.localState.currentStage), reply=\(turn.reply)"
        )
        let closedSessionId = turn.localState.goalSession.goalId

        let newWealthSession = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱但不知道做什么好",
            initialWish: "我想赚到1000万",
            priorLocal: turn.localState
        )
        precondition(
            newWealthSession.localState.goalSession.goalId != closedSessionId,
            "验证移交后的新输入必须创建新 Session"
        )
        precondition(
            newWealthSession.localState.currentStage == "clarify",
            "验证移交后下一句应开启新的结果澄清会话，而不是停在旧确认态：stage=\(newWealthSession.localState.currentStage), reply=\(newWealthSession.reply)"
        )
        precondition(
            !newWealthSession.localState.currentNode.contains("1000万")
                && !newWealthSession.reply.contains("1000万"),
            "新会话不得携带旧结果 1000万：node=\(newWealthSession.localState.currentNode), reply=\(newWealthSession.reply)"
        )

        let beautySwitchPrompt = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想赚钱但不知道做什么好",
            priorLocal: newWealthSession.localState
        )
        let beautyTurn = beautySwitchPrompt.localState.pendingGoalSwitch
            ? ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: "B",
                initialWish: "我想赚钱但不知道做什么好",
                priorLocal: beautySwitchPrompt.localState
            )
            : beautySwitchPrompt
        precondition(
            beautyTurn.localState.goalSession.goalId != closedSessionId,
            "变美必须处在新会话，不能复活旧财富 Session"
        )
        precondition(
            beautyTurn.localState.lockedDomainId == "appearance"
                || beautyTurn.localState.currentNode.contains("变美")
                || beautyTurn.reply.contains("变美"),
            "切到变美后应进入形象提升新会话：domain=\(beautyTurn.localState.lockedDomainId), reply=\(beautyTurn.reply)"
        )

        let refinedBeauty = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变好看",
            initialWish: "我想变美",
            priorLocal: beautyTurn.localState
        )
        let beautyCorpus = "\(refinedBeauty.reply)\n\(refinedBeauty.localState.currentNode)\n\(refinedBeauty.localState.pendingOptions.joined(separator: " "))"
        precondition(
            !beautyCorpus.contains("1000万"),
            "变好看轮不得回流旧财富结果：\(beautyCorpus)"
        )
        precondition(
            refinedBeauty.localState.lockedDomainId == "appearance"
                || beautyCorpus.contains("变美")
                || beautyCorpus.contains("好看")
                || beautyCorpus.contains("形象"),
            "变好看应继续形象提升会话，不得回到财富澄清：domain=\(refinedBeauty.localState.lockedDomainId), \(beautyCorpus)"
        )
    }
}
