import Foundation

@main
enum StructuralFeatureEngineTests {
    static func main() {
        assertFeature("成功", .vision, .clarify)
        assertFeature("做自媒体", .behavior, .purpose)
        assertFeature("学英语", .behavior, .purpose)
        assertFeature("考公", .behavior, .split)
        assertFeature("失业", .problem, .repair)
        assertFeature("害怕失败", .emotion, .state)
        assertFeature("成为健身教练", .identity, .component)
        assertFeature("获得100个付费用户", .result, .outcome)

        // 新表达不在案例库 — 仍须结构归类
        let novel = ResultClarificationStructuralFeatureEngine.detect(userInput: "我想做播客但是没方向")
        precondition(novel.primary == .problem || novel.primary == .behavior, "新表达→结构特征")

        let novelDecision = ResultClarificationDecisionEngine.decide(userInput: "我想做播客但是没方向")
        precondition(!novelDecision.options.isEmpty, "新表达→Decision Type 生成选项")
        precondition(
            !novelDecision.reason.contains("案例"),
            "禁止案例库决定下一问"
        )

        // 案例库候选不应出现在决策链
        let media = ResultClarificationDecisionEngine.decide(userInput: "做自媒体")
        precondition(media.decisionType == .purpose, "自媒体→PURPOSE")
        precondition(media.options.contains("赚钱") || media.options.contains("获得收入"), "Purpose 选项")

        print("PASS StructuralFeatureEngine · 结构识别 → Decision Type")
    }

    private static func assertFeature(
        _ input: String,
        _ expectedFeature: ResultClarificationStructuralFeatureEngine.FeatureKind,
        _ expectedType: ResultClarificationDecisionTypeEngine.DecisionType
    ) {
        let profile = ResultClarificationStructuralFeatureEngine.detect(userInput: input)
        precondition(profile.primary == expectedFeature, "\(input) feature: expected \(expectedFeature) got \(profile.primary)")
        let dt = ResultClarificationDecisionTypeEngine.resolve(currentNode: input)
        precondition(dt.type == expectedType, "\(input) DT: expected \(expectedType) got \(dt.type)")
    }
}
