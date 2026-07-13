import Foundation

@main
enum StructureDetectorV2Tests {
    static func main() {
        // 示例1：OnlyMethod
        assertObstacle(
            "我想做自媒体",
            .onlyMethod,
            canVerify: false,
            handoff: "目的澄清模块",
            forbidden: ["内容定位", "进入验证目标"]
        )

        // 示例2：TooAbstract
        assertObstacle(
            "我想成功",
            .tooAbstract,
            canVerify: false,
            handoff: "概念澄清模块",
            forbidden: ["补充时间", "补充数量"]
        )

        // 示例3：ValidOutcome
        assertObstacle(
            "我想获得100个付费用户",
            .validOutcome,
            canVerify: true,
            handoff: "验证目标AI",
            forbidden: ["行动计划"]
        )

        // V2 优先级：困境 > 手段
        assertObstacle(
            "我想赚钱但是不知道做什么好",
            .onlyProblem,
            canVerify: false,
            handoff: "修复目标模块",
            forbidden: []
        )

        assertObstacle(
            "自由职业但是没有技能",
            .onlyProblem,
            canVerify: false,
            handoff: "修复目标模块",
            forbidden: []
        )

        // 抽象身份 → TooAbstract（非 OnlyIdentity）
        assertObstacle(
            "我想成为很优秀的人",
            .tooAbstract,
            canVerify: false,
            handoff: "概念澄清模块",
            forbidden: []
        )

        // 具体身份 → OnlyIdentity
        assertObstacle(
            "成为健身教练",
            .onlyIdentity,
            canVerify: false,
            handoff: "身份结果模块",
            forbidden: []
        )

        // 情绪
        assertObstacle(
            "害怕失败",
            .onlyEmotion,
            canVerify: false,
            handoff: "情绪转结果模块",
            forbidden: []
        )

        // 手段含考公
        assertObstacle(
            "我要考公",
            .onlyMethod,
            canVerify: false,
            handoff: "目的澄清模块",
            forbidden: []
        )

        // JSON 输出格式
        let d = ResultClarificationStructureDetector.detect(userInput: "我想做自媒体")
        let json = d.jsonString()
        precondition(json.contains("\"structureObstacle\":\"OnlyMethod\""), "V2 JSON obstacle")
        precondition(json.contains("\"canEnterVerificationAI\":false"), "V2 JSON canEnter")
        precondition(json.contains("\"handoffModule\":\"目的澄清模块\""), "V2 JSON handoff")

        // Legacy structureType 映射仍可用
        precondition(d.structureType == .method, "legacy method mapping")
        let mode = ResultClarificationDecisionModeEngine.decide(from: d)
        precondition(mode.decisionType == .purpose, "OnlyMethod→PURPOSE")

        // V2 prompt 注入 V4
        precondition(
            ResultClarificationV4Prompt.rolePrompt.contains("结构识别器 V2"),
            "V4 prompt has V2 detector"
        )

        print("PASS StructureDetector V2 · obstacle routing + JSON + pipeline compat")
    }

    private static func assertObstacle(
        _ input: String,
        _ expected: ResultClarificationStructureDetector.StructureObstacle,
        canVerify: Bool,
        handoff: String,
        forbidden: [String]
    ) {
        let d = ResultClarificationStructureDetector.detect(userInput: input)
        precondition(d.structureObstacle == expected, "\(input) obstacle: got \(d.structureObstacle) want \(expected)")
        precondition(d.canEnterVerificationAI == canVerify, "\(input) canEnterVerificationAI")
        precondition(d.handoffModule == handoff, "\(input) handoff: \(d.handoffModule)")
        for f in forbidden {
            precondition(
                d.forbiddenNextStep.contains(where: { $0.contains(f) }),
                "\(input) missing forbidden '\(f)' in \(d.forbiddenNextStep)"
            )
        }
    }
}
