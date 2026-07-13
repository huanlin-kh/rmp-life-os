import Foundation

@main
enum DecisionTypeEngineTests {
    static func main() {
        assertType("成功", .clarify)
        assertType("做自媒体", .purpose)
        assertType("学英语", .purpose)
        assertType("考公", .split)
        assertType("我想创业", .split)
        assertType("成为健身教练", .component)
        assertType("开咖啡店", .component)
        assertType("失业", .repair)
        assertType("不知道做什么", .repair)
        assertType("害怕失败", .state)
        assertType("焦虑", .state)
        assertType("成为作家", .identity)
        assertType("获得100个付费用户", .outcome)
        assertType("月入2万", .outcome)

        // 同领域不同 DT：手段 vs 分流
        let media = ResultClarificationDecisionTypeEngine.resolve(currentNode: "做自媒体")
        let startup = ResultClarificationDecisionTypeEngine.resolve(currentNode: "创业")
        precondition(media.type == .purpose, "自媒体→Purpose")
        precondition(startup.type == .split, "创业→Split")

        // Purpose 类手段下一步应问目的（选项非空）
        let mediaPlan = ResultClarificationProgressRuleEngine.planForDecisionType(
            .purpose,
            anchorKey: media.anchorKey,
            context: .init(initialWish: "做自媒体")
        )
        precondition(mediaPlan != nil, "Purpose plan")
        precondition(mediaPlan!.options.count >= 2, "Purpose options")
        precondition(
            mediaPlan!.questionLead.contains("获得") || mediaPlan!.questionLead.contains("结果"),
            "Purpose question"
        )

        let engPlan = ResultClarificationProgressRuleEngine.planForDecisionType(
            .purpose,
            anchorKey: "学英语",
            context: .init(initialWish: "学英语")
        )
        precondition(engPlan?.outputMode == .methodToResult, "学英语 same OutputMode as 自媒体")

        let decision = ResultClarificationDecisionEngine.decide(userInput: "做自媒体")
        precondition(decision.decisionType == .purpose, "DecisionEngine wires DT2")
        precondition(!decision.options.isEmpty, "Decision options")

        print("PASS DecisionTypeEngine V1 · DT1–DT8 routing")
    }

    private static func assertType(
        _ input: String,
        _ expected: ResultClarificationDecisionTypeEngine.DecisionType
    ) {
        let r = ResultClarificationDecisionTypeEngine.resolve(currentNode: input)
        precondition(r.type == expected, "\(input) → expected \(expected) got \(r.type)")
    }
}
