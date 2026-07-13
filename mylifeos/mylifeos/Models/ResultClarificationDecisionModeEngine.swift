//
//  ResultClarificationDecisionModeEngine.swift
//  mylifeos
//
//  Goal Navigation Engine — 决策引擎（三引擎流水线 · 第二步）
//  不是分类器；把用户从当前节点导航到可进入验证目标AI的结果句。
//

import Foundation

enum ResultClarificationDecisionModeEngine {

    enum DecisionMode: String, Codable, Equatable {
        case clarify = "CLARIFY"
        case purpose = "PURPOSE"
        case repair = "REPAIR"
        case componentOrResult = "COMPONENT_OR_RESULT"
        case stateToResult = "STATE_TO_RESULT"
        case convergeCheck = "CONVERGE_CHECK"
    }

    /// 导航节点类型（Goal Navigation Engine）
    enum NavigationNodeType: String, Codable, Equatable, CaseIterable {
        case vision = "Vision"
        case method = "Method"
        case direction = "Direction"
        case identity = "Identity"
        case emotion = "Emotion"
        case problem = "Problem"
        case outcome = "Outcome"
    }

    struct Decision: Equatable, Codable {
        let decisionType: DecisionMode
        let nextAction: String
        let reason: String

        func jsonString() -> String {
            let payload: [String: Any] = [
                "decisionType": decisionType.rawValue,
                "nextAction": nextAction,
                "reason": reason,
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    /// Goal Navigation Engine 完整输出（决策 + 下一问）
    struct NavigationDecision: Equatable, Codable {
        let currentNode: String
        let nodeType: NavigationNodeType
        let isOutcomeReady: Bool
        let nextNavigationTarget: String
        let question: String
        let options: [String]
        let forbiddenCheck: String

        func jsonString() -> String {
            let payload: [String: Any] = [
                "currentNode": currentNode,
                "nodeType": nodeType.rawValue,
                "isOutcomeReady": isOutcomeReady,
                "nextNavigationTarget": nextNavigationTarget,
                "question": question,
                "options": options,
                "forbiddenCheck": forbiddenCheck,
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    /// AI 决策引擎 · Goal Navigation Engine 系统提示词
    static let decisionEnginePrompt = goalNavigationEnginePrompt

    static let goalNavigationEnginePrompt = """
    RMP Life OS 结果澄清AI：Goal Navigation Engine

    你不是分类器。
    你不是案例匹配器。
    你不是行动计划AI。

    你的唯一任务是：
    把用户从当前模糊表达，导航到一个「可进入验证目标AI的结果句」。

    ---

    核心原则

    不要问：「这句话属于什么标签？」
    要问：「当前节点离结果句还差哪一步？」

    ---

    目标终点

    最终必须导航到：可进入验证目标AI的结果句。

    例如：
    - 通过自媒体获得副业收入
    - 获得第一份程序员Offer
    - 获得广东省考录取资格
    - 成为可接单的健身教练
    - 减到60kg
    - 获得100个付费用户
    - 在亲密关系中能表达真实需求

    到这里停止，交给验证目标AI。

    ---

    不允许作为终点

    愿景：成功、优秀、改变命运、有底气、证明自己
    手段：做自媒体、学英语、考证、健身、读书
    过程：内容定位、稳定更新、背单词、刷题、打卡
    方向：创业、自由职业、赚钱、考公、移民
    情绪：焦虑、自卑、害怕失败、没安全感

    ---

    导航规则

    1. 愿景节点 Vision
    例如：成功、有底气、证明自己、改变命运
    下一跳：先导航到现实方向。
    示例：成功 → A 财富结果 / B 事业结果 / C 关系结果 / D 健康结果 / E 作品/影响力结果

    2. 手段节点 Method
    例如：做自媒体、学英语、考证、健身
    下一跳：必须导航到目的结果。
    示例：做自媒体 → A 获得收入 / B 打造个人品牌 / C 获得影响力 / D 给产品/业务引流 / E 表达观点/记录生活
    禁止输出：内容定位、稳定更新、发布计划。

    3. 方向节点 Direction
    例如：创业、自由职业、赚钱、考公
    下一跳：导航到具体结果或路线。
    示例：创业 → A 获得稳定收入 / B 获得第一批客户 / C 产品上线并有人使用 / D 建立可持续业务
    考公 → A 国考录取 / B 省考录取 / C 事业编录取 / D 选调生录取

    4. 身份节点 Identity
    例如：成为健身教练、成为律师、成为程序员
    下一跳：导航到身份结果。
    示例：成为健身教练 → A 健身房入职教练 / B 私教接单教练 / C 线上健身教练 / D 兼职健身教练
    禁止让用户在资格证、训练能力、带课经验、客户案例里面四选一（这些是组成，不是目标结果）。

    5. 情绪节点 Emotion
    例如：委屈自己、怕让人失望、没安全感、焦虑
    下一跳：导航到可观察状态。
    示例：委屈自己 → A 能表达真实需求 / B 能建立关系边界 / C 能拒绝不合理要求 / D 减少讨好别人

    6. 困境节点 Problem
    例如：不知道做什么、没有技能、失业、想赚钱但没方向
    下一跳：导航到修复结果。
    示例：没有技能 → A 找到适合学习的技能方向 / B 找到低门槛收入方向 / C 判断适合什么职业 / D 获得第一笔收入

    7. 结果节点 Outcome
    例如：获得100个付费用户、减到60kg、获得Offer
    处理：直接停止。
    输出：结果澄清完成：XXX。下一步进入验证目标AI。

    ---

    全局禁止

    结果澄清阶段禁止输出：行动计划、学习计划、时间安排、预算、打卡、复盘、背单词、刷题、内容定位、稳定更新、获客步骤、执行清单。

    ---

    每轮输出前自检

    1. 当前节点是不是结果句？
    2. 如果不是，下一跳是否更接近结果句？
    3. 有没有进入执行层？
    4. 有没有跳到其他领域？
    5. 有没有过早进入验证目标？
    不合格则重新生成。

    ---

    输出格式（只返回 JSON，不要 markdown）：

    {
      "currentNode": "",
      "nodeType": "Vision|Method|Direction|Identity|Emotion|Problem|Outcome",
      "isOutcomeReady": false,
      "nextNavigationTarget": "",
      "question": "",
      "options": ["A …", "B …", "C …", "D …", "E 以上都不是"],
      "forbiddenCheck": ""
    }

    核心记住一句：你不是分类器，是导航器；每一步都要更接近「结果句」。
    """

    // MARK: - Local navigation

    /// 本地 Goal Navigation：结构识别结果 → 导航决策 + 下一问
    static func navigate(
        userInput: String,
        structure: ResultClarificationStructureDetector.Detection,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> NavigationDecision {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = strippedLabel(trimmed)

        if structure.structureObstacle == .validOutcome,
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: trimmed) {
            return NavigationDecision(
                currentNode: trimmed,
                nodeType: .outcome,
                isOutcomeReady: true,
                nextNavigationTarget: "验证目标AI",
                question: "结果澄清完成：\(trimmed)。下一步进入验证目标AI。",
                options: [],
                forbiddenCheck: "通过：已是可交接结果句"
            )
        }

        let nodeType = navigationNodeType(for: structure, userInput: trimmed)
        let modeDecision = decide(from: structure)
        let questionOut = ResultClarificationQuestionEngine.generate(
            decision: modeDecision,
            userInput: trimmed,
            context: context
        )
        let formatted = ResultClarificationQuestionEngine.aiFormattedOutput(from: questionOut)

        return NavigationDecision(
            currentNode: trimmed.isEmpty ? label : trimmed,
            nodeType: nodeType,
            isOutcomeReady: false,
            nextNavigationTarget: modeDecision.nextAction,
            question: formatted.question,
            options: formatted.options,
            forbiddenCheck: formatted.forbiddenReasonCheck
        )
    }

    static func navigate(userInput: String) -> NavigationDecision {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let structure = ResultClarificationStructureDetector.detect(userInput: trimmed)
        let ctx = ResultClarificationNextStepMap.FollowUpContext(initialWish: trimmed)
        return navigate(userInput: trimmed, structure: structure, context: ctx)
    }

    static func decodeNavigation(from json: String, fallbackInput: String) -> NavigationDecision? {
        let trimmed = json.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let data = trimmed.data(using: .utf8),
              let wire = try? JSONDecoder().decode(NavigationWire.self, from: data)
        else { return nil }

        let currentNode = wire.currentNode?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? fallbackInput
        let nodeType = NavigationNodeType(rawValue: wire.nodeType ?? "") ?? inferNodeType(from: fallbackInput)
        let isReady = wire.isOutcomeReady ?? false
        let question = wire.question?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let options = wire.options ?? []
        let target = wire.nextNavigationTarget?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let forbidden = wire.forbiddenCheck?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if isReady {
            return NavigationDecision(
                currentNode: currentNode,
                nodeType: .outcome,
                isOutcomeReady: true,
                nextNavigationTarget: target.isEmpty ? "验证目标AI" : target,
                question: question.isEmpty ? "结果澄清完成：\(currentNode)。下一步进入验证目标AI。" : question,
                options: [],
                forbiddenCheck: forbidden.isEmpty ? "远程：结果句就绪" : forbidden
            )
        }

        guard !question.isEmpty || !options.isEmpty else { return nil }

        if GoalClarificationStopGate.isPrematureVerificationPrompt(options: options, reply: question) {
            return nil
        }

        return NavigationDecision(
            currentNode: currentNode,
            nodeType: nodeType,
            isOutcomeReady: false,
            nextNavigationTarget: target,
            question: question,
            options: options,
            forbiddenCheck: forbidden
        )
    }

    // MARK: - Legacy decision mode API

    static func decide(from detection: ResultClarificationStructureDetector.Detection) -> Decision {
        let mode = mapObstacle(detection.structureObstacle)
        return Decision(
            decisionType: mode,
            nextAction: nextAction(for: mode),
            reason: "\(detection.structureObstacle.rawValue) → \(mode.rawValue)：\(detection.reason)"
        )
    }

    static func decide(userInput: String) -> Decision {
        decide(from: ResultClarificationStructureDetector.detect(userInput: userInput))
    }

    static func mapStructureType(
        _ type: ResultClarificationStructureDetector.StructureType
    ) -> DecisionMode {
        mapObstacle(ResultClarificationStructureDetector.mapStructureTypeToObstacle(type))
    }

    static func mapObstacle(
        _ obstacle: ResultClarificationStructureDetector.StructureObstacle
    ) -> DecisionMode {
        switch obstacle {
        case .tooAbstract: return .clarify
        case .onlyMethod: return .purpose
        case .onlyProblem: return .repair
        case .onlyIdentity: return .componentOrResult
        case .onlyEmotion: return .stateToResult
        case .validOutcome: return .convergeCheck
        }
    }

    static func toDecisionType(
        _ mode: DecisionMode,
        userInput: String
    ) -> ResultClarificationDecisionTypeEngine.DecisionType {
        switch mode {
        case .clarify: return .clarify
        case .purpose:
            if ResultClarificationProgressRuleEngine.splitAnchorKey(from: userInput) != nil {
                return .split
            }
            return .purpose
        case .repair: return .repair
        case .stateToResult: return .state
        case .convergeCheck: return .outcome
        case .componentOrResult:
            if ResultClarificationProgressRuleEngine.isComponentTarget(userInput) {
                return .component
            }
            if ResultClarificationProgressRuleEngine.identityAnchorKey(from: userInput) != nil {
                return .identity
            }
            return .component
        }
    }

    static func anchorKey(for userInput: String, mode: DecisionMode) -> String? {
        switch mode {
        case .clarify:
            return ResultClarificationProgressRuleEngine.visionAnchorKey(from: userInput)
        case .purpose:
            return ResultClarificationProgressRuleEngine.splitAnchorKey(from: userInput)
                ?? ResultClarificationProgressRuleEngine.methodAnchorKey(from: userInput)
        case .repair:
            return ResultClarificationProgressRuleEngine.problemAnchorKey(from: userInput)
        case .stateToResult:
            return ResultClarificationProgressRuleEngine.emotionAnchorKey(from: userInput)
        case .componentOrResult:
            return ResultClarificationProgressRuleEngine.componentAnchorKey(from: userInput)
                ?? ResultClarificationProgressRuleEngine.identityAnchorKey(from: userInput)
        case .convergeCheck:
            return userInput
        }
    }

    // MARK: - Private

    private struct NavigationWire: Decodable {
        let currentNode: String?
        let nodeType: String?
        let isOutcomeReady: Bool?
        let nextNavigationTarget: String?
        let question: String?
        let options: [String]?
        let forbiddenCheck: String?
    }

    private static func navigationNodeType(
        for structure: ResultClarificationStructureDetector.Detection,
        userInput: String
    ) -> NavigationNodeType {
        switch structure.structureObstacle {
        case .tooAbstract: return .vision
        case .onlyMethod:
            return ResultClarificationProgressRuleEngine.splitAnchorKey(from: userInput) != nil
                ? .direction
                : .method
        case .onlyProblem: return .problem
        case .onlyEmotion: return .emotion
        case .onlyIdentity: return .identity
        case .validOutcome: return .outcome
        }
    }

    private static func inferNodeType(from text: String) -> NavigationNodeType {
        let structure = ResultClarificationStructureDetector.detect(userInput: text)
        return navigationNodeType(for: structure, userInput: text)
    }

    private static func strippedLabel(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s.isEmpty ? text : s
    }

    private static func nextAction(for mode: DecisionMode) -> String {
        switch mode {
        case .clarify: return "缩小抽象含义，导航到现实方向"
        case .purpose: return "追问手段背后的目标结果"
        case .repair: return "确定优先修复的现实结果"
        case .componentOrResult: return "导航到身份结果，禁止组成四选一"
        case .stateToResult: return "情绪转可观察状态/关系结果"
        case .convergeCheck: return "检查结果句门槛，通过则交给验证目标AI"
        }
    }
}
