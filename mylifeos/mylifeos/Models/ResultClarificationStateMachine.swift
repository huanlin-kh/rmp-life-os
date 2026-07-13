//
//  ResultClarificationStateMachine.swift
//  mylifeos
//
//  状态机（State Machine）：记录路径、合成 currentNode、防止对话跑偏。
//  不生成问题、不判断目标好坏——只做记忆与路径锁定。
//

import Foundation

enum ResultClarificationStateMachine {

    enum Status: String, Equatable, Codable {
        case clarifying
        case converged
        case partialResult = "partial_result"
    }

    /// 每轮必存状态（与产品协议对齐 · V1 架构）
    struct SessionState: Equatable, Codable {
        var domain: String = ""
        var goalType: String = ""
        var currentTree: String = ""
        var currentNode: String = ""
        var path: [String] = []
        var round: Int = 0
        var lastOptions: [String] = []
        var lastUserChoice: String = ""
        var canProceedToValidation: Bool = false
        var originalInput: String = ""
        var lastGap: String = ""
        var currentInput: String = ""
        var currentUncertainty: String = ""
        var lastQuestion: String = ""
        var status: Status = .clarifying
        var fallbackMode: Bool = false

        func jsonString() -> String {
            turnOutput(shouldReset: false, resetReason: "", nextAllowedScope: nextAllowedScopeLabel)
                .jsonString()
        }

        var nextAllowedScopeLabel: String {
            if fallbackMode { return "fallback_only" }
            if currentNode.isEmpty { return originalInput.isEmpty ? "fresh_input" : originalInput }
            return currentNode
        }

        func turnOutput(
            shouldReset: Bool,
            resetReason: String,
            nextAllowedScope: String = ""
        ) -> TurnOutput {
            TurnOutput(
                originalInput: originalInput,
                confirmedPath: path,
                currentNode: currentNode,
                lastGap: lastGap,
                lastQuestion: lastQuestion,
                lastUserChoice: lastUserChoice,
                roundCount: round,
                status: resolvedStatus(),
                shouldReset: shouldReset,
                resetReason: resetReason,
                nextAllowedScope: nextAllowedScope.isEmpty ? nextAllowedScopeLabel : nextAllowedScope
            )
        }

        func resolvedStatus() -> Status {
            let node = currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !node.isEmpty else { return status }
            switch ResultClarificationConvergence.evaluateConvergence(currentNode: node, roundCount: round).status {
            case .converged: return .converged
            case .partialResult: return .partialResult
            case .continue: return status == .converged ? .clarifying : status
            }
        }
    }

    /// 状态机每轮输出（AI / 调试协议）
    struct TurnOutput: Equatable, Codable {
        let originalInput: String
        let confirmedPath: [String]
        let currentNode: String
        let lastGap: String
        let lastQuestion: String
        let lastUserChoice: String
        let roundCount: Int
        let status: Status
        let shouldReset: Bool
        let resetReason: String
        let nextAllowedScope: String

        func jsonString() -> String {
            let payload: [String: Any] = [
                "originalInput": originalInput,
                "confirmedPath": confirmedPath,
                "currentNode": currentNode,
                "lastGap": lastGap,
                "lastQuestion": lastQuestion,
                "lastUserChoice": lastUserChoice,
                "roundCount": roundCount,
                "status": status.rawValue,
                "shouldReset": shouldReset,
                "resetReason": resetReason,
                "nextAllowedScope": nextAllowedScope,
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    struct NegationOutcome: Equatable {
        let correctedInput: String
        let removedSegments: [String]
    }

    static let newGoalDetectionRule = ResultClarificationRefinement.newGoalDetectionRule

    /// 状态机专用 Prompt（不生成问题、不判停，只维护记忆）
    static let stateMachinePrompt = """
    # RMP 结果澄清AI · 状态机修复

    你是 RMP 结果澄清AI的状态机。
    你的任务不是生成问题，也不是判断目标好坏，更不是生成候选或行动方案。
    你的唯一任务是：记录 confirmedPath → 合成 currentNode → 判断继续/重置/回退/兜底。

    ## 当前严重问题（必须修）

    1. 用户选择后，没有把路径合成新的 currentNode
    2. 已经接近结果句，却进入兜底选项
    3. 出现 A/B/C/D 空选项
    4. 换方向后状态没有正确重置
    5. 反复围绕旧路径乱问
    6. 用户输入新目标时没有清空旧状态

    ## 一、状态结构

    每一轮必须维护：
    {
      "originalInput": "",
      "confirmedPath": [],
      "currentNode": "",
      "lastQuestion": "",
      "lastOptions": [],
      "lastUserChoice": "",
      "roundCount": 0,
      "status": "clarifying | converged | partial_result | reset | fallback_required",
      "fallbackMode": false
    }

    ## 二、选择后必须合成 currentNode

    用户每次选择 A/B/C/D 后，不能只保存选项文字。
    必须执行：confirmedPath + 用户选择 → currentNode

    | confirmedPath | currentNode |
    |---|---|
    | 逆袭 → 做成事业 → 创业获得稳定收入 | 通过创业获得稳定收入 |
    | 做自媒体 → 获得收入 → 副业收入 | 通过自媒体获得副业收入 |
    | 结婚但没有对象 → 找到长期伴侣 | 找到长期伴侣并建立稳定关系 |
    | 健身 → 改善体型 → 减脂 | 通过健身改善体型 |
    | 自由职业但没有技能 → 找到低门槛接单方向 | 找到低门槛自由职业接单方向 |
    | 做自媒体 → 获得收入 | 通过自媒体获得收入 |
    | 成功 → 事业结果 → 获得稳定收入 | 通过事业获得稳定收入 |
    | 学英语 → 工作机会 → 外企面试机会 | 通过英语获得外企面试机会 |
    | 健身教练 → 私教接单教练 | 成为可接单的私教健身教练 |

    本地合成：`ResultClarificationCurrentNodeSynthesizer.synthesize`
    用户每选一次，currentNode 必须更清楚；否则状态机报错。

    ## 三、禁止丢路径

    错误：逆袭 → 做成事业 → 创业获得稳定收入 → 下一轮「换一个同领域方向」→ FAIL
    正确：currentNode = 通过创业获得稳定收入 → 已接近结果句，交给收敛器，禁止兜底

    错误：做自媒体 → 获得收入 → 问内容定位、稳定更新
    正确：做自媒体 → 获得收入 → 问副业收入、全职收入、带货收入

    ## 四、兜底只在这些情况触发

    只有以下情况才能进入 fallbackMode：
    1. 用户选择「以上都不是」
    2. 用户明确说「不对」
    3. 候选库无法生成有效候选
    4. roundCount >= 3 且仍不清楚

    其他情况禁止兜底。用户正常选择 A/B/C/D 后，禁止输出：
    - 我想重新描述目标
    - 换一个同领域方向
    - 返回上一步
    - 进入自由输入

    ## 五、新目标检测

    当前路径：逆袭 → 做成事业
    用户输入：我想健身
    必须重置：
    {
      "originalInput": "我想健身",
      "confirmedPath": [],
      "currentNode": "健身",
      "roundCount": 0,
      "status": "reset",
      "shouldReset": true,
      "resetReason": "new_goal"
    }

    本地检测：`shouldResetForNewGoal`

    ## 六、否定纠正

    不是 X，是 Y / 不对，我想要 Y / 我要改成 Y → 以 Y 为准，清空旧路径。
    本地检测：`detectNegation`

    ## 七、空候选拦截

    lastOptions 为空，或出现 A A / B B / C C / D D 重复空选项时：
    {
      "status": "fallback_required",
      "fallbackMode": true,
      "stateReason": "候选库返回无效选项"
    }
    要求候选库重新生成。禁止把空选项展示给用户。

    ## 八、输出格式

    {
      "originalInput": "",
      "confirmedPath": [],
      "currentNode": "",
      "lastUserChoice": "",
      "roundCount": 0,
      "status": "",
      "fallbackMode": false,
      "shouldReset": false,
      "resetReason": "",
      "stateReason": ""
    }

    ## 九、禁止行为

    禁止：生成问题 · 生成候选 · 判断行动方案 · 跳到其他领域 · 丢失 confirmedPath · 只存选项不合成 currentNode · 正常选择后兜底 · 三轮后无限追问

    ## 十、最终原则

    状态机就是路径记忆器。用户每选一次，currentNode 必须更清楚。
    换目标必须重置。候选无效必须拦截。不能串线，不能重来，不能乱跳。
    """

    // MARK: - Bridge LocalEngine.State

    static func fromLocalEngine(_ state: ResultClarificationLocalEngine.State) -> SessionState {
        var session = SessionState(
            domain: ResultClarificationConvergence.productDomain(for: state.currentCategory),
            goalType: state.goalType,
            currentTree: state.currentTree.isEmpty
                ? ResultClarificationDomainTree.resolveTreeId(
                    engineCategory: state.currentCategory,
                    userInput: state.subtitle
                )
                : state.currentTree,
            currentNode: state.currentNode,
            path: state.selectedPath.filter { !$0.hasSuffix("总类") },
            round: state.roundCount,
            lastOptions: state.pendingOptions,
            lastUserChoice: state.lastUserChoice,
            canProceedToValidation: false,
            originalInput: state.subtitle,
            status: state.inFallback ? .clarifying : .clarifying,
            fallbackMode: state.inFallback
        )
        session.status = session.resolvedStatus()
        return session
    }

    static func apply(_ session: SessionState, to state: inout ResultClarificationLocalEngine.State) {
        state.goalType = session.goalType
        state.currentTree = session.currentTree
        state.currentNode = session.currentNode
        state.selectedPath = session.path
        state.roundCount = session.round
        state.lastUserChoice = session.lastUserChoice
        state.pendingOptions = session.lastOptions
        state.inFallback = session.fallbackMode
    }

    static func fresh(originalInput: String = "") -> SessionState {
        var session = SessionState()
        session.originalInput = originalInput.trimmingCharacters(in: .whitespacesAndNewlines)
        session.currentNode = session.originalInput
        return session
    }

    // MARK: - Transitions

    /// 新目标检测：换领域/换愿望 → 清空状态
    static func shouldResetForNewGoal(
        message: String,
        prior: SessionState,
        hasActiveFlow: Bool
    ) -> Bool {
        guard hasActiveFlow else { return false }
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return false }
        if isAnswerToken(normalized) { return false }
        if ResultClarificationClassifier.isCorrectionInput(normalized) { return false }

        if ResultClarificationSpecificGoalEngine.detect(userInput: normalized) != nil {
            return true
        }
        if ResultClarificationClassifier.ambiguityClarification(for: normalized) != nil {
            return true
        }

        let goalMarkers = [
            "我要", "我想", "想要", "希望", "目标是", "计划", "打算", "准备",
        ]
        let hasGoalMarker = goalMarkers.contains { normalized.localizedCaseInsensitiveContains($0) }
        guard hasGoalMarker || normalized.count > 3 else { return false }

        let classified = ResultClarificationClassifier.classify(userInput: normalized)
        guard !classified.primaryCategory.isEmpty else { return false }

        let newDomain = ResultClarificationConvergence.productDomain(for: classified.primaryCategory)
        if !prior.domain.isEmpty, newDomain != prior.domain, !prior.path.isEmpty {
            return true
        }
        return hasGoalMarker
    }

    /// 否定检测：不是 X 是 Y → 删除 X 路径，进入 Y
    static func detectNegation(_ message: String) -> NegationOutcome? {
        guard ResultClarificationClassifier.isCorrectionInput(message) else { return nil }
        let normalized = ResultClarificationClassifier.normalizeCorrectedInput(message)
        let corrected = normalized.normalized.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !corrected.isEmpty else { return nil }
        return NegationOutcome(
            correctedInput: corrected,
            removedSegments: normalized.excludedTerms
        )
    }

    /// 用户选择后：追加 confirmedPath → 合成 currentNode → roundCount += 1
    static func applySelection(
        to session: inout SessionState,
        choice: String,
        nextNode: String = "",
        treeId: String = "",
        lastQuestion: String = "",
        lastGap: String = ""
    ) {
        let picked = choice.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !picked.isEmpty else { return }

        let original = session.originalInput.isEmpty ? (session.path.first ?? picked) : session.originalInput
        session.path = ResultClarificationCurrentNodeSynthesizer.appendSelection(
            confirmedPath: session.path,
            originalInput: original,
            selection: picked
        )
        let synthesized = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: original,
            confirmedPath: session.path
        )
        session.currentNode = nextNode.isEmpty ? synthesized : nextNode
        if !treeId.isEmpty {
            session.currentTree = treeId
        }
        session.lastUserChoice = picked
        session.lastQuestion = lastQuestion
        session.lastGap = lastGap
        session.fallbackMode = false
        session.round += 1
        let decision = ResultClarificationConvergence.evaluateConvergence(
            currentNode: session.currentNode,
            roundCount: session.round
        )
        switch decision.status {
        case .converged: session.status = .converged
        case .partialResult: session.status = .partialResult
        case .continue: session.status = .clarifying
        }
        session.canProceedToValidation = ResultClarificationConvergence.meetsConvergerStandard(
            currentNode: session.currentNode,
            roundCount: session.round
        )
    }

    /// 「以上都不是」→ 保留路径，进入兜底模式
    static func enterFallbackMode(session: inout SessionState) {
        session.fallbackMode = true
        session.status = .clarifying
        session.lastUserChoice = "以上都不是"
    }

    /// 新目标 / 否定纠正 → 重置会话
    static func reset(
        session: inout SessionState,
        originalInput: String,
        domain: String = "",
        goalType: String = "",
        treeId: String = "",
        reason: String = "new_goal"
    ) {
        let input = originalInput.trimmingCharacters(in: .whitespacesAndNewlines)
        session.domain = domain
        session.goalType = goalType
        session.currentTree = treeId
        session.originalInput = input
        session.currentNode = input
        session.path = []
        session.round = 0
        session.lastOptions = []
        session.lastUserChoice = ""
        session.lastQuestion = ""
        session.lastGap = ""
        session.fallbackMode = false
        session.canProceedToValidation = false
        session.status = .clarifying
        _ = reason
    }

    static func reset(session: inout SessionState, domain: String, goalType: String, treeId: String) {
        reset(
            session: &session,
            originalInput: session.originalInput,
            domain: domain,
            goalType: goalType,
            treeId: treeId,
            reason: "domain_reset"
        )
    }

    static func stripPath(for negation: NegationOutcome, from session: inout SessionState) {
        for segment in negation.removedSegments where !segment.isEmpty {
            session.path.removeAll { $0.localizedCaseInsensitiveContains(segment) }
        }
        session.path = session.path.filter { !$0.isEmpty }
        session.originalInput = negation.correctedInput
        session.currentNode = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: negation.correctedInput,
            confirmedPath: session.path
        )
        if session.path.isEmpty {
            session.currentNode = negation.correctedInput
        }
    }

    /// 处理一轮用户输入后的状态机更新（本地确定性）
    static func advance(
        userMessage: String,
        userChoice: String?,
        prior: SessionState,
        hasActiveFlow: Bool,
        lastQuestion: String = "",
        lastGap: String = "",
        isConverged: Bool = false
    ) -> (session: SessionState, output: TurnOutput) {
        var session = prior
        session.lastQuestion = lastQuestion.isEmpty ? prior.lastQuestion : lastQuestion
        session.lastGap = lastGap.isEmpty ? prior.lastGap : lastGap

        if let negation = detectNegation(userMessage) {
            reset(
                session: &session,
                originalInput: negation.correctedInput,
                reason: "negation_correction"
            )
            return (session, session.turnOutput(
                shouldReset: true,
                resetReason: "negation_correction",
                nextAllowedScope: negation.correctedInput
            ))
        }

        if shouldResetForNewGoal(message: userMessage, prior: prior, hasActiveFlow: hasActiveFlow) {
            let input = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
            reset(session: &session, originalInput: input, reason: "new_goal")
            return (session, session.turnOutput(
                shouldReset: true,
                resetReason: "new_goal",
                nextAllowedScope: input
            ))
        }

        let choice = (userChoice ?? userMessage).trimmingCharacters(in: .whitespacesAndNewlines)
        if ResultClarificationFallback.isTrigger(choice) || choice.uppercased() == "E" {
            enterFallbackMode(session: &session)
            return (session, session.turnOutput(
                shouldReset: false,
                resetReason: "",
                nextAllowedScope: session.currentNode
            ))
        }

        if !choice.isEmpty, !isAnswerToken(choice) || userChoice != nil {
            applySelection(
                to: &session,
                choice: choice,
                lastQuestion: session.lastQuestion,
                lastGap: session.lastGap
            )
        }

        if isConverged {
            session.status = .converged
            session.canProceedToValidation = ResultClarificationConvergence.meetsConvergerStandard(
                currentNode: session.currentNode,
                roundCount: session.round
            )
        }

        return (session, session.turnOutput(shouldReset: false, resetReason: ""))
    }

    // MARK: - Private

    private static func isAnswerToken(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return ["A", "B", "C", "D", "E", "确认", "调整", "继续", "返回"].contains(normalized)
    }
}
