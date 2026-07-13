import Foundation

@main
enum ResultClarificationV4UltimateArchitectureTests {
    static func main() {
        assertIntentLayering()
        assertResultLibraryIsStateOnly()
        assertDomainCandidateLock()
        assertMethodTurnsIntoResultQuestion()
        assertConvergenceRequiresResultLayer()
        assertGoalSwitchMenuIsIsolated()

        print("PASS result clarification v4 ultimate architecture")
    }

    private static func assertIntentLayering() {
        assertLayer("我想成功", .vision)
        assertLayer("我想改变命运", .vision)
        assertLayer("我想创业", .method)
        assertLayer("我想做自媒体", .method)
        assertLayer("我想学习编程", .method)
        assertLayer("我想获得副业收入", .result)
        assertLayer("我想减重10kg", .result)
        assertLayer("我想获得Offer", .result)
        assertLayer("我想脱单", .result)
    }

    private static func assertResultLibraryIsStateOnly() {
        let forbiddenExact = ["创业", "做自媒体", "学习", "健身", "自由"]
        for result in ResultClarificationResultLibraryV1.allResults {
            let rejection = ResultClarificationPrimaryDomainLibrary.candidateRejectionReason(result.text)
            precondition(
                rejection == nil,
                "V1 标准结果必须通过候选校验，got \(result.text) reason: \(rejection ?? "")"
            )
            for marker in forbiddenExact {
                precondition(
                    result.text != marker,
                    "结果库禁止精确输出 \(marker)，got \(result.text)"
                )
            }
        }
    }

    private static func assertDomainCandidateLock() {
        let wealth = ResultClarificationPrimaryDomainLibrary.plan(userInput: "我想赚钱")
        precondition(wealth?.domain.id == "wealth_income", "赚钱应锁定财富领域")
        precondition(wealth?.options.contains("获得副业收入") == true, "财富候选应主动给结果选项")
        precondition(wealth?.options.contains(where: { $0.contains("减重") || $0.contains("皮肤") }) == false,
                     "财富领域禁止串入形象/健康候选")

        let appearance = ResultClarificationPrimaryDomainLibrary.plan(userInput: "我想变美")
        precondition(appearance?.domain.id == "appearance", "变美应锁定形象领域")
        precondition(appearance?.options.contains("改善皮肤状态") == true, "形象领域应包含改善皮肤状态")
        precondition(appearance?.options.contains(where: { $0.contains("副业") || $0.contains("月收入") }) == false,
                     "形象领域禁止串入财富候选")
    }

    private static func assertMethodTurnsIntoResultQuestion() {
        guard let plan = ResultClarificationPrimaryDomainLibrary.plan(userInput: "我想创业") else {
            preconditionFailure("手段输入应生成结果候选")
        }
        precondition(plan.intentLayer == .method, "创业必须识别为 METHOD")
        precondition(plan.questionLead.contains("获得哪种结果"), "METHOD 应转成结果问题：\(plan.questionLead)")
        precondition(plan.options.contains("获得第一位付费用户") || plan.options.contains("获得第一个可上线产品"),
                     "创业候选应是 V1 可验证结果：\(plan.options)")
    }

    private static func assertConvergenceRequiresResultLayer() {
        for input in ["成功", "赚钱", "创业", "找到方向", "自由", "变优秀"] {
            precondition(
                ResultClarificationPrimaryDomainLibrary.classifyIntent(input) != .result,
                "\(input) 不应进入 RESULT 层"
            )
            precondition(!GoalClarificationStopGate.passesResultSentenceGate(currentNode: input),
                         "\(input) 不准收敛")
        }

        for input in ["获得副业收入", "减重10kg", "获得Offer", "脱单", "获得100用户"] {
            precondition(ResultClarificationPrimaryDomainLibrary.classifyIntent(input) == .result,
                         "\(input) 应进入 RESULT 层")
            precondition(GoalClarificationStopGate.passesResultSentenceGate(currentNode: input),
                         "\(input) 应可收敛")
        }
    }

    private static func assertGoalSwitchMenuIsIsolated() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱",
            initialWish: "我想赚钱"
        )
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "我想赚钱",
            priorLocal: first.localState
        )
        let switchPrompt = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想赚钱",
            priorLocal: second.localState
        )
        precondition(switchPrompt.localState.pendingGoalSwitch, "新目标必须进入切换确认态")
        precondition(switchPrompt.localState.pendingOptions == ["继续当前目标", "切换目标", "新建目标"],
                     "切换菜单必须是 A/B/C 三项隔离：\(switchPrompt.localState.pendingOptions)")
        precondition(!switchPrompt.localState.pendingOptions.contains("改善皮肤状态")
            && !switchPrompt.localState.pendingOptions.contains("获得副业收入"),
                     "切换确认前禁止展示旧/新领域结果候选")
    }

    private static func assertLayer(
        _ input: String,
        _ expected: ResultClarificationPrimaryDomainLibrary.IntentLayer
    ) {
        let actual = ResultClarificationPrimaryDomainLibrary.classifyIntent(input)
        precondition(actual == expected, "\(input) expected \(expected), got \(actual)")
    }
}
