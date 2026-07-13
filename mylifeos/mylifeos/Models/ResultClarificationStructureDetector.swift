//
//  ResultClarificationStructureDetector.swift
//  mylifeos
//
//  Structure Detector V2 — 结构识别器（三引擎流水线 · 第一步）
//  判断用户输入为何还不能进入验证目标AI；只输出结构判断，不生成用户可见回答。
//

import Foundation

enum ResultClarificationStructureDetector {

    /// V2：六种结构障碍（为何还不能变成可验证结果句）
    enum StructureObstacle: String, Codable, Equatable, CaseIterable {
        case tooAbstract = "TooAbstract"
        case onlyMethod = "OnlyMethod"
        case onlyProblem = "OnlyProblem"
        case onlyEmotion = "OnlyEmotion"
        case onlyIdentity = "OnlyIdentity"
        case validOutcome = "ValidOutcome"
    }

    /// 兼容三引擎流水线的 legacy 类型（由 obstacle 映射）
    enum StructureType: String, Codable, Equatable {
        case vision = "Vision"
        case method = "Method"
        case problem = "Problem"
        case identity = "Identity"
        case emotion = "Emotion"
        case outcome = "Outcome"
    }

    struct Detection: Equatable, Codable {
        let input: String
        let structureObstacle: StructureObstacle
        let canEnterVerificationAI: Bool
        let reason: String
        let handoffModule: String
        let riskWarning: String
        let forbiddenNextStep: [String]
        let confidence: Int

        var structureType: StructureType {
            Self.mapObstacleToStructureType(structureObstacle)
        }

        static func mapObstacleToStructureType(_ obstacle: StructureObstacle) -> StructureType {
            switch obstacle {
            case .tooAbstract: return .vision
            case .onlyMethod: return .method
            case .onlyProblem: return .problem
            case .onlyEmotion: return .emotion
            case .onlyIdentity: return .identity
            case .validOutcome: return .outcome
            }
        }

        func jsonString() -> String {
            let payload: [String: Any] = [
                "input": input,
                "structureObstacle": structureObstacle.rawValue,
                "canEnterVerificationAI": canEnterVerificationAI,
                "reason": reason,
                "handoffModule": handoffModule,
                "riskWarning": riskWarning,
                "forbiddenNextStep": forbiddenNextStep,
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    /// AI 结构识别器 V2 系统提示词
    static let detectorPrompt = """
    # RMP 结构识别器 V2

    你是 RMP Life OS 的结构识别器。
    你的任务不是分类用户。
    你的任务是判断：
    用户当前这句话为什么还不能直接变成「可进入验证目标AI的结果句」。
    你只输出结构判断，不生成用户可见回答。

    ---

    # 结果句标准

    只有当用户表达已经是：用户想获得的具体结果，才算结果句。
    例如：获得100个付费用户、获得广东省考录取资格、通过自媒体获得副业收入、获得第一份程序员Offer、减到60kg。
    这些可以进入验证目标AI。

    ---

    # 六种结构障碍

    ## 1. TooAbstract 太抽象
    愿景、口号、价值感。例如：成功、优秀、改变命运、有底气、证明自己、掌控人生。
    应交给：概念澄清模块。

    ## 2. OnlyMethod 只是手段
    想做某事但不是最终结果。例如：做自媒体、学英语、考证、健身、学编程、读书。
    应交给：目的澄清模块。

    ## 3. OnlyProblem 只是问题
    描述困境而非目标结果。例如：不知道做什么、没有技能、失业了、很迷茫、想赚钱但不知道做什么。
    应交给：修复目标模块。

    ## 4. OnlyEmotion 只是情绪
    情绪状态。例如：焦虑、自卑、害怕失败、怕让别人失望、没有安全感、委屈自己。
    应交给：情绪转结果模块。

    ## 5. OnlyIdentity 只是身份
    想成为某种人/职业。例如：成为健身教练、成为律师、成为作家、成为程序员、成为企业家。
    应交给：身份结果模块。

    ## 6. ValidOutcome 已经是结果句
    已说出想获得的具体结果。应交给：验证目标AI。

    ---

    # 判断优先级

    1. 已明确「想获得什么」→ ValidOutcome
    2. 描述困境 → OnlyProblem
    3. 描述情绪 → OnlyEmotion
    4. 「做/学/考某事」→ OnlyMethod
    5. 「成为某种人」→ OnlyIdentity
    6. 抽象、宏大、无法验证 → TooAbstract

    ---

    # 输出格式

    只输出 JSON：
    {"input":"","structureObstacle":"","canEnterVerificationAI":true/false,"reason":"","handoffModule":"","riskWarning":"","forbiddenNextStep":[]}
    """

    // MARK: - Local detection（V2 优先级，供离线流水线使用）

    static func detect(userInput: String) -> Detection {
        let text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return build(
                input: text,
                obstacle: .tooAbstract,
                reason: "空输入，结构不明",
                confidence: 10
            )
        }

        // 1. ValidOutcome
        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: text) {
            return build(
                input: text,
                obstacle: .validOutcome,
                reason: "用户已经表达了具体想获得的结果，可以交给验证目标AI继续量化。",
                confidence: 95
            )
        }

        // 2. OnlyProblem
        if let key = ResultClarificationProgressRuleEngine.problemAnchorKey(from: text) {
            return build(
                input: text,
                obstacle: .onlyProblem,
                reason: problemReason(for: key),
                confidence: 88
            )
        }

        // 3. OnlyEmotion
        if let key = ResultClarificationProgressRuleEngine.emotionAnchorKey(from: text) {
            return build(
                input: text,
                obstacle: .onlyEmotion,
                reason: "「\(key)」只是情绪/状态，还不知道用户想变成什么可观察结果。",
                confidence: 88
            )
        }

        // 4. OnlyMethod
        if let key = ResultClarificationProgressRuleEngine.splitAnchorKey(from: text) {
            return build(
                input: text,
                obstacle: .onlyMethod,
                reason: methodReason(for: key),
                confidence: 86
            )
        }
        if let key = ResultClarificationProgressRuleEngine.methodAnchorKey(from: text) {
            return build(
                input: text,
                obstacle: .onlyMethod,
                reason: methodReason(for: key),
                confidence: 90
            )
        }

        // 5. OnlyIdentity
        if let key = ResultClarificationProgressRuleEngine.componentAnchorKey(from: text)
            ?? ResultClarificationProgressRuleEngine.identityAnchorKey(from: text) {
            return build(
                input: text,
                obstacle: .onlyIdentity,
                reason: identityReason(for: key),
                confidence: 85
            )
        }
        if (text.contains("成为") || text.contains("想当")),
           ResultClarificationProgressRuleEngine.visionAnchorKey(from: text) == nil {
            return build(
                input: text,
                obstacle: .onlyIdentity,
                reason: "身份愿望还需要转成具体可验证结果（入职、接单、获得资格等）。",
                confidence: 80
            )
        }

        // 6. TooAbstract
        if let key = ResultClarificationProgressRuleEngine.visionAnchorKey(from: text) {
            return build(
                input: text,
                obstacle: .tooAbstract,
                reason: abstractReason(for: key),
                confidence: 90
            )
        }

        let gate = GoalClarificationStopGate.evaluate(currentNode: text)
        switch gate.layer {
        case .outcome, .verificationTarget:
            return build(input: text, obstacle: .validOutcome, reason: gate.reason, confidence: 70)
        case .means, .execution:
            return build(
                input: text,
                obstacle: .onlyMethod,
                reason: gate.reason,
                confidence: 65
            )
        case .emotion, .psychologicalMotivation:
            return build(
                input: text,
                obstacle: .onlyEmotion,
                reason: gate.reason,
                confidence: 65
            )
        case .dilemma:
            return build(
                input: text,
                obstacle: .onlyProblem,
                reason: gate.reason,
                confidence: 65
            )
        case .direction:
            if text.contains("成为") {
                return build(
                    input: text,
                    obstacle: .onlyIdentity,
                    reason: gate.reason,
                    confidence: 60
                )
            }
            return build(
                input: text,
                obstacle: .tooAbstract,
                reason: "方向层表达仍太抽象，需先澄清具体含义。",
                confidence: 55
            )
        case .vision:
            return build(
                input: text,
                obstacle: .tooAbstract,
                reason: gate.reason,
                confidence: 70
            )
        @unknown default:
            return build(
                input: text,
                obstacle: .tooAbstract,
                reason: gate.reason,
                confidence: 50
            )
        }
    }

    /// 从 AI V2 JSON 或 legacy V1 JSON 解析
    static func decode(from json: String, fallbackInput: String) -> Detection {
        guard let data = json.data(using: .utf8) else {
            return detect(userInput: fallbackInput)
        }

        if let v2 = try? JSONDecoder().decode(V2Wire.self, from: data),
           let obstacle = StructureObstacle(rawValue: v2.structureObstacle ?? "") {
            return Detection(
                input: v2.input ?? fallbackInput,
                structureObstacle: obstacle,
                canEnterVerificationAI: v2.canEnterVerificationAI ?? (obstacle == .validOutcome),
                reason: v2.reason ?? "",
                handoffModule: v2.handoffModule ?? handoffModule(for: obstacle),
                riskWarning: v2.riskWarning ?? riskWarning(for: obstacle),
                forbiddenNextStep: v2.forbiddenNextStep ?? forbiddenNextSteps(for: obstacle),
                confidence: 70
            )
        }

        if let v1 = try? JSONDecoder().decode(V1Wire.self, from: data),
           let type = StructureType(rawValue: v1.structureType ?? "") {
            let obstacle = mapStructureTypeToObstacle(type)
            return Detection(
                input: fallbackInput,
                structureObstacle: obstacle,
                canEnterVerificationAI: obstacle == .validOutcome,
                reason: v1.reason ?? "",
                handoffModule: handoffModule(for: obstacle),
                riskWarning: riskWarning(for: obstacle),
                forbiddenNextStep: forbiddenNextSteps(for: obstacle),
                confidence: v1.confidence ?? 70
            )
        }

        return detect(userInput: fallbackInput)
    }

    static func mapStructureTypeToObstacle(_ type: StructureType) -> StructureObstacle {
        switch type {
        case .vision: return .tooAbstract
        case .method: return .onlyMethod
        case .problem: return .onlyProblem
        case .identity: return .onlyIdentity
        case .emotion: return .onlyEmotion
        case .outcome: return .validOutcome
        }
    }

    // MARK: - Private

    private struct V2Wire: Decodable {
        let input: String?
        let structureObstacle: String?
        let canEnterVerificationAI: Bool?
        let reason: String?
        let handoffModule: String?
        let riskWarning: String?
        let forbiddenNextStep: [String]?
    }

    private struct V1Wire: Decodable {
        let structureType: String?
        let reason: String?
        let confidence: Int?
    }

    private static func build(
        input: String,
        obstacle: StructureObstacle,
        reason: String,
        confidence: Int
    ) -> Detection {
        Detection(
            input: input,
            structureObstacle: obstacle,
            canEnterVerificationAI: obstacle == .validOutcome,
            reason: reason,
            handoffModule: handoffModule(for: obstacle),
            riskWarning: riskWarning(for: obstacle),
            forbiddenNextStep: forbiddenNextSteps(for: obstacle),
            confidence: confidence
        )
    }

    static func handoffModule(for obstacle: StructureObstacle) -> String {
        switch obstacle {
        case .tooAbstract: return "概念澄清模块"
        case .onlyMethod: return "目的澄清模块"
        case .onlyProblem: return "修复目标模块"
        case .onlyEmotion: return "情绪转结果模块"
        case .onlyIdentity: return "身份结果模块"
        case .validOutcome: return "验证目标AI"
        }
    }

    static func riskWarning(for obstacle: StructureObstacle) -> String {
        switch obstacle {
        case .tooAbstract:
            return "禁止直接问时间、数量、验证标准。"
        case .onlyMethod:
            return "禁止输出内容定位、稳定更新、粉丝增长、执行步骤。"
        case .onlyProblem, .onlyEmotion, .onlyIdentity:
            return "禁止直接输出行动计划或验证目标量化。"
        case .validOutcome:
            return ""
        }
    }

    static func forbiddenNextSteps(for obstacle: StructureObstacle) -> [String] {
        switch obstacle {
        case .tooAbstract:
            return ["补充时间", "补充数量", "进入验证目标"]
        case .onlyMethod:
            return ["内容定位", "稳定更新", "发布计划", "进入验证目标"]
        case .onlyProblem:
            return ["进入验证目标", "补充数量", "补充时间", "行动方案"]
        case .onlyEmotion:
            return ["进入验证目标", "大道理", "心理分析"]
        case .onlyIdentity:
            return ["进入验证目标", "选一个组成", "执行步骤"]
        case .validOutcome:
            return ["行动计划", "获客步骤"]
        }
    }

    private static func abstractReason(for anchor: String) -> String {
        "「\(anchor)」是抽象愿景，不同用户理解不同，不能直接量化。"
    }

    private static func methodReason(for anchor: String) -> String {
        "「\(anchor)」只是手段，还不知道用户想通过它获得什么具体结果。"
    }

    private static func problemReason(for anchor: String) -> String {
        "「\(anchor)」只是当前困境，还不知道用户想先修复什么现实结果。"
    }

    private static func identityReason(for anchor: String) -> String {
        "「\(anchor)」只是身份目标，还需要转成具体可验证结果。"
    }
}
