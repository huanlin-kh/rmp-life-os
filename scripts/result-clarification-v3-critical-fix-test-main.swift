import Foundation

@main
enum ResultClarificationV3CriticalFixTests {
    static func main() {
        assertSynthesis(
            original: "我想成功",
            path: ["成功", "实现某个具体目标"],
            expected: "待澄清的具体目标方向"
        )
        assertSynthesis(
            original: "我想发财",
            path: ["发财", "被动收入覆盖生活费"],
            expected: "获得足以覆盖生活费的被动收入"
        )
        assertSynthesis(
            original: "我想做自媒体",
            path: ["做自媒体", "获得收入"],
            expected: "通过自媒体获得收入"
        )
        assertSynthesis(
            original: "我想做自媒体",
            path: ["做自媒体", "获得收入", "副业收入"],
            expected: "通过自媒体获得副业收入"
        )
        assertSynthesis(
            original: "我想成为健身教练",
            path: ["成为健身教练", "私教接单教练"],
            expected: "成为可接单的私教健身教练"
        )
        assertSynthesis(
            original: "我想结婚但没有对象",
            path: ["结婚但没有对象", "找到长期伴侣"],
            expected: "找到长期伴侣并建立稳定关系"
        )
        assertSynthesis(
            original: "我想赚钱但不知道做什么",
            path: ["赚钱但不知道做什么", "找到赚钱方向"],
            expected: "待澄清的收入结果"
        )

        assertNoLifeDirectionLoopAfterSelection()
        assertStartupConfirmAdvancesToChannelBreakdown()
        assertRepeatedSelectionsDoNotReturnGenericLifeDirectionMenus()

        print("result clarification v3 critical fix assertions passed")
    }

    private static func assertRepeatedSelectionsDoNotReturnGenericLifeDirectionMenus() {
        var outcome = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想变美"
        )
        var seenOptionSets = Set([optionSignature(outcome.localState.pendingOptions)])

        for _ in 0..<3 {
            outcome = ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: "a",
                initialWish: "我想变美",
                priorLocal: outcome.localState
            )
            let signature = optionSignature(outcome.localState.pendingOptions)
            if !signature.isEmpty {
                precondition(
                    !seenOptionSets.contains(signature),
                    "连续选择后禁止重复同一组选项，reply=\(outcome.reply), options=\(outcome.localState.pendingOptions)"
                )
                seenOptionSets.insert(signature)
            }
        }

        let reply = outcome.reply.trimmingCharacters(in: .whitespacesAndNewlines)
        let joinedOptions = outcome.localState.pendingOptions.joined(separator: " ")
        precondition(
            !reply.contains("确定3个优先目标")
                && !reply.contains("完成价值观排序")
                && !reply.contains("确定职业结果")
                && !reply.contains("确定生活结果")
                && !joinedOptions.contains("确定3个优先目标")
                && !joinedOptions.contains("完成价值观排序")
                && !joinedOptions.contains("确定职业结果")
                && !joinedOptions.contains("确定生活结果"),
            "连续选择后禁止回退/重复通用人生方向候选，reply=\(reply), options=\(outcome.localState.pendingOptions)"
        )
    }

    private static func optionSignature(_ options: [String]) -> String {
        options.prefix(4)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "|")
    }

    private static func assertStartupConfirmAdvancesToChannelBreakdown() {
        var prior = ResultClarificationLocalEngine.State()
        prior.subtitle = "我想创业但是不知道做什么好"
        prior.pendingOptions = ["是", "调整"]
        prior.currentNode = "月营收达到1万元"
        prior.draftGoal = "月营收达到1万元"
        prior.currentStage = "confirm"
        prior.selectedPath = ["我想创业但是不知道做什么好", "月营收达到1万元"]
        prior.currentCategory = "事业"

        let outcome = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "是",
            initialWish: "我想创业但是不知道做什么好",
            priorLocal: prior
        )
        let reply = outcome.reply.trimmingCharacters(in: .whitespacesAndNewlines)
        precondition(!reply.isEmpty, "confirm yes should produce channel breakdown reply")
        precondition(
            reply.contains("通过") && reply.contains("实现"),
            "reply should ask implementation channel, got: \(reply)"
        )
        precondition(
            !reply.contains("确定长期结果"),
            "reply must not fall back to life_direction menu"
        )
        precondition(
            outcome.localState.pendingOptions.contains(where: { $0.contains("通过") }),
            "pending options should contain channel choices"
        )
        precondition(!outcome.canProceedToValidation, "should continue clarifying channel before validation")
    }

    private static func assertNoLifeDirectionLoopAfterSelection() {
        var prior = ResultClarificationLocalEngine.State()
        prior.subtitle = "减肥"
        prior.pendingOptions = ["确定长期结果", "做出重要选择", "完成转型结果"]
        prior.currentNode = "减肥"
        prior.currentStage = "clarify"
        prior.selectedPath = ["减肥"]
        prior.draftGoal = "减肥"
        prior.currentCategory = "减肥"

        let outcome = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "a",
            initialWish: "减肥",
            priorLocal: prior
        )
        let reply = outcome.reply.trimmingCharacters(in: .whitespacesAndNewlines)
        precondition(!reply.isEmpty, "letter selection should produce a reply")
        precondition(
            !ResultClarificationGlobalRules.optionsRepeatPrior(
                outcome.localState.pendingOptions,
                prior: prior.pendingOptions
            ),
            "life_direction menu must advance after A selection, got options: \(outcome.localState.pendingOptions)"
        )
        precondition(
            !reply.contains("A 确定长期结果"),
            "reply must not repeat life_direction menu after selection"
        )
    }

    private static func assertSynthesis(
        original: String,
        path: [String],
        expected: String
    ) {
        let actual = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: original,
            confirmedPath: path
        )
        precondition(
            actual == expected,
            "\(original) + \(path) expected \(expected), got \(actual)"
        )
    }
}
