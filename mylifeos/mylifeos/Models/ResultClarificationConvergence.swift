//
//  ResultClarificationConvergence.swift
//  mylifeos
//
//  收敛规则：最多 3 轮追问，满足条件即停止并输出最终结果。
//

import Foundation

enum ResultClarificationConvergence {

    enum ConvergenceStatus: String, Equatable, Codable {
        case converged
        case `continue` = "continue"
        case partialResult = "partial_result"
    }

    /// V2 结果分类器：VISION · RESULT · METHOD · EMOTION · PROBLEM
    enum ResultCategory: String, Equatable, Codable {
        case vision = "VISION"
        case result = "RESULT"
        case method = "METHOD"
        case emotion = "EMOTION"
        case problem = "PROBLEM"
    }

    /// V2 收敛等级：Level1 愿景 · Level2 方向 · Level3 结果
    enum ConvergenceLevel: Int, Equatable, Codable {
        case vision = 1
        case direction = 2
        case outcome = 3
    }

    /// 收敛器输出（AI / 调试协议 · 与 `convergerPrompt` 对齐）
    struct ConvergenceDecision: Equatable, Codable {
        let canConverge: Bool
        let status: ConvergenceStatus
        let resultCategory: ResultCategory
        let convergenceLevel: ConvergenceLevel
        let resultSentence: String
        let reason: String
        let remainingUncertainty: String
        let nextAction: String

        func jsonString() -> String {
            let payload: [String: Any] = [
                "canConverge": canConverge,
                "status": status.rawValue,
                "resultCategory": resultCategory.rawValue,
                "convergenceLevel": convergenceLevel.rawValue,
                "resultSentence": resultSentence,
                "reason": reason,
                "remainingUncertainty": remainingUncertainty,
                "nextAction": nextAction,
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    /// 收敛器专用 Prompt V2（不生成问题、不生成计划，只判停）
    static let convergerPrompt = """
    # RMP 结果收敛器修复提示词 V2

    你是 RMP 结果澄清AI的收敛器。
    唯一任务：判断 currentNode 是否已收敛到可验证结果（RESULT）。
    禁止：生成问题 · 生成候选 · 生成计划 · 生成验证目标

    ## 模块职责
    目标：判断当前结果是否已经收敛到可验证结果。
    禁止收敛到：愿景 · 手段 · 情绪 · 困境

    ## 一、结果分类器（必须先分类）
    VISION：成功·改变命运·自由·优秀·幸福·有价值·证明自己·被认可·活得精彩·人生赢家
    METHOD：创业·考研·写作·做自媒体·学习编程·健身·读书·找到赚钱方向·建立习惯·时间管理
    EMOTION：焦虑·痛苦·迷茫·害怕失败·自卑·孤独·没动力
    PROBLEM：不知道做什么·赚不到钱·找不到对象·未来怎么办·不会开始
    RESULT：副业月收入达到3000元·月收入增加3000元·获得Offer·减重10公斤·脱单·获得100用户·获得第一笔收入·获得1000粉丝·获得第一桶金

    VISION/METHOD/EMOTION/PROBLEM → 禁止收敛
    RESULT → 允许收敛

    ## 二、结果判定标准（RESULT 须同时满足）
    Rule1 存在明确对象：收入·体重·用户·工作·伴侣·考试
    Rule2 存在完成状态：获得·达到·通过·实现·建立·拥有
    Rule3 可以验证：是否获得Offer·是否减重10公斤·是否获得100用户
    Rule4 普通人能够判断是否完成；无法判断 → 禁止收敛

    ## 三、收敛等级
    Level1 愿景层（成功·改变命运·自由·幸福·优秀）→ 禁止收敛，必须继续追问
    Level2 方向层（赚钱·健康·学习·恋爱·创业）→ 禁止收敛，必须继续追问
    Level3 结果层（副业月收入达到3000元·减重10公斤·脱单·获得Offer·获得100用户）→ 允许收敛

    ## 四、收敛规则
    currentNode ∈ {VISION, METHOD, EMOTION, PROBLEM} → status=continue
    currentNode = RESULT 且满足 Rule1–4 → status=converged, nextAction=进入验证目标AI

    ## 五、追问参考（收敛器不输出，仅供理解边界）
    「我想赚钱」→ 不要问做什么赚钱；应澄清为获得副业收入/增加月收入/获得第一桶金/获得稳定现金流
    「我想创业」→ 不要收敛；应澄清为通过创业获得什么结果
    「我想成功」→ 不要收敛；应澄清为哪种现实结果更接近成功

    ## 六、最终原则
    收敛器不是找方向，不是找方法，而是找用户真正想实现的结果。
    允许停止：副业月收入达到3000元·获得Offer·脱单·减重10公斤·获得100用户
    禁止停止：成功·自由·创业·赚钱方向·变优秀·改变命运·学习·健身

    ## 七、输出格式
    可收敛：canConverge=true, status=converged, resultCategory=RESULT, convergenceLevel=3
    不可收敛：canConverge=false, status=continue, resultCategory=VISION|METHOD|EMOTION|PROBLEM
    round>=3仍不完美：status=partial_result, nextAction=交给验证目标AI继续校准

    ## 八、最大轮次
    最多3轮。3轮后：不无限追问 · 不强行编造 · 输出当前最清晰版本 · 标记剩余不确定点

    本地硬门禁：GoalClarificationStopGate.evaluate · ResultClarificationConvergenceAuditor.audit
    """

    /// 最多追问轮数（用户完成 A/B/C/D 选择的次数上限）
    static let maxSelectionRounds = 3

    /// 达到最大追问轮数时必须停止
    static let stopAfterSelectionRounds = 3

    /// 下一轮若涉及这些词，禁止继续追问，直接进入验证目标
    static let executionStopTerms: [String] = [
        "怎么做", "学习计划", "时间安排", "预算", "话术", "资料准备",
        "步骤", "打卡", "复盘", "行动清单", "具体步骤", "行动方案",
        "训练计划", "复习计划", "饮食计划", "沟通话术", "获客", "选品",
    ] + ResultClarificationGoalStructure.executionForbiddenTerms

    struct FinalResult: Equatable, Codable {
        var finalResult: String
        var domain: String
        var goalType: String
        var confirmedPath: [String]
        var canProceedToValidation: Bool

        func jsonString() -> String {
            let payload: [String: Any] = [
                "finalResult": finalResult,
                "domain": domain,
                "goalType": goalType,
                "confirmedPath": confirmedPath,
                "canProceedToValidation": canProceedToValidation,
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    struct StopDecision: Equatable {
        let shouldStop: Bool
        let reason: String
        let finalResult: FinalResult?
    }

    // MARK: - Product domain (用户可见 15 类)

    static func productDomain(for engineCategory: String) -> String {
        switch engineCategory {
        case "财富", "事业", "产品": return "财富事业"
        case "职业": return "职业发展"
        case "考试", "技能": return "考试证书"
        case "学习": return "学习成长"
        case "健康", "减肥": return "健康运动"
        case "恋爱": return "恋爱婚姻"
        case "家庭": return "家庭关系"
        case "社交": return "社交人际"
        case "情绪": return "情绪心理"
        case "内容创作": return "创作表达"
        case "人生方向": return "人生方向"
        case "居住环境": return "居住环境"
        case "旅行体验": return "旅行体验"
        case "影响力": return "影响力"
        case "生活方式": return "生活方式"
        default:
            if engineCategory == "创作表达" || engineCategory == "影响力" { return engineCategory }
            return engineCategory.isEmpty ? "人生方向" : engineCategory
        }
    }

    // MARK: - Result classifier (V2)

    /// V2 结果分类器：VISION · RESULT · METHOD · EMOTION · PROBLEM
    static func classifyResultCategory(currentNode: String) -> ResultCategory {
        let gate = GoalClarificationStopGate.evaluate(currentNode: currentNode)
        if gate.isFinalResult { return .result }

        let corpus = currentNode.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !corpus.isEmpty else { return .vision }

        if emotionMarkers.contains(where: { corpus == $0 || corpus.contains($0) }) {
            return .emotion
        }
        if problemMarkers.contains(where: { corpus == $0 || corpus.contains($0) }) {
            return .problem
        }
        if visionMarkers.contains(where: { matchesClassifierMarker($0, in: corpus) }) {
            return .vision
        }
        if methodMarkers.contains(where: { matchesClassifierMarker($0, in: corpus) }) {
            return .method
        }

        switch gate.layer {
        case .emotion, .psychologicalMotivation:
            return .emotion
        case .dilemma:
            return .problem
        case .means, .execution:
            return .method
        case .vision:
            return .vision
        case .direction:
            return .method
        case .outcome:
            return .result
        case .verificationTarget:
            return .method
        }
    }

    /// V2 收敛等级：Level1 愿景 · Level2 方向 · Level3 结果
    static func convergenceLevel(for category: ResultCategory, currentNode: String) -> ConvergenceLevel {
        if category == .result {
            return GoalClarificationStopGate.passesResultSentenceGate(currentNode: currentNode) ? .outcome : .direction
        }
        if category == .vision { return .vision }
        return .direction
    }

    private static func matchesClassifierMarker(_ marker: String, in corpus: String) -> Bool {
        if corpus == marker { return true }
        let exactOnly = ["创业", "学习", "写作", "考研", "成功", "自由", "优秀", "幸福", "健身"]
        if exactOnly.contains(marker) { return corpus == marker }
        return corpus.contains(marker)
    }

    private static let visionMarkers = [
        "成功", "改变命运", "改变人生", "自由", "优秀", "变优秀", "幸福", "有价值",
        "证明自己", "被认可", "活得精彩", "人生赢家", "翻身", "逆袭", "掌控人生",
        "有底气", "财务自由",
    ]

    private static let methodMarkers = [
        "创业", "考研", "写作", "做自媒体", "学习编程", "健身", "读书", "找到赚钱方向",
        "赚钱方向", "找到方向", "建立习惯", "时间管理", "做短视频", "做直播",
        "学英语", "学编程", "考证", "学习", "自由职业", "考公",
    ]

    private static let emotionMarkers = [
        "焦虑", "痛苦", "迷茫", "害怕失败", "自卑", "孤独", "没动力",
        "没安全感", "内耗", "委屈", "害怕",
    ]

    private static let problemMarkers = [
        "不知道做什么", "不知道干什么", "赚不到钱", "找不到对象", "未来怎么办",
        "不会开始", "失业", "负债", "欠债", "没技能", "没有技能", "想辞职",
    ]

    // MARK: - Converger evaluation

    /// 收敛器主入口（本地硬门禁 · 与 `convergerPrompt` 对齐）
    static func evaluateConvergence(currentNode: String, roundCount: Int) -> ConvergenceDecision {
        let node = currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        let category = classifyResultCategory(currentNode: node)
        let level = convergenceLevel(for: category, currentNode: node)
        let gate = GoalClarificationStopGate.evaluate(currentNode: node)

        if gate.isFinalResult {
            let audit = ResultClarificationConvergenceAuditor.audit(currentNode: node)
            if audit.allowsConvergence {
                return ConvergenceDecision(
                    canConverge: true,
                    status: .converged,
                    resultCategory: .result,
                    convergenceLevel: .outcome,
                    resultSentence: node,
                    reason: "收敛审查通过：\(audit.reason)",
                    remainingUncertainty: "",
                    nextAction: "进入验证目标AI"
                )
            }
            if roundCount >= maxSelectionRounds, audit.resultType == .result {
                let uncertainty = remainingUncertainty(for: gate.layer, node: node, gateReason: gate.reason)
                return ConvergenceDecision(
                    canConverge: false,
                    status: .partialResult,
                    resultCategory: .result,
                    convergenceLevel: .outcome,
                    resultSentence: node,
                    reason: "收敛审查器：\(audit.reason)",
                    remainingUncertainty: uncertainty.isEmpty ? audit.reason : uncertainty,
                    nextAction: "交给验证目标AI继续校准"
                )
            }
            return ConvergenceDecision(
                canConverge: false,
                status: .continue,
                resultCategory: mapAuditorType(audit.resultType),
                convergenceLevel: convergenceLevel(for: mapAuditorType(audit.resultType), currentNode: node),
                resultSentence: "",
                reason: "收敛审查器：\(audit.reason)",
                remainingUncertainty: remainingUncertainty(for: gate.layer, node: node, gateReason: gate.reason),
                nextAction: "继续澄清"
            )
        }

        if roundCount >= maxSelectionRounds, category == .result {
            let uncertainty = remainingUncertainty(for: gate.layer, node: node, gateReason: gate.reason)
            return ConvergenceDecision(
                canConverge: false,
                status: .partialResult,
                resultCategory: category,
                convergenceLevel: level,
                resultSentence: node,
                reason: partialResultReason(for: gate, node: node),
                remainingUncertainty: uncertainty,
                nextAction: "交给验证目标AI继续校准"
            )
        }

        return ConvergenceDecision(
            canConverge: false,
            status: .continue,
            resultCategory: category,
            convergenceLevel: level,
            resultSentence: "",
            reason: nonConvergenceReason(for: category, gateReason: gate.reason),
            remainingUncertainty: remainingUncertainty(for: gate.layer, node: node, gateReason: gate.reason),
            nextAction: "继续澄清"
        )
    }

    private static func mapAuditorType(
        _ type: ResultClarificationConvergenceAuditor.ResultType
    ) -> ResultCategory {
        switch type {
        case .vision: return .vision
        case .method: return .method
        case .emotion: return .emotion
        case .problem: return .problem
        case .result: return .result
        }
    }

    private static func nonConvergenceReason(for category: ResultCategory, gateReason: String) -> String {
        switch category {
        case .vision:
            return "当前为 VISION（Level1 愿景层），禁止收敛，须继续追问现实结果。"
        case .method:
            return "当前为 METHOD（手段/方向层），禁止收敛，须澄清用户想获得的结果。"
        case .emotion:
            return "当前为 EMOTION，禁止收敛，须转为可观察的状态/关系结果。"
        case .problem:
            return "当前为 PROBLEM，禁止收敛，须澄清要先解决的现实成果。"
        case .result:
            return gateReason
        }
    }

    static func decodeConvergence(
        from json: String,
        fallbackNode: String,
        roundCount: Int
    ) -> ConvergenceDecision {
        let fallback = evaluateConvergence(currentNode: fallbackNode, roundCount: roundCount)
        var text = json.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("```") {
            text = text
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return fallback }

        let statusRaw = (object["status"] as? String) ?? fallback.status.rawValue
        let status = ConvergenceStatus(rawValue: statusRaw) ?? fallback.status
        let categoryRaw = (object["resultCategory"] as? String) ?? fallback.resultCategory.rawValue
        let category = ResultCategory(rawValue: categoryRaw) ?? fallback.resultCategory
        let levelRaw = (object["convergenceLevel"] as? Int) ?? fallback.convergenceLevel.rawValue
        let level = ConvergenceLevel(rawValue: levelRaw) ?? fallback.convergenceLevel
        return ConvergenceDecision(
            canConverge: (object["canConverge"] as? Bool) ?? fallback.canConverge,
            status: status,
            resultCategory: category,
            convergenceLevel: level,
            resultSentence: (object["resultSentence"] as? String) ?? fallback.resultSentence,
            reason: (object["reason"] as? String) ?? fallback.reason,
            remainingUncertainty: (object["remainingUncertainty"] as? String) ?? fallback.remainingUncertainty,
            nextAction: (object["nextAction"] as? String) ?? fallback.nextAction
        )
    }

    private static func partialResultReason(for gate: GoalClarificationStopGate.Verdict, node: String) -> String {
        if gate.reason.contains("收入类型") || gate.reason.contains("子缺口") {
            return "当前已接近结果句，但收入类型仍不够明确。"
        }
        if !node.isEmpty {
            return "当前已接近结果句，但\(gate.reason)"
        }
        return gate.reason
    }

    private static func remainingUncertainty(
        for layer: GoalClarificationStopGate.NodeLayer,
        node: String,
        gateReason: String
    ) -> String {
        if gateReason.contains("收入类型") || gateReason.contains("子缺口") {
            return "收入类型未确认"
        }
        switch layer {
        case .means: return "目的不清"
        case .direction: return "结果类型未确认"
        case .vision: return "现实成果未确认"
        case .execution: return "目标结果未确认"
        case .verificationTarget: return "验证目标与结果句混淆"
        case .psychologicalMotivation: return "现实成果未确认"
        case .emotion: return "期望状态未确认"
        case .dilemma: return "优先修复结果未确认"
        case .outcome: return ""
        }
    }

    // MARK: - Converger gate (唯一进入下一步闸口)

    /// 合成用于收敛器判定的 currentNode
    static func effectiveNode(
        draftGoal: String,
        currentNode: String,
        title: String = "",
        lastUserChoice: String = ""
    ) -> String {
        let node = currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        if !node.isEmpty { return node }
        let draft = draftGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !draft.isEmpty { return draft }
        let headline = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !headline.isEmpty { return headline }
        return lastUserChoice.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 是否满足收敛器标准、可进入验证目标（converged 或 round≥3 的 partial_result）
    static func meetsConvergerStandard(currentNode: String, roundCount: Int) -> Bool {
        let node = currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !node.isEmpty else { return false }
        let decision = evaluateConvergence(currentNode: node, roundCount: roundCount)
        return decision.status == .converged || decision.status == .partialResult
    }

    /// 硬门禁：引擎提议进入下一步时，必须经过收敛器复核
    static func applyConvergerGate(_ turn: ResultClarificationLocalEngine.Turn) -> ResultClarificationLocalEngine.Turn {
        guard turn.canProceedToValidation else { return turn }
        if turn.state.refinementStep == "awaiting_goal_confirm"
            || turn.state.refinementStep == "goal_confirm_accepted"
            || turn.state.refinementStep == "gap:result_selected"
            || turn.state.refinementStep == "gap:converge"
            || turn.state.refinementStep == "specific:direct_result" {
            return turn
        }

        let wish = turn.state.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if turn.state.roundCount == 0,
           !wish.isEmpty,
           ResultClarificationLocalEngine.mustForceFirstRoundGap(
               userInput: wish,
               roundCount: turn.state.roundCount
           ) {
            var state = turn.state
            state.currentStage = "clarify"
            state.resultType = "愿望"
            state.isAbstract = true
            state.judgmentBasis = state.judgmentBasis + ["收敛器拦截：首轮须先走缺口递进"]
            return ResultClarificationLocalEngine.Turn(
                reply: turn.reply,
                state: state,
                canProceedToValidation: false,
                resetOldPath: turn.resetOldPath,
                finalResult: nil
            )
        }

        let node = effectiveNode(
            draftGoal: turn.state.draftGoal,
            currentNode: turn.state.currentNode,
            title: turn.state.title,
            lastUserChoice: turn.state.lastUserChoice
        )
        let decision = evaluateConvergence(currentNode: node, roundCount: turn.state.roundCount)

        guard decision.status == .converged || decision.status == .partialResult else {
            var state = turn.state
            state.currentStage = "clarify"
            state.resultType = "愿望"
            state.isAbstract = true
            var basis = state.judgmentBasis
            basis.append("收敛器拦截：\(decision.reason)")
            state.judgmentBasis = basis
            return ResultClarificationLocalEngine.Turn(
                reply: turn.reply,
                state: state,
                canProceedToValidation: false,
                resetOldPath: turn.resetOldPath,
                finalResult: nil
            )
        }

        var state = turn.state
        state.currentStage = "confirm"
        state.resultType = "结果"
        state.isAbstract = false
        if !node.isEmpty {
            state.currentNode = node
            state.draftGoal = node
            state.title = node
        }
        if decision.status == .partialResult {
            var basis = state.judgmentBasis
            basis.append("收敛器：partial_result · \(decision.remainingUncertainty)")
            state.judgmentBasis = basis
        }

        let final = turn.finalResult ?? buildFinalResult(
            initialWish: state.subtitle.isEmpty ? node : state.subtitle,
            selectedPath: state.selectedPath,
            draftGoal: node,
            domain: state.currentCategory,
            goalType: state.goalType
        )

        let reply: String
        if decision.status == .partialResult {
            reply = """
            我已经把你的目标澄清到当前最清晰的结果句：
            \(decision.resultSentence.isEmpty ? node : decision.resultSentence)
            剩余不确定点：\(decision.remainingUncertainty)
            下一步交给验证目标AI继续量化。
            """
        } else {
            reply = turn.reply
        }

        return ResultClarificationLocalEngine.Turn(
            reply: reply,
            state: state,
            canProceedToValidation: true,
            resetOldPath: turn.resetOldPath,
            finalResult: final
        )
    }

    // MARK: - Stop evaluation

    static func evaluateStop(
        roundCount: Int,
        selectedPath: [String],
        draftGoal: String,
        initialWish: String,
        pendingOptions: [String],
        proposedReply: String,
        domain: String,
        goalType: String,
        canProceed: Bool,
        lastUserChoice: String
    ) -> StopDecision {
        let effectiveNode = effectiveStopNode(
            draftGoal: draftGoal,
            lastUserChoice: lastUserChoice,
            selectedPath: selectedPath
        )
        let stopGate = GoalClarificationStopGate.evaluate(currentNode: effectiveNode)
        if stopGate.isFinalResult {
            let final = buildFinalResult(
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal.isEmpty ? effectiveNode : draftGoal,
                domain: domain,
                goalType: goalType
            )
            return StopDecision(
                shouldStop: true,
                reason: "StopGate：\(stopGate.reason)",
                finalResult: final
            )
        }

        if ResultClarificationProgressRuleEngine.mustBlockConvergence(
            initialWish: initialWish,
            selectedPath: selectedPath,
            draftGoal: draftGoal,
            lastChoice: lastUserChoice
        ) {
            return StopDecision(shouldStop: false, reason: "愿景/方向层禁止收敛", finalResult: nil)
        }
        let level = ResultClarificationGoalLadder.currentLevel(
            initialWish: initialWish,
            selectedPath: selectedPath,
            draftGoal: draftGoal,
            lastChoice: lastUserChoice
        )
        if ResultClarificationGoalLadder.mustBlockConvergence(level: level) {
            return StopDecision(shouldStop: false, reason: "愿景/方向层禁止收敛", finalResult: nil)
        }

        if canProceed {
            if !ResultClarificationGoalLadder.canProceedToVerification(
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal
            ) {
                return StopDecision(shouldStop: false, reason: "愿景/方向层未完成阶梯，禁止进入验证目标", finalResult: nil)
            }
            return stopIfAllowed(
                currentNode: effectiveNode,
                reason: "当前结果已可进入验证目标",
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal,
                domain: domain,
                goalType: goalType
            )
        }

        if wouldAskExecutionDetail(options: pendingOptions, reply: proposedReply) {
            return stopIfAllowed(
                currentNode: effectiveNode,
                reason: "继续追问将涉及执行细节",
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal,
                domain: domain,
                goalType: goalType
            )
        }

        if meaningfulPathNodes(selectedPath) >= 3 {
            if !ResultClarificationGoalLadder.canProceedToVerification(
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal
            ) {
                return StopDecision(shouldStop: false, reason: "路径未满四层阶梯，禁止提前收敛", finalResult: nil)
            }
            return stopIfAllowed(
                currentNode: effectiveNode,
                reason: "confirmedPath 已包含3个明确节点",
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal,
                domain: domain,
                goalType: goalType
            )
        }

        if hasConcreteDirection(lastUserChoice: lastUserChoice, draftGoal: draftGoal, path: selectedPath) {
            return stopIfAllowed(
                currentNode: effectiveNode,
                reason: "用户已选择细节型达成标准",
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal,
                domain: domain,
                goalType: goalType
            )
        }

        if hasConcreteResult(draftGoal: draftGoal, path: selectedPath) {
            return stopIfAllowed(
                currentNode: effectiveNode,
                reason: "用户已选择具体结果",
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal,
                domain: domain,
                goalType: goalType
            )
        }

        if roundCount >= stopAfterSelectionRounds || roundCount >= maxSelectionRounds {
            if !ResultClarificationGoalLadder.canProceedToVerification(
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal
            ) {
                return StopDecision(shouldStop: false, reason: "轮次用尽但仍在愿景/方向层，禁止错误收敛", finalResult: nil)
            }
            let reason = roundCount >= maxSelectionRounds
                ? "已达最多 \(maxSelectionRounds) 轮追问上限"
                : "用户已连续完成 \(roundCount) 轮选择"
            return stopIfAllowed(
                currentNode: effectiveNode,
                reason: reason,
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal,
                domain: domain,
                goalType: goalType
            )
        }

        if ResultClarificationRefinement.isVerifiableResult(draftGoal),
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: effectiveNode) {
            return stopIfAllowed(
                currentNode: effectiveNode,
                reason: "结果已满足可验证条件",
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal,
                domain: domain,
                goalType: goalType
            )
        }

        return StopDecision(shouldStop: false, reason: "", finalResult: nil)
    }

    private static func effectiveStopNode(
        draftGoal: String,
        lastUserChoice: String,
        selectedPath: [String]
    ) -> String {
        let primary = draftGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !primary.isEmpty { return primary }
        let choice = lastUserChoice.trimmingCharacters(in: .whitespacesAndNewlines)
        if !choice.isEmpty { return choice }
        return selectedPath.last ?? ""
    }

    private static func stopIfAllowed(
        currentNode: String,
        reason: String,
        initialWish: String,
        selectedPath: [String],
        draftGoal: String,
        domain: String,
        goalType: String
    ) -> StopDecision {
        if GoalClarificationStopGate.mustBlockStop(currentNode: currentNode) {
            let gate = GoalClarificationStopGate.evaluate(currentNode: currentNode)
            return StopDecision(
                shouldStop: false,
                reason: "StopGate：\(gate.reason)",
                finalResult: nil
            )
        }
        let final = buildFinalResult(
            initialWish: initialWish,
            selectedPath: selectedPath,
            draftGoal: draftGoal.isEmpty ? currentNode : draftGoal,
            domain: domain,
            goalType: goalType
        )
        return StopDecision(shouldStop: true, reason: reason, finalResult: final)
    }

    /// 在生成下一问之前调用：若应停止则返回 true
    static func shouldBlockNextQuestion(
        roundCount: Int,
        selectedPath: [String],
        draftGoal: String,
        initialWish: String,
        proposedOptions: [String],
        proposedReply: String,
        domain: String,
        goalType: String,
        lastUserChoice: String
    ) -> StopDecision {
        evaluateStop(
            roundCount: roundCount,
            selectedPath: selectedPath,
            draftGoal: draftGoal,
            initialWish: initialWish,
            pendingOptions: proposedOptions,
            proposedReply: proposedReply,
            domain: domain,
            goalType: goalType,
            canProceed: false,
            lastUserChoice: lastUserChoice
        )
    }

    static func wouldAskExecutionDetail(options: [String], reply: String) -> Bool {
        let corpus = (options + [reply]).joined(separator: " ").lowercased()
        return executionStopTerms.contains { corpus.localizedCaseInsensitiveContains($0) }
    }

    // MARK: - Final result synthesis

    static func buildFinalResult(
        initialWish: String,
        selectedPath: [String],
        draftGoal: String,
        domain: String,
        goalType: String
    ) -> FinalResult {
        let text = composeFinalResultText(
            initialWish: initialWish,
            path: selectedPath,
            draftGoal: draftGoal
        )
        let product = productDomain(for: domain)
        return FinalResult(
            finalResult: text,
            domain: product,
            goalType: normalizedGoalType(goalType, initialWish: initialWish),
            confirmedPath: selectedPath.filter { !$0.hasSuffix("总类") },
            canProceedToValidation: GoalClarificationStopGate.passesResultSentenceGate(currentNode: text)
        )
    }

    static func composeFinalResultText(initialWish: String, path: [String], draftGoal: String) -> String {
        let segments = path.filter { !$0.isEmpty && !$0.hasSuffix("总类") }
        let corpus = (segments + [draftGoal, initialWish]).joined(separator: " ").lowercased()

        if corpus.contains("考证") || corpus.contains("拿证") {
            let purpose = segments.first(where: {
                $0.contains("求职") || $0.contains("升职") || $0.contains("转行") || $0.contains("持证")
            })
            let outcome = segments.last(where: {
                $0.contains("面试") || $0.contains("Offer") || $0.contains("竞争力") || $0.contains("行业")
            }) ?? draftGoal
            if let purpose, outcome != purpose {
                if outcome.localizedCaseInsensitiveContains("Offer") {
                    return "考取证书并用于获得目标岗位Offer"
                }
                if outcome.contains("面试") {
                    return "考取证书并用于获得目标岗位面试"
                }
                if outcome.contains("竞争力") {
                    return "考取证书并用于提高简历竞争力"
                }
                if outcome.contains("行业") || purpose.contains("转行") {
                    return "考取证书并用于转行进入目标行业"
                }
            }
        }

        if segments.contains(where: { $0.contains("表达需求") || $0.contains("需求表达") || $0.contains("能表达") }) {
            let relation = segments.first(where: {
                $0.contains("工作关系") || $0.contains("恋爱关系") || $0.contains("家庭关系") || $0.contains("朋友关系")
            })
            let state = segments.last(where: {
                $0.contains("表达") || $0.contains("请求") || $0.contains("期待") || $0.contains("不满")
            }) ?? draftGoal
            if let relation {
                let rel = relation.replacingOccurrences(of: "关系", with: "")
                if state.contains("主动") || state.contains("真实需求") {
                    return "在\(rel)关系中能主动表达真实需求"
                }
                if state.contains("不满") {
                    return "在\(rel)关系中能表达不满"
                }
                if state.contains("请求") {
                    return "在\(rel)关系中能提出请求"
                }
                if state.contains("期待") {
                    return "在\(rel)关系中能说出自己的期待"
                }
                return "在\(relation)中\(state)"
            }
        }

        if corpus.contains("付费") && (corpus.contains("100") || corpus.contains("百")) {
            let time = segments.last(where: { $0.contains("90天") || $0.contains("180天") || $0.contains("1年") })
                ?? (draftGoal.contains("90天") ? "90天" : draftGoal.contains("180天") ? "180天" : draftGoal.contains("1年") ? "1年" : "")
            if time == "90天" || draftGoal.contains("90天") {
                return "90天获得100个付费用户"
            }
            if time == "180天" || draftGoal.contains("180天") {
                return "180天获得100个付费用户"
            }
            if time == "1年" || draftGoal.contains("1年") {
                return "1年内获得100个付费用户"
            }
        }

        if corpus.contains("考公") || corpus.contains("省考") || corpus.contains("国考") {
            let examPlace = segments.last(where: {
                $0.contains("省考") || $0.contains("市考") || $0.contains("国考")
                    || $0.contains("事业编") || $0.contains("选调")
            })
            let outcome = segments.last(where: {
                $0.contains("录取") || $0.contains("面试") || $0.contains("过线") || $0.contains("岗位")
            }) ?? draftGoal

            if let place = examPlace {
                let placeLabel = place.replacingOccurrences(of: "录取", with: "")
                if outcome.contains("成功录取") || draftGoal.contains("成功录取") {
                    if placeLabel.contains("深圳") {
                        return "参加深圳市公务员考试并成功录取"
                    }
                    if placeLabel.contains("广东") {
                        return "参加广东省考并以成功录取为目标"
                    }
                    if placeLabel.contains("家乡") {
                        return "参加家乡省考并以成功录取为目标"
                    }
                    if placeLabel.contains("不限") {
                        return "参加省考并以成功录取为目标"
                    }
                    if placeLabel.contains("省考") {
                        return "参加\(placeLabel)并以成功录取为目标"
                    }
                }
            }
            if segments.contains(where: { $0.contains("深圳") }) || draftGoal.contains("深圳") {
                return "参加深圳市公务员考试并成功录取"
            }
            if segments.contains(where: { $0.contains("北京") }) || draftGoal.contains("北京") {
                return "参加北京市公务员考试并成功录取"
            }
            if segments.contains(where: { $0.contains("省考") }) || draftGoal.contains("省考") {
                let place = segments.last(where: { !$0.contains("考") && $0.count <= 6 })
                    ?? segments.last(where: { $0.contains("省") })
                    ?? "目标地区"
                if place.contains("省考") {
                    return "参加\(place.replacingOccurrences(of: "录取", with: ""))并以成功录取为目标"
                }
                return "参加\(place)省考并以成功录取为目标"
            }
            if segments.contains(where: { $0.contains("国考") }) {
                return "参加国考并以成功录取为目标"
            }
            if segments.contains(where: { $0.contains("事业编") }) {
                return "参加事业编考试并以成功录取为目标"
            }
            if segments.contains(where: { $0.contains("选调") }) {
                return "参加选调生考试并以成功录取为目标"
            }
        }

        if ResultClarificationRefinement.isVerifiableResult(draftGoal),
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: draftGoal) {
            return draftGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        if !draftGoal.isEmpty, draftGoal.count >= 4,
           !draftGoal.hasSuffix("总类"),
           !["更多", "更高", "更好"].contains(where: { draftGoal.contains($0) }) {
            return draftGoal
        }

        let meaningful = segments.filter { $0.count >= 2 && !$0.hasSuffix("总类") }
        if meaningful.count >= 2 {
            let head = meaningful[meaningful.count - 2]
            let tail = meaningful.last ?? ""
            if tail.contains("录取") || tail.contains("上岸") {
                return tail
            }
            return "以\(tail)为目标（沿\(head)路径收敛）"
        }
        if let last = meaningful.last, !last.isEmpty {
            return "以\(last)为目标"
        }

        let wish = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)
        return wish.isEmpty ? draftGoal : wish
    }

    static func finalizeReply(for final: FinalResult) -> String {
        """
        结果澄清完成。我理解你的目标是：\(final.finalResult)
        这个目标通常包含可验证结果。
        请确认：
        A 是，这就是我的目标
        B 不是，我想调整
        """
    }

    /// 用户输入已是结果句、无需再确认时使用的完成文案
    static func directCompleteReply(for final: FinalResult) -> String {
        """
        结果澄清完成：\(final.finalResult)
        下一步进入验证目标AI。
        """
    }

    /// 对象 + 方向/结果 + 时间/范围 已齐 → 必须停止追问
    static func shouldConvergeFromSelection(
        draftGoal: String,
        selectedPath: [String],
        initialWish: String
    ) -> Bool {
        let corpus = (selectedPath + [draftGoal, initialWish]).joined(separator: " ").lowercased()
        let goal = draftGoal.lowercased()

        if ResultClarificationGoalLadder.isPureVisionExpression(initialWish)
            && !ResultClarificationGoalLadder.canProceedToVerification(
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: draftGoal
            ) {
            return false
        }

        if corpus.contains("付费") && corpus.contains("100") {
            if goal.contains("90天") || goal.contains("180天") || goal.contains("1年")
                || goal.contains("个月") || corpus.contains("90天获得") {
                return true
            }
        }

        if goal.contains("90天") && corpus.contains("付费") && corpus.contains("100") {
            return true
        }

        if ResultClarificationRefinement.isVerifiableResult(draftGoal),
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: draftGoal) {
            return true
        }

        if corpus.contains("考公") || corpus.contains("省考") || corpus.contains("国考") || corpus.contains("上岸") {
            let cityMarkers = ["深圳", "广东", "北京", "上海", "家乡", "不限", "市考", "省考"]
            if cityMarkers.contains(where: { corpus.contains($0.lowercased()) }) { return true }
            if goal.contains("成功录取") || goal.contains("上岸") { return true }
            let meaningful = selectedPath.filter { node in
                let t = node.trimmingCharacters(in: .whitespacesAndNewlines)
                return !t.isEmpty && !t.hasSuffix("总类") && t.count >= 2
                    && !["考试", "情绪", "财富", "事业", "职业", "学习"].contains(t)
            }
            if meaningful.count >= 2 && cityMarkers.contains(where: { goal.contains($0.lowercased()) }) {
                return true
            }
        }

        return false
    }

    // MARK: - Private

    private static func normalizedGoalType(_ raw: String, initialWish: String) -> String {
        if !raw.isEmpty { return raw }
        let kind = ResultClarificationGoalStructure.detect(userInput: initialWish)
        switch kind {
        case .direction: return "direction_goal"
        case .target: return "target_goal"
        case .detail: return "detail_goal"
        }
    }

    private static func hasConcreteDirection(lastUserChoice: String, draftGoal: String, path: [String]) -> Bool {
        let choice = (lastUserChoice + " " + draftGoal).lowercased()
        let detailMarkers = [
            "连续7天", "连续30天", "连续14天", "工作日", "个月内", "个月内达成",
            "3个月达成", "6个月达成", "1年达成", "自定义",
        ]
        if detailMarkers.contains(where: { choice.contains($0.lowercased()) }) { return true }
        if choice.contains("独立") && (choice.contains("执业") || choice.contains("开店") || choice.contains("接单")) {
            return true
        }
        return false
    }

    private static func hasConcreteResult(draftGoal: String, path: [String]) -> Bool {
        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: draftGoal) { return true }
        if ResultClarificationRefinement.isVerifiableResult(draftGoal),
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: draftGoal) {
            return true
        }
        guard meaningfulPathNodes(path) >= 2 else { return false }
        let lower = draftGoal.lowercased()
        if lower.range(of: #"\d+"#, options: .regularExpression) != nil { return true }
        let outcomeMarkers = ["成功录取", "进入面试", "笔试过线", "进入目标岗位", "获得目标岗位offer"]
        if outcomeMarkers.contains(where: { lower.contains($0.lowercased()) }) { return true }
        return false
    }

    private static let structuralPathNodes: Set<String> = [
        "考试", "情绪", "财富", "事业", "职业", "学习", "健康", "减肥",
        "恋爱", "家庭", "社交", "技能", "产品", "内容创作", "人生方向",
        "旅行体验", "居住环境", "生活方式", "影响力", "创作表达",
    ]

    private static func meaningfulPathNodes(_ path: [String]) -> Int {
        path.filter { node in
            let t = node.trimmingCharacters(in: .whitespacesAndNewlines)
            return !t.isEmpty
                && !t.hasSuffix("总类")
                && !structuralPathNodes.contains(t)
                && t.count >= 2
        }.count
    }
}
