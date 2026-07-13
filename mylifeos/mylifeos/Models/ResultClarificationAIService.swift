//
//  ResultClarificationAIService.swift
//  mylifeos
//
//  蓝图 · 结果澄清 AI V4：目标导航 → 结果精炼 → 结果确认 → 验证目标。
//

import Foundation

enum ResultClarificationAIService {
    /// 用户确认准确度：A 完全正确 … D 不正确
    enum AccuracyLevel: String, CaseIterable, Codable {
        case a = "A"
        case b = "B"
        case c = "C"
        case d = "D"

        var title: String {
            switch self {
            case .a: return "完全正确（90%-100%）"
            case .b: return "基本正确（70%-90%）"
            case .c: return "部分正确（50%-70%）"
            case .d: return "不正确（0%-50%）"
            }
        }
    }

    /// B 选项 · 优先调整的部分
    enum AdjustPart: String, CaseIterable, Codable {
        case northStar
        case mainLine
        case deferList

        var label: String {
            switch self {
            case .northStar: return "当前结果"
            case .mainLine: return "结果描述"
            case .deferList: return "暂时放下"
            }
        }
    }

    struct ClarifiedResult: Equatable, Codable {
        /// 输入分类：愿望 / 方向 / 项目 / 手段 / 结果
        var resultType: String = ""
        /// 【当前结果】用户当前真正想实现的结果
        var title: String = ""
        /// 【结果描述】对当前结果的具体说明
        var subtitle: String = ""
        /// 【为什么选择它】
        var motivation: String = ""
        /// 【暂时放下】未来 90 天暂不推进的目标
        var deferList: String = ""
        /// 当前主线所属一级分类，例如：产品 / 考试 / 财富
        var currentCategory: String = ""
        /// 梦想停车场：不参与当前蓝图，只暂存其他方向
        var candidateLines: [String] = []
        /// 等待用户选择 A/B/C 的新方向
        var pendingNewLine: String = ""
        var pendingNewCategory: String = ""
        /// 【AI判断依据】
        var judgmentBasis: [String] = []
        /// 【准确度确认】AI 认为匹配程度（如「基本匹配，约 75%」）
        var aiConfidenceHint: String = ""
        var isAbstract: Bool = true
        /// 用户已确认最终结果
        var isUserConfirmed: Bool = false
        /// V4：navigation | clarify | confirm
        var currentStage: String = ""
        /// V4：导航/精炼中的工作结果（确认前）
        var draftGoal: String = ""
        /// V4：精炼链步骤键，如 wealth.metric
        var refinementStep: String = ""
        /// V4：上一轮 A/B/C/D 选项文案（供字母解析）
        var pendingOptions: [String] = []
        /// V4：当前歧义树节点（如「财富总类」「存款更多」）
        var currentNode: String = ""
        /// V4：用户已选路径（只增不减，禁止回退重分类）
        var selectedPath: [String] = []
        /// 五层状态机：A/B/C/D 选择轮次
        var roundCount: Int = 0
        /// 五层状态机：规则引擎节点类型
        var goalType: String = ""
        /// 五层状态机：上一轮用户选择文案
        var lastUserChoice: String = ""
        /// 五层状态机：当前领域追问树 ID
        var currentTree: String = ""
        /// Goal Session Manager：锁定目标/领域/切换状态
        var goalSession: ResultClarificationGoalSessionManager.GoalSession = .init()
        /// 正在等待用户选择：继续 / 切换 / 新建
        var pendingGoalSwitch: Bool = false
        /// Native RCO bridge：真实页面当前结果澄清步骤。
        var currentStep: String?
        /// Native RCO bridge：上一轮输入由哪个 handler 消费，供状态链路审计。
        var consumedBy: String?

        /// 进入后续规划流时优先使用当前结果，否则回退结果描述。
        var mainLineForFlow: String {
            let result = title.trimmingCharacters(in: .whitespacesAndNewlines)
            if !result.isEmpty { return result }
            return subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    struct GuidedQuestion: Identifiable, Equatable {
        let id: String
        let title: String
        let subtitle: String
        let sfSymbol: String
        let accent: String
    }

    struct TurnResult: Equatable {
        let reply: String
        let clarifiedResult: ClarifiedResult
        let activeQuestionId: String?
        let questionRound: Int
        let canConfirm: Bool
        let answeredQuestionIds: Set<String>
        let outputReviewPassed: Bool
        let outputReviewFailures: [String]

        init(
            reply: String,
            clarifiedResult: ClarifiedResult,
            activeQuestionId: String?,
            questionRound: Int,
            canConfirm: Bool,
            answeredQuestionIds: Set<String>,
            outputReviewPassed: Bool = true,
            outputReviewFailures: [String] = []
        ) {
            self.reply = reply
            self.clarifiedResult = clarifiedResult
            self.activeQuestionId = activeQuestionId
            self.questionRound = questionRound
            self.canConfirm = canConfirm
            self.answeredQuestionIds = answeredQuestionIds
            self.outputReviewPassed = outputReviewPassed
            self.outputReviewFailures = outputReviewFailures
        }
    }

    /// 安全上限；V4 含导航+精炼+确认，允许多轮收敛
    static let maximumQuestionRounds = 8
    static let resultTokenOpen = "[[[RMP_CLARIFIED_RESULT:"
    static let resultTokenClose = "]]]"
    /// 单轮远程澄清硬超时；超时后走本地案例库兜底，避免长时间「思考中」
    private static let remoteTurnTimeoutNanoseconds: UInt64 = 1_200_000_000

    private static let clarificationURLSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 1.2
        config.timeoutIntervalForResource = 1.5
        config.waitsForConnectivity = false
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: config)
    }()

    static let guidedQuestions: [GuidedQuestion] = [
        .init(
            id: "identify_goals",
            title: "如果未来一年只能实现一个结果，你最希望实现什么？",
            subtitle: "识别用户当前所有目标",
            sfSymbol: "star.fill",
            accent: "green"
        ),
        .init(
            id: "focus_result",
            title: "你最希望看到什么具体变化？",
            subtitle: "聚焦结果",
            sfSymbol: "scope",
            accent: "yellow"
        ),
        .init(
            id: "defer_list",
            title: "如果未来90天只能推进一个结果，哪些目标你愿意暂时放下？",
            subtitle: "排除干扰项",
            sfSymbol: "minus.circle.fill",
            accent: "blue"
        ),
    ]

    static let openingMessage: String = """
    我是你的 AI 结果澄清官。
    我会先帮你找到真正想实现的结果，再逐项消除歧义（对象、指标、时间、口径），直到你能明确判断是否达成。

    请直接说：你最近最想实现的一件事是什么？
    """

    static var hasRemoteClarificationAPI: Bool {
        guard let key = APIConfig.resolvedAPIKey(for: .blueprint) else { return false }
        return !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private struct ChatPayload: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }

        let model: String
        let temperature: Double
        let messages: [Message]
        let response_format: [String: String]
        let max_tokens: Int
    }

    private struct ChatResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String?
            }

            let message: Message
        }

        let choices: [Choice]
    }

    private struct UnderstandingPayload: Decodable {
        let surfaceExpression: String?
        let possibleResult: String?
        let possibleMethod: String?
        let possibleMotivation: String?
    }

    private struct CandidateGoalPayload: Decodable {
        let id: String?
        let goal: String?
        let result: String?
        let why: String?
    }

    private struct RecommendedPayload: Decodable {
        let id: String?
        let goal: String?
        let result: String?
        let reason: String?
    }

    private struct NavigatorOptionPayload: Decodable {
        let id: String?
        let text: String?
    }

    private struct TurnPayload: Decodable {
        let reply: String?
        let currentNode: String?
        let nodeType: String?
        let question: String?
        let options: [NavigatorOptionPayload]?
        let recommendedOption: String?
        let expressionType: String?
        let currentStage: String?
        let clarifyQuestion: String?
        let recommended: String?
        let draftGoal: String?
        let reason: String?
        let needTranslation: Bool?
        let nextAction: String?
        let inputType: String?
        let originalInput: String?
        let userOriginalInput: String?
        let finalResult: String?
        let whyClear: String?
        let needsCaseLibrary: Bool?
        let primaryCategory: String?
        let secondaryCategory: String?
        let userStage: String?
        let methodCategory: String?
        let calibrationQuestion: String?
        let aiUnderstanding: UnderstandingPayload?
        let internalCandidateResults: [String]?
        let candidateResults: [CandidateGoalPayload]?
        let candidateGoals: [CandidateGoalPayload]?
        let aiRecommended: RecommendedPayload?
        let userCalibrationQuestion: String?
        let canProceedToValidation: Bool?
        let finalGoal: String?
        let whyFinal: String?
        let resultType: String?
        let currentResult: String?
        let current_result: String?
        let resultDescription: String?
        let result_description: String?
        let whyClarified: String?
        let why_clarified: String?
        let canProceed: Bool?
        let nextStep: String?
        let next_step: String?
        let clarifiedResult: ClarifiedPayload?
        let activeQuestionId: String?
        let canConfirm: Bool?
        let answeredQuestionIds: [String]?
    }

    private struct ClarifiedPayload: Decodable {
        let resultType: String?
        let title: String?
        let subtitle: String?
        let motivation: String?
        let deferList: String?
        let northStar: String?
        let mainLine: String?
        let currentResult: String?
        let current_result: String?
        let resultDescription: String?
        let result_description: String?
        let whyChosen: String?
        let why_chosen: String?
        let whyClarified: String?
        let why_clarified: String?
        let directionConclusion: String?
        let judgmentBasis: [String]?
        let aiConfidenceHint: String?
        let isAbstract: Bool?
        let canProceed: Bool?
    }

    private struct AdjustPayload: Decodable {
        let reply: String?
        let resultType: String?
        let currentResult: String?
        let current_result: String?
        let resultDescription: String?
        let result_description: String?
        let whyClarified: String?
        let why_clarified: String?
        let canProceed: Bool?
        let nextStep: String?
        let clarifiedResult: ClarifiedPayload?
    }

    private static let rolePrompt = ResultClarificationV4Prompt.rolePrompt

    // MARK: - Turn

    /// 五层闭环 · 同步本地路径（页面快速回复）
    nonisolated static func fiveLayerTurn(
        userMessage: String,
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>,
        initialWish: String,
        userTurnCount: Int
    ) -> TurnResult {
        if let routed = nativeRCOGate(
            userMessage: userMessage,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        ) {
            return routed
        }

        return ResultClarificationRemoteTurnPipeline.localOrchestratedTurn(
            userMessage: userMessage,
            initialWish: initialWish,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        )
    }

    /// Page-facing single entry for conversation turns.
    /// UI layers must call this wrapper instead of owning the legacy five-layer path.
    nonisolated static func rcoConversationTurn(
        userMessage: String,
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>,
        initialWish: String,
        userTurnCount: Int
    ) -> TurnResult {
        fiveLayerTurn(
            userMessage: userMessage,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            initialWish: initialWish,
            userTurnCount: userTurnCount
        )
    }

    /// Outcome-first 并行新入口：先生成“真正想实现的现实成果”画像，再把后续选择交还旧五层链路。
    nonisolated static func outcomeFirstTurn(
        userMessage: String,
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>,
        initialWish: String,
        userTurnCount: Int,
        history: [ExpeditionChatMessage] = []
    ) -> TurnResult {
        let trimmed = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        if let routed = nativeRCOGate(
            userMessage: trimmed,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        ) {
            return routed
        }

        let hasActiveLegacyFlow = ResultClarificationRefinement.hasActiveFlow(
            stage: priorResult.currentStage,
            pendingOptions: priorResult.pendingOptions,
            selectedPath: priorResult.selectedPath
        ) && priorResult.refinementStep != "outcome:first"
        let isChoice = ["A", "B", "C", "D", "E", "继续", "返回", "确认"]
            .contains(trimmed.uppercased())

        if hasActiveLegacyFlow || isChoice {
            return fiveLayerTurn(
                userMessage: trimmed,
                priorResult: priorResult,
                answeredQuestionIds: answeredQuestionIds,
                initialWish: initialWish,
                userTurnCount: userTurnCount
            )
        }

        let historyLines = history
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let seed = initialWish.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? trimmed
            : initialWish
        let profile = ResultClarificationOutcomeProfiler.profile(
            surfaceExpression: trimmed.isEmpty ? seed : trimmed,
            history: historyLines
        )

        var clarified = priorResult
        clarified.subtitle = seed
        clarified.motivation = profile.inferredDesire
        clarified.judgmentBasis = profile.evidence
        clarified.aiConfidenceHint = "置信度：\(profile.confidence)"
        clarified.draftGoal = profile.outcomeSentence
        clarified.currentNode = profile.outcomeSentence
        clarified.currentStage = profile.canRecommend ? "confirm" : "clarify"
        clarified.resultType = profile.canRecommend ? "结果" : "愿望"
        clarified.isAbstract = !profile.canRecommend
        clarified.pendingOptions = profile.canRecommend ? [] : profile.options
        clarified.refinementStep = profile.canRecommend ? "outcome:ready" : "outcome:first"
        clarified.goalType = "outcome_profile"
        clarified.selectedPath = [profile.surfaceExpression, profile.outcomeSentence]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if profile.canRecommend {
            clarified.title = profile.outcomeSentence
        }

        return TurnResult(
            reply: profile.reply,
            clarifiedResult: clarified,
            activeQuestionId: nil,
            questionRound: userTurnCount,
            canConfirm: profile.canRecommend,
            answeredQuestionIds: answeredQuestionIds,
            outputReviewPassed: true,
            outputReviewFailures: []
        )
    }

    /// 输出审查拦截后的页面兜底回复，避免 A/B/C/D 选择后聊天区空白。
    static func recoveryReply(
        for result: ClarifiedResult,
        userMessage: String = "",
        priorPendingOptions: [String] = []
    ) -> String {
        let menuOptions = !priorPendingOptions.isEmpty ? priorPendingOptions : result.pendingOptions
        let wish = result.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)

        if !menuOptions.isEmpty,
           let choice = ResultClarificationGlobalRules.resolveLetterSelection(
               message: userMessage,
               options: menuOptions
           ) {
            var priorLocal = NativeResultClarificationOrchestrator.localState(from: result)
            if priorLocal.pendingOptions.isEmpty {
                priorLocal.pendingOptions = menuOptions
            }
            if let turn = ResultClarificationGapProgressionEngine.processSelection(
                userMessage: userMessage,
                initialWish: wish.isEmpty ? result.mainLineForFlow : wish,
                prior: priorLocal
            ) {
                let advanced = turn.reply.trimmingCharacters(in: .whitespacesAndNewlines)
                if !advanced.isEmpty,
                   !ResultClarificationGlobalRules.optionsRepeatPrior(turn.state.pendingOptions, prior: menuOptions) {
                    return advanced
                }
            }

            if choice != "以上都不是" {
                let context = ResultClarificationNextStepMap.FollowUpContext(
                    currentDomain: result.currentCategory,
                    currentNode: choice,
                    confirmedPath: result.selectedPath,
                    lastUserChoice: choice,
                    lastOptions: menuOptions,
                    initialWish: wish.isEmpty ? result.mainLineForFlow : wish,
                    lastSelection: choice
                )
                if let plan = ResultClarificationResultCandidateGenerator.generate(
                    currentNode: choice,
                    context: context
                ), !ResultClarificationGlobalRules.optionsRepeatPrior(plan.options, prior: menuOptions) {
                    let letters = ["A", "B", "C", "D"]
                    let block = plan.options.prefix(letters.count).enumerated()
                        .map { "\(letters[$0.offset]) \($0.element)" }
                        .joined(separator: "\n")
                    return block.isEmpty ? plan.questionLead : "\(plan.questionLead)\n\(block)\n\(ResultClarificationGlobalRules.correctionOptionLine)"
                }
            }
        }

        if !menuOptions.isEmpty,
           let choice = ResultClarificationGlobalRules.resolveLetterSelection(
               message: userMessage,
               options: menuOptions
           ) {
            if choice == "以上都不是" {
                return ResultClarificationFallback.freeInputPrompt
            }
            return ResultClarificationGlobalRules.buildFallbackReply(
                currentNode: result.currentNode.isEmpty ? wish : result.currentNode
            )
        }

        let anchor = [
            result.currentNode,
            result.lastUserChoice,
            result.draftGoal,
            result.title,
            result.mainLineForFlow,
            result.subtitle,
        ]
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .first(where: { !$0.isEmpty }) ?? ""

        if !result.pendingOptions.isEmpty,
           ResultClarificationGlobalRules.resolveLetterSelection(message: userMessage, options: menuOptions) == nil {
            let letters = ["A", "B", "C", "D"]
            let block = result.pendingOptions.prefix(letters.count).enumerated()
                .map { "\(letters[$0.offset]) \($0.element)" }
                .joined(separator: "\n")
            let lead = anchor.isEmpty
                ? "我继续帮你澄清，你更想先推进哪一类结果？"
                : "关于「\(anchor)」，你更想先推进哪一类结果？"
            return block.isEmpty ? lead : "\(lead)\n\(block)\n\(ResultClarificationGlobalRules.correctionOptionLine)"
        }

        if let plan = ResultClarificationPrimaryDomainLibrary.plan(userInput: anchor.isEmpty ? "我想获得一个清晰结果" : anchor) {
            let letters = ["A", "B", "C", "D"]
            let block = plan.options.prefix(letters.count).enumerated()
                .map { "\(letters[$0.offset]) \($0.element)" }
                .joined(separator: "\n")
            return block.isEmpty ? plan.questionLead : "\(plan.questionLead)\n\(block)\n\(ResultClarificationGlobalRules.correctionOptionLine)"
        }

        return ResultClarificationGlobalRules.buildFallbackReply(currentNode: anchor)
    }

    nonisolated static func hardTimeoutTurn(
        userMessage: String,
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>,
        userTurnCount: Int
    ) -> TurnResult {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        if let routed = nativeRCOGate(
            userMessage: message,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        ) {
            return routed
        }

        var clarified = priorResult
        if clarified.subtitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            clarified.subtitle = message
        }
        if clarified.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           priorResult.pendingOptions.isEmpty {
            clarified.title = message
        }
        if clarified.currentStep == nil {
            clarified.currentStep = priorResult.pendingOptions.isEmpty
                ? "fallback_disambiguation"
                : "result_selecting"
        }
        clarified.consumedBy = "timeout_recovery_handler"
        clarified.judgmentBasis = priorResult.judgmentBasis + [
            "Native RCO：hard_timeout_recovered"
        ]

        let reply: String
        if !priorResult.pendingOptions.isEmpty {
            reply = "我先按当前选项继续。你可以直接回复 A/B/C/D，或者回复 E 自己说。"
        } else if !message.isEmpty {
            reply = "我收到这句：\(message)\n为了不让你一直等，我们先走本地澄清。请直接用一句话说你最想达成的具体结果，或者补一句更具体的判断标准。"
        } else {
            reply = "结果澄清师刚才响应太慢，我先切回本地澄清。请直接说一句你最想达成的具体结果。"
        }

        return TurnResult(
            reply: embedStateToken(reply: reply, clarified: clarified),
            clarifiedResult: clarified,
            activeQuestionId: nil,
            questionRound: userTurnCount,
            canConfirm: false,
            answeredQuestionIds: answeredQuestionIds
        )
    }

    nonisolated static func immediateRCOGate(
        userMessage: String,
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>,
        userTurnCount: Int
    ) -> TurnResult? {
        nativeRCOGate(
            userMessage: userMessage,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        )
    }

    nonisolated static func clarificationTurn(
        territoryName: String,
        history: [ExpeditionChatMessage],
        userMessage: String,
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>
    ) async -> TurnResult {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else {
            return TurnResult(
                reply: openingMessage,
                clarifiedResult: priorResult,
                activeQuestionId: nil,
                questionRound: history.filter { $0.role == "user" }.count,
                canConfirm: false,
                answeredQuestionIds: answeredQuestionIds
            )
        }

        let userTurnCount = history.filter { $0.role == "user" }.count + 1
        let initialWish = history
            .first(where: { $0.role == "user" })?
            .content
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? message

        if let routed = nativeRCOGate(
            userMessage: message,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        ) {
            return routed
        }

        return await ResultClarificationRemoteTurnPipeline.orchestratedTurn(
            territoryName: territoryName,
            userMessage: message,
            initialWish: initialWish,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        )
    }

    /// 旧版远程单轮澄清（保留供回归对比；页面已走五层编排）
    static func legacyClarificationTurn(
        territoryName: String,
        history: [ExpeditionChatMessage],
        userMessage: String,
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>
    ) async -> TurnResult {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else {
            return TurnResult(
                reply: openingMessage,
                clarifiedResult: priorResult,
                activeQuestionId: nil,
                questionRound: history.filter { $0.role == "user" }.count,
                canConfirm: false,
                answeredQuestionIds: answeredQuestionIds
            )
        }

        let userTurnCount = history.filter { $0.role == "user" }.count + 1
        if ResultClarificationRefinement.hasActiveFlow(
            stage: priorResult.currentStage,
            pendingOptions: priorResult.pendingOptions,
            selectedPath: priorResult.selectedPath
        ),
           isNewGoalExpression(message) {
            return resetForNewGoal(
                message,
                userTurnCount: userTurnCount,
                answeredQuestionIds: answeredQuestionIds
            )
        }

        if userTurnCount > maximumQuestionRounds {
            let goal = priorResult.draftGoal.isEmpty ? priorResult.mainLineForFlow : priorResult.draftGoal
            let finalized = priorResult
            let canEnd = !goal.isEmpty
                && priorResult.currentStage == "confirm"
                && ResultClarificationRefinement.isFullyRefined(goal)
            return TurnResult(
                reply: canEnd
                    ? "结果澄清完成。请查看下方目标澄清，确认是否与你的想法一致。"
                    : "我们已接近一个可验证的结果。请查看下方整理，或继续补充口径。",
                clarifiedResult: finalized,
                activeQuestionId: nil,
                questionRound: userTurnCount,
                canConfirm: canEnd,
                answeredQuestionIds: answeredQuestionIds
            )
        }

        // 首轮：具体但仍有歧义（如「一年赚100万」）→ 直接进入结果精炼
        if userTurnCount == 1, ResultClarificationRefinement.needsRefinement(message) {
            if let clarify = ResultClarificationRefinement.buildClarifyReply(for: message) {
                var clarified = priorResult
                clarified.subtitle = message
                applyV4Outcome(clarify, to: &clarified, initialWish: message)
                return TurnResult(
                    reply: clarify.reply,
                    clarifiedResult: clarified,
                    activeQuestionId: nil,
                    questionRound: userTurnCount,
                    canConfirm: false,
                    answeredQuestionIds: answeredQuestionIds
                )
            }
        }

        // 首轮必须秒回：价值观/歧义优先翻译，进入目标导航。
        if userTurnCount == 1 {
            if let nav = valueExpressionNavigation(for: message) {
                var clarified = priorResult
                clarified.resultType = "愿望"
                clarified.isAbstract = true
                let category = ResultClarificationClassifier.classify(userInput: message).primaryCategory
                seedNavigationState(
                    &clarified,
                    userMessage: message,
                    category: category.isEmpty ? "人生方向" : category,
                    options: nav.options,
                    nodeId: "nav:value",
                    rootNodeLabel: "价值观表达"
                )
                clarified.judgmentBasis = ["表达类型：TYPE_3 价值观表达", "阶段：目标导航"]
                return TurnResult(
                    reply: embedStateToken(reply: nav.reply, clarified: clarified),
                    clarifiedResult: clarified,
                    activeQuestionId: nil,
                    questionRound: userTurnCount,
                    canConfirm: false,
                    answeredQuestionIds: answeredQuestionIds
                )
            }
            if ResultClarificationClassifier.needsAmbiguityClarification(message),
               let ambiguity = ResultClarificationClassifier.ambiguityReply(for: message) {
                var clarified = priorResult
                clarified.subtitle = message
                if let templateMatch = ResultClarificationCaseLibrary.matchStandardTemplate(userInput: message) {
                    let cat = templateMatch.template.primaryCategory
                    let nodeId = ResultClarificationClarifyTree.entryNodeId(forInput: templateMatch.matchedInput)
                        ?? ResultClarificationRefinement.standardTemplateNodeId(
                            category: cat,
                            input: templateMatch.matchedInput
                        )
                    seedNavigationState(
                        &clarified,
                        userMessage: message,
                        category: cat,
                        options: templateMatch.template.options,
                        nodeId: nodeId,
                        rootNodeLabel: "\(cat)总类"
                    )
                    clarified.judgmentBasis = [
                        "标准通俗歧义节点：\(templateMatch.matchedInput)",
                        "currentNode：\(clarified.currentNode)",
                        "refinementStep：\(nodeId)",
                        ResultClarificationRefinement.pathInheritanceRule,
                    ]
                } else if let ambiguity = ResultClarificationClassifier.ambiguityClarification(for: message) {
                    seedNavigationState(
                        &clarified,
                        userMessage: message,
                        category: ambiguity.primaryCategory,
                        options: ambiguity.options,
                        nodeId: "amb:\(ambiguity.primaryCategory)",
                        rootNodeLabel: "\(ambiguity.primaryCategory)总类"
                    )
                } else {
                    clarified.currentStage = "navigation"
                }
                return TurnResult(
                    reply: embedStateToken(reply: ambiguity, clarified: clarified),
                    clarifiedResult: clarified,
                    activeQuestionId: nil,
                    questionRound: userTurnCount,
                    canConfirm: false,
                    answeredQuestionIds: answeredQuestionIds
                )
            }
            let classification = ResultClarificationClassifier.classify(userInput: message)
            if isValueExpression(message) || classification.primaryCategory == "人生方向" {
                if let nav = valueExpressionNavigation(for: message)
                    ?? genericExcellenceNavigation(for: message) {
                    var clarified = priorResult
                    clarified.subtitle = message
                    clarified.resultType = "愿望"
                    clarified.isAbstract = true
                    clarified.currentStage = "navigation"
                    clarified.pendingOptions = nav.options
                    clarified.judgmentBasis = ["表达类型：TYPE_3 价值观表达", "阶段：目标导航"]
                    return TurnResult(
                        reply: nav.reply,
                        clarifiedResult: clarified,
                        activeQuestionId: nil,
                        questionRound: userTurnCount,
                        canConfirm: false,
                        answeredQuestionIds: answeredQuestionIds
                    )
                }
            }
            return localTurn(
                territoryName: territoryName,
                userMessage: message,
                history: history,
                priorResult: priorResult,
                answeredQuestionIds: answeredQuestionIds,
                precomputedClassification: classification
            )
        }

        // navigation/clarify 阶段优先走本地歧义树，禁止 AI 把第一层选项当最终结果
        let initialWishForTurn = history
            .first(where: { $0.role == "user" })?
            .content
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? message
        let draftSource = priorResult.draftGoal.isEmpty ? priorResult.title : priorResult.draftGoal
        let activeStage = priorResult.currentStage.trimmingCharacters(in: .whitespacesAndNewlines)
        if ResultClarificationRefinement.hasActiveFlow(
            stage: priorResult.currentStage,
            pendingOptions: priorResult.pendingOptions,
            selectedPath: priorResult.selectedPath
        )
            || ["navigation", "clarify"].contains(activeStage),
           let outcome = ResultClarificationRefinement.processTurn(
               userMessage: message,
               priorDraftGoal: draftSource,
               priorStage: activeStage.isEmpty ? "navigation" : activeStage,
               priorRefinementStep: priorResult.refinementStep,
               priorPendingOptions: priorResult.pendingOptions,
               priorCurrentNode: priorResult.currentNode,
               priorSelectedPath: priorResult.selectedPath,
               initialWish: initialWishForTurn
           ) {
            return turnResultFromV4(
                outcome,
                prior: priorResult,
                initialWish: initialWishForTurn,
                userTurnCount: userTurnCount,
                answeredQuestionIds: answeredQuestionIds,
                history: history
            )
        }

        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else {
            return localTurn(
                territoryName: territoryName,
                userMessage: message,
                history: history,
                priorResult: priorResult,
                answeredQuestionIds: answeredQuestionIds
            )
        }

        let transcript = history
            .map { "\($0.role == "user" ? "用户" : "结果澄清师")：\($0.content)" }
            .joined(separator: "\n")

        let userHistory = history
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let caseLibraryAddon = buildCaseLibraryPromptAddon(
            userMessage: message,
            userHistory: userHistory,
            priorResult: priorResult
        )

        let priorJSON = (try? JSONEncoder().encode(priorResult))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"

        let stageIronRule = ResultClarificationRefinement.hasActiveFlow(
            stage: priorResult.currentStage,
            pendingOptions: priorResult.pendingOptions,
            selectedPath: priorResult.selectedPath
        )
            ? """

            【本轮铁律 · 路径继承】
            当前阶段：\(priorResult.currentStage)
            当前分类：\(priorResult.currentCategory)
            当前节点：\(priorResult.currentNode)
            已选路径：\(priorResult.selectedPath.joined(separator: " → "))
            refinementStep：\(priorResult.refinementStep)
            pendingOptions：\(priorResult.pendingOptions.joined(separator: " | "))
            用户刚选择候选；禁止回到上一层重新分类；必须基于 currentNode 问下一层。
            """
            : ""

        let systemPrompt = caseLibraryAddon.isEmpty
            ? rolePrompt
            : rolePrompt + "\n\n" + caseLibraryAddon

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(
                    role: "user",
                    content: """
                    领地：\(territoryName.isEmpty ? "未命名领地" : territoryName)
                    当前理解：\(priorJSON)
                    用户已回答 \(userTurnCount) 轮（上限 \(maximumQuestionRounds) 轮，须持续收敛）\(stageIronRule)

                    已有对话：
                    \(transcript.isEmpty ? "（尚无）" : transcript)

                    用户最新一句：
                    \(message)
                    """
                ),
            ],
            response_format: ["type": "json_object"],
            max_tokens: 560
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(payload)
        request.timeoutInterval = 4

        do {
            let (data, response) = try await remoteTurnData(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200 ..< 300).contains(http.statusCode),
                  let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
                  let jsonData = normalizedJSONText(content).data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(TurnPayload.self, from: jsonData)
            else {
                return localTurn(
                    territoryName: territoryName,
                    userMessage: message,
                    history: history,
                    priorResult: priorResult,
                    answeredQuestionIds: answeredQuestionIds
                )
            }
            return normalizeTurn(
                decoded,
                priorResult: priorResult,
                userTurnCount: userTurnCount,
                answeredQuestionIds: answeredQuestionIds
            )
        } catch {
            return localTurn(
                territoryName: territoryName,
                userMessage: message,
                history: history,
                priorResult: priorResult,
                answeredQuestionIds: answeredQuestionIds
            )
        }
    }

    private static func remoteTurnData(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await withThrowingTaskGroup(of: (Data, URLResponse).self) { group in
            group.addTask {
                try await clarificationURLSession.data(for: request)
            }
            group.addTask {
                try await Task.sleep(nanoseconds: remoteTurnTimeoutNanoseconds)
                throw URLError(.timedOut)
            }
            let result = try await group.next()!
            group.cancelAll()
            return result
        }
    }

    static func questionTurn(
        territoryName: String,
        questionId: String,
        history: [ExpeditionChatMessage],
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>
    ) async -> TurnResult {
        guard let question = guidedQuestions.first(where: { $0.id == questionId }) else {
            return TurnResult(
                reply: "",
                clarifiedResult: priorResult,
                activeQuestionId: nil,
                questionRound: history.filter { $0.role == "user" }.count,
                canConfirm: false,
                answeredQuestionIds: answeredQuestionIds
            )
        }

        var updated = answeredQuestionIds
        updated.insert(questionId)

        return TurnResult(
            reply: question.title,
            clarifiedResult: priorResult,
            activeQuestionId: questionId,
            questionRound: history.filter { $0.role == "user" }.count,
            canConfirm: false,
            answeredQuestionIds: updated
        )
    }

    // MARK: - Presentation

    static func formatAnalysisPresentation(_ result: ClarifiedResult) -> String {
        let synced = syncPresentationFields(result)
        let divider = "⸻"
        var sections: [String] = [
            "【结果澄清】",
            divider,
            "当前结果：",
            synced.title.isEmpty ? "（待确认）" : synced.title,
            divider,
            "结果描述：",
            synced.subtitle.isEmpty ? "（待确认）" : synced.subtitle,
            divider,
            "为什么选择它：",
            synced.motivation.isEmpty ? "（待确认）" : synced.motivation,
            divider,
            "暂时放下：",
            synced.deferList.isEmpty ? "（暂无）" : synced.deferList,
            divider,
            divider,
            "【AI判断依据】",
            divider,
        ]
        if synced.judgmentBasis.isEmpty {
            sections.append("（根据你的回答整理）")
        } else {
            sections.append(contentsOf: synced.judgmentBasis.map { "· \($0)" })
        }
        sections.append(divider)
        sections.append("【准确度确认】")
        sections.append("AI认为：")
        sections.append(confidenceBody(from: synced.aiConfidenceHint))
        sections.append("以上结果与你的真实想法匹配程度：")
        for level in AccuracyLevel.allCases {
            sections.append("\(level.rawValue). \(level.title)")
        }
        sections.append(divider)
        return sections.joined(separator: "\n")
    }

    static func formatFinalConfirmation(_ result: ClarifiedResult) -> String {
        let synced = syncPresentationFields(result)
        let divider = "⸻"
        return """
        【最终确认结果】
        当前结果：
        \(synced.title.isEmpty ? "（待确认）" : synced.title)
        \(divider)
        结果描述：
        \(synced.subtitle.isEmpty ? "（待确认）" : synced.subtitle)
        \(divider)
        为什么选择它：
        \(synced.motivation.isEmpty ? "（待确认）" : synced.motivation)
        \(divider)
        暂时放下：
        \(synced.deferList.isEmpty ? "（暂无）" : synced.deferList)
        \(divider)
        状态：
        ✓ 已确认
        进入：
        验证目标
        """
    }

    static func defaultAIConfidenceHint(for level: AccuracyLevel? = nil) -> String {
        switch level {
        case .a: return "与你的想法高度一致"
        case .b: return "大体正确，可能有个别偏差"
        case .c: return "部分捕捉到了重点，但可能遗漏关键信息"
        case .d: return "当前判断与你的想法偏差较大"
        case .none: return "以上结果与你的真实想法匹配程度待你确认"
        }
    }

    /// 「AI认为：」标签下的正文（去掉重复的「AI认为：」前缀）
    static func confidenceBody(from hint: String) -> String {
        var text = hint.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("AI认为：") {
            text = String(text.dropFirst("AI认为：".count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text.isEmpty ? defaultAIConfidenceHint() : text
    }

    // MARK: - Completion

    static func rcoCompletionMessages(
        history: [ExpeditionChatMessage],
        clarifiedResult: ClarifiedResult
    ) -> [ExpeditionChatMessage] {
        completionMessages(history: history, clarifiedResult: clarifiedResult)
    }

    static func completionMessages(
        history: [ExpeditionChatMessage],
        clarifiedResult: ClarifiedResult
    ) -> [ExpeditionChatMessage] {
        var messages = history
        var confirmed = clarifiedResult
        confirmed.isUserConfirmed = true
        let token = "\(resultTokenOpen)\(encodeResultToken(confirmed))\(resultTokenClose)"
        messages.append(
            ExpeditionChatMessage(
                role: "assistant",
                content: """
                \(formatFinalConfirmation(confirmed))
                \(token)
                """
            )
        )
        return messages
    }

    /// 根据用户反馈调整或重新生成分析结果
    static func adjustClarifiedResult(
        territoryName: String,
        history: [ExpeditionChatMessage],
        priorResult: ClarifiedResult,
        accuracy: AccuracyLevel,
        adjustParts: Set<AdjustPart> = [],
        userFeedback: String
    ) async -> ClarifiedResult {
        let feedback = userFeedback.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !feedback.isEmpty else { return priorResult }

        if let adjusted = await remoteAdjustResult(
            territoryName: territoryName,
            history: history,
            priorResult: priorResult,
            accuracy: accuracy,
            adjustParts: adjustParts,
            userFeedback: feedback
        ) {
            return adjusted
        }
        return localAdjustResult(
            prior: priorResult,
            accuracy: accuracy,
            adjustParts: adjustParts,
            userFeedback: feedback,
            territoryName: territoryName,
            history: history
        )
    }

    static func restoreRCOClarifiedState(from messages: [ExpeditionChatMessage]) -> ClarifiedResult? {
        extractClarifiedResult(from: messages)
    }

    static func extractClarifiedResult(from messages: [ExpeditionChatMessage]) -> ClarifiedResult? {
        for message in messages.reversed() where message.role == "assistant" {
            if let peeled = peelResultToken(from: message.content) {
                return peeled
            }
            if let parsed = parseStructuredResult(from: message.content) {
                return parsed
            }
        }
        return nil
    }

    static func extractVagueWish(from messages: [ExpeditionChatMessage]) -> String {
        if let clarified = extractClarifiedResult(from: messages) {
            let flow = clarified.mainLineForFlow
            if !flow.isEmpty { return flow }
        }
        return messages
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? ""
    }

    // MARK: - Local

    private struct NavigationTranslation {
        let reply: String
        let options: [String]
    }

    private struct NativeRCOPatch {
        var title: String? = nil
        var subtitle: String? = nil
        var draftGoal: String? = nil
        var currentNode: String? = nil
        var currentStage: String? = nil
        var currentStep: String? = nil
        var consumedBy: String
        var pendingOptions: [String]? = nil
        var refinementStep: String? = nil
        var resultType: String? = nil
        var isAbstract: Bool? = nil
        var isUserConfirmed: Bool? = nil
        var appendJudgmentBasis: [String] = []
        var reply: String
        var canConfirm: Bool
    }

    private static func applyV4Outcome(
        _ outcome: ResultClarificationRefinement.TurnOutcome,
        to clarified: inout ClarifiedResult,
        initialWish: String
    ) {
        clarified.currentStage = outcome.currentStage.rawValue
        clarified.draftGoal = outcome.draftGoal
        clarified.refinementStep = outcome.refinementStep
        clarified.pendingOptions = outcome.pendingOptions
        clarified.currentNode = outcome.currentNode
        clarified.selectedPath = outcome.selectedPath
        clarified.resultType = outcome.resultType
        clarified.isAbstract = outcome.isAbstract
        if let domain = ResultClarificationClarifyTree.detectCategory(for: outcome.draftGoal) {
            clarified.currentCategory = domain
        }
        if !outcome.judgmentBasis.isEmpty {
            clarified.judgmentBasis = outcome.judgmentBasis
        }
        if !outcome.draftGoal.isEmpty {
            clarified.title = outcome.draftGoal
        }
        if clarified.subtitle.isEmpty, !initialWish.isEmpty {
            clarified.subtitle = initialWish
        }
        if outcome.canProceed {
            clarified.isAbstract = false
            clarified.resultType = "结果"
        }
        applyNativeRCOState(for: outcome, to: &clarified)
    }

    private nonisolated static func nativeRCOGate(
        userMessage: String,
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>,
        userTurnCount: Int
    ) -> TurnResult? {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return nil }

        guard let patch = nativeRCOPatch(userMessage: message, priorResult: priorResult) else {
            return nil
        }

        let clarified = mergeNativeRCOPatch(patch, into: priorResult)

        return TurnResult(
            reply: embedStateToken(reply: patch.reply, clarified: clarified),
            clarifiedResult: clarified,
            activeQuestionId: nil,
            questionRound: userTurnCount,
            canConfirm: patch.canConfirm,
            answeredQuestionIds: answeredQuestionIds
        )
    }

    private nonisolated static func nativeRCOPatch(
        userMessage message: String,
        priorResult: ClarifiedResult
    ) -> NativeRCOPatch? {
        if priorResult.currentStep == "free_text_pending"
            || priorResult.currentStep == "direct_free_text_pending" {
            return NativeRCOPatch(
                title: message,
                subtitle: message,
                draftGoal: message,
                currentNode: message,
                currentStage: "confirm",
                currentStep: "result_confirming",
                consumedBy: "native_rco_free_text",
                pendingOptions: [],
                refinementStep: "",
                resultType: "结果",
                isAbstract: false,
                isUserConfirmed: false,
                appendJudgmentBasis: [
                    "Native RCO：free_text_pending_has_highest_priority",
                    "free_text_consumed",
                ],
                reply: "结果澄清完成：\(message)\n请确认是否进入验证目标。",
                canConfirm: true
            )
        }

        if isNativeNoneOfAboveChoice(message),
           hasNativeActiveCandidateSet(priorResult) {
            return NativeRCOPatch(
                currentStep: "free_text_pending",
                consumedBy: "native_rco_option_choice",
                pendingOptions: [],
                appendJudgmentBasis: ["Native RCO：free_text_pending_entered"],
                reply: ResultClarificationFallback.freeInputPrompt,
                canConfirm: false
            )
        }

        return nil
    }

    private nonisolated static func mergeNativeRCOPatch(
        _ patch: NativeRCOPatch,
        into priorResult: ClarifiedResult
    ) -> ClarifiedResult {
        var clarified = priorResult
        if let title = patch.title { clarified.title = title }
        if let subtitle = patch.subtitle { clarified.subtitle = subtitle }
        if let draftGoal = patch.draftGoal { clarified.draftGoal = draftGoal }
        if let currentNode = patch.currentNode { clarified.currentNode = currentNode }
        if let currentStage = patch.currentStage { clarified.currentStage = currentStage }
        if let currentStep = patch.currentStep { clarified.currentStep = currentStep }
        clarified.consumedBy = patch.consumedBy
        if let pendingOptions = patch.pendingOptions { clarified.pendingOptions = pendingOptions }
        if let refinementStep = patch.refinementStep { clarified.refinementStep = refinementStep }
        if let resultType = patch.resultType { clarified.resultType = resultType }
        if let isAbstract = patch.isAbstract { clarified.isAbstract = isAbstract }
        if let isUserConfirmed = patch.isUserConfirmed { clarified.isUserConfirmed = isUserConfirmed }
        clarified.judgmentBasis = priorResult.judgmentBasis + patch.appendJudgmentBasis
        return clarified
    }

    private static func applyNativeRCOState(
        for outcome: ResultClarificationRefinement.TurnOutcome,
        to clarified: inout ClarifiedResult
    ) {
        if outcome.reply.contains(ResultClarificationFallback.freeInputPrompt)
            || outcome.refinementStep.contains("fallback.freeinput") {
            clarified.currentStep = "free_text_pending"
            clarified.consumedBy = "native_rco_option_choice"
        } else if outcome.canProceed || outcome.currentStage == .confirm {
            clarified.currentStep = "result_confirming"
            clarified.consumedBy = clarified.consumedBy ?? "native_rco_result_confirm"
        }
    }

    private nonisolated static func hasNativeActiveCandidateSet(_ result: ClarifiedResult) -> Bool {
        if !result.pendingOptions.isEmpty { return true }
        return ResultClarificationRefinement.hasActiveFlow(
            stage: result.currentStage,
            pendingOptions: result.pendingOptions,
            selectedPath: result.selectedPath
        )
    }

    private nonisolated static func isNativeNoneOfAboveChoice(_ message: String) -> Bool {
        ResultClarificationFallback.isNoneOfAboveSelection(message)
    }

    nonisolated static func embedStateToken(reply: String, clarified: ClarifiedResult) -> String {
        let trimmed = reply.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return reply }
        if reply.contains(resultTokenOpen) { return reply }
        let token = "\(resultTokenOpen)\(encodeResultToken(clarified))\(resultTokenClose)"
        return reply + "\n" + token
    }

    private static func seedNavigationState(
        _ clarified: inout ClarifiedResult,
        userMessage: String,
        category: String,
        options: [String],
        nodeId: String,
        rootNodeLabel: String
    ) {
        clarified.currentStage = "navigation"
        clarified.pendingOptions = options
        clarified.currentCategory = category
        clarified.subtitle = userMessage
        clarified.refinementStep = nodeId
        clarified.currentNode = rootNodeLabel
        clarified.selectedPath = [category]
        clarified.draftGoal = ""
    }

    private static func turnResultFromV4(
        _ outcome: ResultClarificationRefinement.TurnOutcome,
        prior: ClarifiedResult,
        initialWish: String,
        userTurnCount: Int,
        answeredQuestionIds: Set<String>,
        history: [ExpeditionChatMessage]
    ) -> TurnResult {
        var clarified = prior
        applyV4Outcome(outcome, to: &clarified, initialWish: initialWish)
        if outcome.canProceed {
            clarified = enrichLocalPresentation(clarified, history: history)
        }
        return TurnResult(
            reply: embedStateToken(reply: outcome.reply, clarified: clarified),
            clarifiedResult: clarified,
            activeQuestionId: nil,
            questionRound: userTurnCount,
            canConfirm: outcome.canProceed,
            answeredQuestionIds: answeredQuestionIds
        )
    }

    private static func localTurn(
        territoryName: String,
        userMessage: String,
        history: [ExpeditionChatMessage],
        priorResult: ClarifiedResult,
        answeredQuestionIds: Set<String>,
        precomputedClassification: ResultClarificationClassifier.Classification? = nil
    ) -> TurnResult {
        let userTurnCount = history.filter { $0.role == "user" }.count + 1
        let initialWish = history
            .first(where: { $0.role == "user" })?
            .content
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? userMessage

        if let detection = ResultClarificationSpecificGoalEngine.detect(userInput: userMessage),
           detection.isSpecificGoal,
           detection.isClearEnough {
            var clarified = priorResult
            clarified.title = detection.matchedTarget
            clarified.subtitle = detection.originalInput
            clarified.draftGoal = detection.matchedTarget
            clarified.currentCategory = detection.category
            clarified.currentStage = "confirm"
            clarified.resultType = "结果"
            clarified.isAbstract = false
            clarified.judgmentBasis = [
                "SPECIFIC_GOAL = TRUE",
                "命中\(detection.signalType)：\(detection.matchedSignal)",
                "专属案例库：\(detection.exclusiveCaseLibrary)",
                "目标清晰度 ≥ 90",
            ]
            return TurnResult(
                reply: "我理解你的目标是：\(detection.matchedTarget)。请确认是否与你的想法一致，确认后进入验证目标。",
                clarifiedResult: clarified,
                activeQuestionId: nil,
                questionRound: userTurnCount,
                canConfirm: true,
                answeredQuestionIds: answeredQuestionIds
            )
        }

        let draftSource = priorResult.draftGoal.isEmpty ? priorResult.title : priorResult.draftGoal
        let stage = priorResult.currentStage.isEmpty ? "navigation" : priorResult.currentStage
        if userTurnCount >= 2 || ResultClarificationRefinement.hasActiveFlow(
            stage: priorResult.currentStage,
            pendingOptions: priorResult.pendingOptions,
            selectedPath: priorResult.selectedPath
        ) {
            if let outcome = ResultClarificationRefinement.processTurn(
                userMessage: userMessage,
                priorDraftGoal: draftSource,
                priorStage: stage,
                priorRefinementStep: priorResult.refinementStep,
                priorPendingOptions: priorResult.pendingOptions,
                priorCurrentNode: priorResult.currentNode,
                priorSelectedPath: priorResult.selectedPath,
                initialWish: initialWish
            ) {
                return turnResultFromV4(
                    outcome,
                    prior: priorResult,
                    initialWish: initialWish,
                    userTurnCount: userTurnCount,
                    answeredQuestionIds: answeredQuestionIds,
                    history: history
                )
            }
        }

        var clarified = priorResult
        let latestKind = classifyInput(userMessage)
        clarified.resultType = latestKind

        func classification(for anchor: String) -> ResultClarificationClassifier.Classification {
            if let precomputedClassification,
               anchor.trimmingCharacters(in: .whitespacesAndNewlines)
                   == userMessage.trimmingCharacters(in: .whitespacesAndNewlines) {
                return precomputedClassification
            }
            return ResultClarificationClassifier.classify(userInput: anchor)
        }

        let calibration = parseUserCalibration(userMessage)
        if let choice = calibration.choice {
            switch choice {
            case .acceptRecommended:
                let recommended = classificationRecommendedGoal(from: priorResult, anchor: initialWish)
                let goal = calibration.explicitGoal
                    ?? (!recommended.isEmpty ? recommended : nil)
                    ?? priorResult.title
                if !goal.isEmpty, !isAbstractWish(goal) {
                    clarified.title = goal
                    clarified.subtitle = initialWish
                    clarified.motivation = priorResult.motivation.isEmpty
                        ? "你确认了这个目标方向。"
                        : priorResult.motivation
                    clarified.resultType = "结果"
                    clarified.isAbstract = false
                    clarified.judgmentBasis = ["你选择了推荐目标：\(goal)"]
                }
            case .needsTweak:
                let anchor = initialWish
                let replyClassification = classification(for: anchor)
                let letters = ["A", "B", "C", "D"]
                let options = replyClassification.candidateResults.prefix(4).enumerated()
                    .map { "\(letters[$0.offset]) \($0.element)" }
                    .joined(separator: "\n")
                let convergeReply = options.isEmpty
                    ? "请从 A/B/C/D 中选择更接近的具体结果，或回复 C「都不是」重新说明。"
                    : """
                    收到。请从以下更具体的结果中选择最接近的一项：
                    \(options)
                    你更接近哪个？
                    """
                return TurnResult(
                    reply: convergeReply,
                    clarifiedResult: priorResult,
                    activeQuestionId: nil,
                    questionRound: userTurnCount,
                    canConfirm: false,
                    answeredQuestionIds: answeredQuestionIds
                )
            case .redefine:
                if let goal = calibration.explicitGoal, !goal.isEmpty {
                    clarified.title = goal
                    clarified.subtitle = initialWish
                    clarified.motivation = "你指出真正想要的是「\(goal)」。"
                    clarified.resultType = isAbstractWish(goal) ? "愿望" : "结果"
                    clarified.isAbstract = isAbstractWish(goal)
                    clarified.judgmentBasis = ["你重新定义目标为：\(goal)"]
                } else {
                    return TurnResult(
                        reply: "请用一句话补充你真正想实现的结果。",
                        clarifiedResult: priorResult,
                        activeQuestionId: nil,
                        questionRound: userTurnCount,
                        canConfirm: false,
                        answeredQuestionIds: answeredQuestionIds
                    )
                }
            }
        } else if latestKind == "结果", !isAbstractWish(userMessage) {
            if ResultClarificationRefinement.needsRefinement(userMessage),
               let clarify = ResultClarificationRefinement.buildClarifyReply(for: userMessage) {
                return turnResultFromV4(
                    clarify,
                    prior: priorResult,
                    initialWish: initialWish,
                    userTurnCount: userTurnCount,
                    answeredQuestionIds: answeredQuestionIds,
                    history: history
                )
            }
            if !ResultClarificationRefinement.isVerifiableResult(userMessage),
               let outcome = ResultClarificationRefinement.processTurn(
                   userMessage: userMessage,
                   priorDraftGoal: userMessage,
                   priorStage: "clarify",
                   priorRefinementStep: "",
                   priorPendingOptions: [],
                   priorCurrentNode: "",
                   priorSelectedPath: [],
                   initialWish: initialWish
               ) {
                return turnResultFromV4(
                    outcome,
                    prior: priorResult,
                    initialWish: initialWish,
                    userTurnCount: userTurnCount,
                    answeredQuestionIds: answeredQuestionIds,
                    history: history
                )
            }
            clarified.title = userMessage
            clarified.draftGoal = userMessage
            clarified.currentStage = "confirm"
            clarified.subtitle = initialWish == userMessage
                ? userMessage
                : "从「\(initialWish)」澄清为「\(userMessage)」。"
            clarified.motivation = "结果具体、可验证，待最终确认。"
            clarified.judgmentBasis = ["你确认的具体结果是「\(userMessage)」"]
            clarified.isAbstract = false
        } else if clarified.title.isEmpty {
            clarified = localClarifiedResult(initialWish: initialWish, territoryName: territoryName)
            clarified.resultType = classifyInput(initialWish)
            let initialClassification = classification(for: initialWish)
            if !initialClassification.primaryCategory.isEmpty {
                clarified.subtitle = initialWish
                clarified.motivation = initialClassification.recommendationReason
                var basis = [
                    "你提到「\(initialWish)」",
                    "目标类型：\(classifyInput(initialWish))",
                    "一级分类：\(initialClassification.primaryCategory)",
                    "二级分类：\(initialClassification.secondaryCategory)",
                    "归类依据：\(initialClassification.matchedCaseReason)",
                ]
                if let method = initialClassification.methodCategory {
                    basis.insert("手段：\(method)", at: 4)
                }
                if !initialClassification.candidateResults.isEmpty {
                    basis.append("案例库候选（\(initialClassification.candidateResults.count) 项）：")
                    basis.append(contentsOf: initialClassification.candidateResults.prefix(5).map { "· \($0)" })
                }
                if !initialClassification.recommendedResult.isEmpty {
                    basis.append("推荐收成：\(initialClassification.recommendedResult)")
                }
                clarified.judgmentBasis = basis
            } else if let match = ResultClarificationCaseLibrary.matchCategory(
                userInput: initialWish,
                conversationHistory: history
                    .filter { $0.role == "user" }
                    .map(\.content)
            ) {
                let recommendation = ResultClarificationCaseLibrary.recommend(
                    for: match.category,
                    userInput: initialWish,
                    history: history.filter { $0.role == "user" }.map(\.content)
                )
                clarified.subtitle = initialWish
                clarified.motivation = recommendation.reason
                clarified.judgmentBasis = [
                    "你提到「\(initialWish)」",
                    "抽象表达：\(match.matchedExpression ?? initialWish)",
                    "一级分类：\(match.category.primaryCategory)",
                    "二级分类：\(match.subCategory)",
                    "推荐收成：\(recommendation.option)",
                ]
            }
        } else if !isAbstractWish(userMessage) {
            clarified.title = userMessage
            clarified.subtitle = clarified.subtitle.isEmpty ? initialWish : clarified.subtitle
            clarified.motivation = "从「\(initialWish)」聚焦到可验证结果「\(userMessage)」。"
            clarified.resultType = "结果"
            clarified.isAbstract = false
        }

        let goal = clarified.draftGoal.isEmpty ? clarified.mainLineForFlow : clarified.draftGoal
        let canConfirm = false

        let reply: String
        if !goal.isEmpty, ResultClarificationRefinement.isFullyRefined(goal) {
            clarified.currentStage = "confirm"
            clarified = enrichLocalPresentation(clarified, history: history)
            reply = """
            我理解为：
            \(goal)

            请选择：
            A 确认
            B 调整
            """
            clarified.pendingOptions = ["确认", "调整"]
        } else if clarified.currentStage == "clarify", !goal.isEmpty {
            reply = ResultClarificationRefinement.buildClarifyReply(for: goal)?.reply
                ?? "请从 A/B/C/D 中选择最接近的一项。"
        } else {
            let anchor = userMessage.isEmpty ? initialWish : userMessage
            let replyClassification = classification(for: anchor)
            if !replyClassification.primaryCategory.isEmpty {
                reply = ResultClarificationClassifier.buildReasoningReply(classification: replyClassification)
            } else {
                reply = localFollowUpReply(
                    for: anchor,
                    kind: latestKind,
                    history: history
                )
            }
        }

        return TurnResult(
            reply: reply,
            clarifiedResult: clarified,
            activeQuestionId: nil,
            questionRound: userTurnCount,
            canConfirm: canConfirm,
            answeredQuestionIds: answeredQuestionIds
        )
    }

    static func localClarifiedResult(initialWish: String, territoryName: String) -> ClarifiedResult {
        let wish = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)
        let territory = territoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        let abstract = isAbstractWish(wish)

        if !wish.isEmpty {
            let prefix = territory.isEmpty ? "" : "在\(territory)领域，"
            let currentResult = abstract
                ? "\(prefix)把「\(wish)」收成一条能明确判断是否达成的结果"
                : "\(prefix)\(wish)"
            return ClarifiedResult(
                resultType: abstract ? "愿望" : "结果",
                title: currentResult,
                subtitle: wish,
                motivation: abstract ? "仍需继续澄清为可验证结果。" : "结果具体、可验证。",
                deferList: "",
                judgmentBasis: ["你最初提到「\(wish)」"],
                aiConfidenceHint: defaultAIConfidenceHint(),
                isAbstract: abstract
            )
        }

        return ClarifiedResult()
    }

    private static func resetForNewGoal(
        _ message: String,
        userTurnCount: Int,
        answeredQuestionIds: Set<String>
    ) -> TurnResult {
        if let ambiguity = ResultClarificationClassifier.ambiguityClarification(for: message) {
            var clarified = ClarifiedResult()
            clarified.subtitle = message
            clarified.resultType = "愿望"
            clarified.isAbstract = true
            clarified.currentStage = "navigation"
            clarified.currentCategory = ambiguity.primaryCategory
            clarified.currentNode = "\(ambiguity.primaryCategory)总类"
            clarified.refinementStep = "amb:\(ambiguity.primaryCategory)"
            clarified.pendingOptions = ambiguity.options
            clarified.selectedPath = [ambiguity.primaryCategory]
            clarified.judgmentBasis = ["NEW_GOAL：已清空旧路径，重新识别为\(ambiguity.primaryCategory)"]
            return TurnResult(
                reply: embedStateToken(reply: ambiguity.reply, clarified: clarified),
                clarifiedResult: clarified,
                activeQuestionId: nil,
                questionRound: userTurnCount,
                canConfirm: false,
                answeredQuestionIds: answeredQuestionIds
            )
        }

        if ResultClarificationRefinement.isVerifiableResult(message) {
            let outcome = ResultClarificationRefinement.buildConfirmReply(for: message)
            var clarified = ClarifiedResult()
            applyV4Outcome(outcome, to: &clarified, initialWish: message)
            clarified.judgmentBasis = ["NEW_GOAL：已清空旧路径，识别为具体目标"] + clarified.judgmentBasis
            return TurnResult(
                reply: embedStateToken(reply: outcome.reply, clarified: clarified),
                clarifiedResult: clarified,
                activeQuestionId: nil,
                questionRound: userTurnCount,
                canConfirm: false,
                answeredQuestionIds: answeredQuestionIds
            )
        }

        let classification = ResultClarificationClassifier.classify(userInput: message)
        var clarified = ClarifiedResult()
        clarified.subtitle = message
        clarified.currentCategory = classification.primaryCategory
        clarified.resultType = classification.canProceed ? "结果" : "愿望"
        clarified.isAbstract = !classification.canProceed
        clarified.currentStage = "navigation"
        clarified.pendingOptions = Array(classification.candidateResults.prefix(4))
        clarified.selectedPath = classification.primaryCategory.isEmpty ? [] : [classification.primaryCategory]
        if !classification.recommendedResult.isEmpty {
            clarified.title = classification.recommendedResult
            clarified.draftGoal = classification.recommendedResult
        }
        clarified.judgmentBasis = [
            "NEW_GOAL：已终止旧歧义树并清空路径",
            classification.matchedCaseReason,
            classification.recommendationReason,
        ].filter { !$0.isEmpty }

        let reply = ResultClarificationClassifier.buildReasoningReply(classification: classification)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return TurnResult(
            reply: embedStateToken(
                reply: reply.isEmpty ? "收到，这是一个新的目标。我们重新开始澄清：你最想看到的可验证结果是什么？" : reply,
                clarified: clarified
            ),
            clarifiedResult: clarified,
            activeQuestionId: nil,
            questionRound: userTurnCount,
            canConfirm: false,
            answeredQuestionIds: answeredQuestionIds
        )
    }

    private static func isNewGoalExpression(_ text: String) -> Bool {
        let message = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard message.count > 3 else { return false }
        if localLetterChoice(message) != nil { return false }
        if ["确认", "调整", "继续", "返回"].contains(message) { return false }

        let normalized = message.lowercased()
        let explicitGoalPatterns = [
            "我想", "我要", "我希望", "我打算", "我计划", "想要", "希望", "目标",
            "赚钱", "考公", "减肥", "创业", "爱情", "恋爱", "学英语", "做产品",
            "做app", "做 App", "做软件", "考研", "上岸", "找工作", "换工作",
            "存款", "收入", "用户", "客户", "自媒体", "国奖", "国家奖学金", "奖学金",
            "考编", "CPA", "教资", "法考", "产品",
        ]
        if explicitGoalPatterns.contains(where: { normalized.contains($0.lowercased()) }) {
            return true
        }

        let classification = ResultClarificationClassifier.classify(userInput: message)
        return !classification.primaryCategory.isEmpty
    }

    private static func localLetterChoice(_ text: String) -> String? {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if normalized.count == 1, ["A", "B", "C", "D", "E"].contains(normalized) {
            return normalized
        }
        for letter in ["A", "B", "C", "D", "E"] {
            if normalized.hasPrefix("\(letter) ")
                || normalized.hasPrefix("\(letter).")
                || normalized.hasPrefix("\(letter)、") {
                return letter
            }
        }
        return nil
    }

    private static func refineLocalResult(
        prior: ClarifiedResult,
        latestAnswer: String,
        territoryName: String,
        initialWish: String,
        userTurnCount: Int
    ) -> ClarifiedResult {
        let answer = latestAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !answer.isEmpty else { return prior }

        var result = prior
        switch userTurnCount {
        case 1:
            result.title = answer
            result.isAbstract = isAbstractWish(answer)
        case 2:
            let priorTitle = result.title.trimmingCharacters(in: .whitespacesAndNewlines)
            if isAbstractWish(priorTitle), !isAbstractWish(answer) {
                result.title = answer
                result.subtitle = priorTitle.isEmpty
                    ? answer
                    : "当你说「\(priorTitle)」时，最想看到的具体变化是「\(answer)」。"
                result.motivation = "从模糊愿望「\(priorTitle)」聚焦到可判断达成的结果「\(answer)」。"
                result.isAbstract = false
            } else {
                result.subtitle = answer
                result.isAbstract = isAbstractWish(result.title.isEmpty ? answer : result.title)
            }
        default:
            result.deferList = answer
            if result.motivation.isEmpty {
                let focus = result.title.isEmpty ? result.subtitle : result.title
                result.motivation = focus.isEmpty
                    ? "这是当前最想实现的结果。"
                    : "这是你当前最想实现的结果：\(focus)。"
            }
        }

        if result.title.isEmpty {
            result = localClarifiedResult(initialWish: initialWish, territoryName: territoryName)
        }
        result = enrichLocalPresentation(result, history: [])
        return result
    }

    // MARK: - Presentation sync

    /// 当前结果句（权威焦点）：优先 title，再回退会话结果 / 草稿节点。
    static func resolvedFocus(from result: ClarifiedResult) -> String {
        let candidates: [String] = [
            result.title,
            result.goalSession.currentResult ?? "",
            result.draftGoal,
            result.currentNode,
            result.lastUserChoice,
        ]
        return candidates
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? ""
    }

    /// 当前目标会话锚点：用户本次表达的原始愿望（目标切换后以新会话为准）。
    static func resolvedAnchor(
        from result: ClarifiedResult,
        history: [ExpeditionChatMessage] = []
    ) -> String {
        let focus = resolvedFocus(from: result)
        let sessionGoal = result.goalSession.currentGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !sessionGoal.isEmpty, sessionGoal != focus {
            return sessionGoal
        }

        if let firstPath = result.selectedPath.first?.trimmingCharacters(in: .whitespacesAndNewlines),
           !firstPath.isEmpty,
           firstPath != focus {
            return firstPath
        }

        let subtitle = result.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !subtitle.isEmpty,
           subtitle != focus,
           !subtitle.hasPrefix("当你说"),
           !subtitle.hasPrefix("围绕"),
           isLikelyUserWishExpression(subtitle) {
            return subtitle
        }

        let userLines = history
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && localLetterChoice($0) == nil }

        if let recentWish = userLines.last(where: { line in
            line != focus && (isAbstractWish(line) || isLikelyUserWishExpression(line))
        }) {
            return recentWish
        }

        return sessionGoal
    }

    static func expectedResultDescription(anchor: String, focus: String) -> String {
        let trimmedAnchor = anchor.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedFocus = focus.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFocus.isEmpty else { return trimmedAnchor }
        if trimmedAnchor.isEmpty || trimmedAnchor == trimmedFocus { return trimmedFocus }
        if isAbstractWish(trimmedAnchor), !isAbstractWish(trimmedFocus) {
            return "当你说「\(trimmedAnchor)」时，最想看到的具体变化是「\(trimmedFocus)」。"
        }
        return "围绕「\(trimmedAnchor)」，当前聚焦的结果是「\(trimmedFocus)」。"
    }

    static func expectedResultMotivation(anchor: String, focus: String) -> String {
        let trimmedAnchor = anchor.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedFocus = focus.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFocus.isEmpty else { return "这是当前最想实现的结果。" }
        if !trimmedAnchor.isEmpty,
           trimmedAnchor != trimmedFocus,
           isAbstractWish(trimmedAnchor) {
            return "从模糊愿望「\(trimmedAnchor)」聚焦到可判断达成的结果「\(trimmedFocus)」。"
        }
        return "这是你当前最想实现的结果：\(trimmedFocus)。"
    }

    /// 让结果描述、为什么选择它与当前结果保持一致，防止目标切换后旧字段残留。
    static func syncPresentationFields(
        _ result: ClarifiedResult,
        history: [ExpeditionChatMessage] = [],
        force: Bool = false
    ) -> ClarifiedResult {
        var synced = result
        let focus = resolvedFocus(from: synced)
        guard !focus.isEmpty else { return synced }

        let anchor = resolvedAnchor(from: synced, history: history)
        let needsSync = force
            || subtitleLooksStale(synced.subtitle, anchor: anchor, focus: focus)
            || !motivationAlignsWithFocus(synced.motivation, anchor: anchor, focus: focus)
            || judgmentBasisLooksStale(synced, anchor: anchor, focus: focus, history: history)

        guard needsSync else { return synced }

        synced.subtitle = expectedResultDescription(anchor: anchor, focus: focus)
        synced.motivation = expectedResultMotivation(anchor: anchor, focus: focus)
        synced.judgmentBasis = sessionJudgmentBasis(anchor: anchor, focus: focus, result: synced)
        return synced
    }

    private static func subtitleLooksStale(_ subtitle: String, anchor: String, focus: String) -> Bool {
        let trimmed = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !focus.isEmpty else { return false }
        if subtitleAlignsWithFocus(trimmed, anchor: anchor, focus: focus) { return false }
        if trimmed == anchor, trimmed != focus { return true }
        if isLikelyUserWishExpression(trimmed), trimmed != focus { return true }
        return !trimmed.contains(focus)
    }

    private static func subtitleAlignsWithFocus(_ subtitle: String, anchor: String, focus: String) -> Bool {
        let trimmed = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        if trimmed == expectedResultDescription(anchor: anchor, focus: focus) { return true }
        if trimmed == focus { return true }
        if trimmed.contains(focus) { return true }
        if trimmed.hasPrefix("当你说"), trimmed.contains(focus) { return true }
        if trimmed.hasPrefix("围绕"), trimmed.contains(focus) { return true }
        return false
    }

    private static func motivationAlignsWithFocus(_ motivation: String, anchor: String, focus: String) -> Bool {
        let trimmed = motivation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        if trimmed == expectedResultMotivation(anchor: anchor, focus: focus) { return true }
        return trimmed.contains(focus)
    }

    private static func judgmentBasisLooksStale(
        _ result: ClarifiedResult,
        anchor: String,
        focus: String,
        history: [ExpeditionChatMessage]
    ) -> Bool {
        guard !result.judgmentBasis.isEmpty else { return false }
        let corpus = result.judgmentBasis.joined(separator: " ")
        if !focus.isEmpty, !corpus.contains(focus) { return true }
        let staleUserLines = history
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && localLetterChoice($0) == nil }
        for line in staleUserLines where line != anchor && line != focus {
            if corpus.contains(line), !anchor.contains(line), !focus.contains(line) {
                return true
            }
        }
        return false
    }

    private static func sessionJudgmentBasis(
        anchor: String,
        focus: String,
        result: ClarifiedResult
    ) -> [String] {
        var basis: [String] = []
        if !anchor.isEmpty {
            basis.append("你当前目标是「\(anchor)」")
        }
        if !focus.isEmpty, focus != anchor {
            basis.append("收敛到的结果是「\(focus)」")
        } else if !focus.isEmpty {
            basis.append("当前结果聚焦在「\(focus)」")
        }
        if !result.deferList.isEmpty {
            basis.append("你愿意暂时放下：\(result.deferList)")
        }
        if basis.isEmpty, !focus.isEmpty {
            basis.append("当前结果聚焦在「\(focus)」")
        }
        return Array(basis.prefix(4))
    }

    private static func isLikelyUserWishExpression(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return false }
        let wishPrefixes = ["我想", "我要", "我希望", "我打算", "我计划", "想要", "希望"]
        if wishPrefixes.contains(where: { normalized.hasPrefix($0) }) { return true }
        return isAbstractWish(normalized) || isValueExpression(normalized)
    }

    static func enrichLocalPresentation(
        _ result: ClarifiedResult,
        history: [ExpeditionChatMessage]
    ) -> ClarifiedResult {
        var enriched = syncPresentationFields(result, history: history)
        if enriched.judgmentBasis.isEmpty {
            let focus = resolvedFocus(from: enriched)
            let anchor = resolvedAnchor(from: enriched, history: history)
            enriched.judgmentBasis = sessionJudgmentBasis(anchor: anchor, focus: focus, result: enriched)
        }
        if enriched.aiConfidenceHint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            enriched.aiConfidenceHint = defaultAIConfidenceHint()
        }
        return enriched
    }

    /// 进入结果澄清弹窗前：补齐展示字段，并把第二轮具体答案提升为当前结果。
    static func prepareForReview(
        _ result: ClarifiedResult,
        territoryName: String,
        history: [ExpeditionChatMessage]
    ) -> ClarifiedResult {
        var prepared = result
        if prepared.title.isEmpty {
            let focus = resolvedFocus(from: prepared)
            if !focus.isEmpty {
                prepared.title = focus
            } else {
                let userLines = history
                    .filter { $0.role == "user" }
                    .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty && localLetterChoice($0) == nil }
                if let latest = userLines.last {
                    prepared = localClarifiedResult(initialWish: latest, territoryName: territoryName)
                    prepared = refineLocalResult(
                        prior: prepared,
                        latestAnswer: latest,
                        territoryName: territoryName,
                        initialWish: latest,
                        userTurnCount: 1
                    )
                }
            }
        }

        prepared = enrichLocalPresentation(prepared, history: history)
        return syncPresentationFields(prepared, history: history)
    }

    private static func localJudgmentBasis(
        from result: ClarifiedResult,
        history: [ExpeditionChatMessage]
    ) -> [String] {
        let focus = resolvedFocus(from: result)
        let anchor = resolvedAnchor(from: result, history: history)
        let basis = sessionJudgmentBasis(anchor: anchor, focus: focus, result: result)
        if !basis.isEmpty { return basis }
        return sessionJudgmentBasis(anchor: "", focus: focus, result: result)
    }

    private static func localAdjustResult(
        prior: ClarifiedResult,
        accuracy: AccuracyLevel,
        adjustParts: Set<AdjustPart>,
        userFeedback: String,
        territoryName: String,
        history: [ExpeditionChatMessage]
    ) -> ClarifiedResult {
        var result = prior
        result.isUserConfirmed = false

        switch accuracy {
        case .b:
            if adjustParts.count == 1, let part = adjustParts.first {
                switch part {
                case .northStar: result.title = userFeedback
                case .mainLine: result.subtitle = userFeedback
                case .deferList: result.deferList = userFeedback
                }
            } else if !adjustParts.isEmpty {
                if adjustParts.contains(.northStar) { result.title = userFeedback }
                if adjustParts.contains(.mainLine) { result.subtitle = userFeedback }
                if adjustParts.contains(.deferList) { result.deferList = userFeedback }
            } else {
                result.title = userFeedback
            }
        case .c:
            result.judgmentBasis.append("补充信息：\(userFeedback)")
            if result.subtitle.isEmpty {
                result.subtitle = userFeedback
            } else if !result.title.localizedCaseInsensitiveContains(userFeedback) {
                result.title = userFeedback
            }
        case .d:
            result = localClarifiedResult(initialWish: userFeedback, territoryName: territoryName)
        case .a:
            break
        }

        result.isAbstract = isAbstractWish(result.title.isEmpty ? result.subtitle : result.title)
        result.aiConfidenceHint = defaultAIConfidenceHint(for: accuracy)
        result.judgmentBasis = localJudgmentBasis(from: result, history: history)
        if accuracy == .c {
            result.judgmentBasis.insert("你补充：\(userFeedback)", at: 0)
        }
        if accuracy == .d {
            result.judgmentBasis = ["你指出真正重要的是：\(userFeedback)"]
        }
        return result
    }

    private static func remoteAdjustResult(
        territoryName: String,
        history: [ExpeditionChatMessage],
        priorResult: ClarifiedResult,
        accuracy: AccuracyLevel,
        adjustParts: Set<AdjustPart>,
        userFeedback: String
    ) async -> ClarifiedResult? {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else { return nil }

        let priorJSON = (try? JSONEncoder().encode(priorResult))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        let transcript = history
            .map { "\($0.role == "user" ? "用户" : "结果澄清师")：\($0.content)" }
            .joined(separator: "\n")
        let partsLabel = adjustParts.map(\.label).joined(separator: "、")

        let userHistory = history
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let caseLibraryAddon = buildCaseLibraryPromptAddon(
            userMessage: userFeedback,
            userHistory: userHistory
        )
        let systemPrompt = caseLibraryAddon.isEmpty
            ? rolePrompt
            : rolePrompt + "\n\n" + caseLibraryAddon

        let instruction: String
        switch accuracy {
        case .a:
            return priorResult
        case .b:
            instruction = """
            用户认为结果基本正确（B），需要调整：\(partsLabel.isEmpty ? "整体" : partsLabel)。
            用户反馈：\(userFeedback)
            请根据反馈更新 currentResult/resultDescription/whyClarified，并重新判断 resultType 与 canProceed。
            """
        case .c:
            instruction = """
            用户认为结果部分正确（C），遗漏了重要信息。
            用户补充：\(userFeedback)
            请把补充信息纳入分析，重新生成 currentResult/resultDescription/whyClarified 与 resultType。
            """
        case .d:
            instruction = """
            用户认为结果不正确（D）。
            用户认为真正重要的是：\(userFeedback)
            请以此为核心重新分类并澄清，生成新的 currentResult/resultDescription/whyClarified。
            """
        }

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(
                    role: "user",
                    content: """
                    领地：\(territoryName.isEmpty ? "未命名领地" : territoryName)
                    当前结果：\(priorJSON)
                    对话记录：
                    \(transcript.isEmpty ? "（尚无）" : transcript)

                    \(instruction)

                    只返回 JSON，字段同输出格式规范（含 reply、resultType、currentResult、resultDescription、whyClarified、canProceed、nextStep）。
                    """
                ),
            ],
            response_format: ["type": "json_object"],
            max_tokens: 560
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(payload)
        request.timeoutInterval = 18

        do {
            let (data, response) = try await remoteTurnData(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200 ..< 300).contains(http.statusCode),
                  let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
                  let jsonData = normalizedJSONText(content).data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(AdjustPayload.self, from: jsonData)
            else { return nil }

            var clarified = priorResult
            if let raw = decoded.clarifiedResult {
                applyPayload(raw, to: &clarified)
            }
            applyAdjustPayload(decoded, to: &clarified)
            clarified.isUserConfirmed = false
            clarified.aiConfidenceHint = clarified.aiConfidenceHint.isEmpty
                ? defaultAIConfidenceHint(for: accuracy)
                : clarified.aiConfidenceHint
            return clarified
        } catch {
            return nil
        }
    }

    private static func applyPayload(_ raw: ClarifiedPayload, to clarified: inout ClarifiedResult) {
        let currentResult = raw.currentResult?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.current_result?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.northStar?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.mainLine?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let resultDescription = raw.resultDescription?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.result_description?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.subtitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let whyChosen = raw.whyChosen?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.why_chosen?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.whyClarified?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.why_clarified?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.directionConclusion?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? raw.motivation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let deferList = raw.deferList?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if !currentResult.isEmpty { clarified.title = currentResult }
        if !resultDescription.isEmpty { clarified.subtitle = resultDescription }
        if !whyChosen.isEmpty {
            clarified.motivation = whyChosen
            if clarified.judgmentBasis.isEmpty {
                clarified.judgmentBasis = [whyChosen]
            }
        }
        if !deferList.isEmpty { clarified.deferList = deferList }
        if let basis = raw.judgmentBasis, !basis.isEmpty {
            clarified.judgmentBasis = basis
        }
        if let hint = raw.aiConfidenceHint?.trimmingCharacters(in: .whitespacesAndNewlines), !hint.isEmpty {
            clarified.aiConfidenceHint = hint
        }
        if let resultType = raw.resultType?.trimmingCharacters(in: .whitespacesAndNewlines), !resultType.isEmpty {
            clarified.resultType = resultType
            clarified.isAbstract = resultType != "结果"
        } else if let isAbstract = raw.isAbstract {
            clarified.isAbstract = isAbstract
        } else if !currentResult.isEmpty {
            clarified.isAbstract = isAbstractWish(currentResult)
        }
    }

    private static func applyFlatTurnFields(_ payload: TurnPayload, to clarified: inout ClarifiedResult) {
        let currentResult = payload.currentResult?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.current_result?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let resultDescription = payload.resultDescription?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.result_description?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let whyClarified = payload.whyClarified?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.why_clarified?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if !currentResult.isEmpty { clarified.title = currentResult }
        if !resultDescription.isEmpty { clarified.subtitle = resultDescription }
        if !whyClarified.isEmpty {
            clarified.motivation = whyClarified
            if clarified.judgmentBasis.isEmpty {
                clarified.judgmentBasis = [whyClarified]
            }
        }
        if let resultType = payload.resultType?.trimmingCharacters(in: .whitespacesAndNewlines), !resultType.isEmpty {
            clarified.resultType = resultType
            clarified.isAbstract = resultType != "结果"
        } else if !currentResult.isEmpty {
            clarified.isAbstract = isAbstractWish(currentResult)
        }
    }

    private static func applyAdjustPayload(_ payload: AdjustPayload, to clarified: inout ClarifiedResult) {
        let currentResult = payload.currentResult?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.current_result?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let resultDescription = payload.resultDescription?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.result_description?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let whyClarified = payload.whyClarified?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.why_clarified?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if !currentResult.isEmpty { clarified.title = currentResult }
        if !resultDescription.isEmpty { clarified.subtitle = resultDescription }
        if !whyClarified.isEmpty {
            clarified.motivation = whyClarified
            if clarified.judgmentBasis.isEmpty {
                clarified.judgmentBasis = [whyClarified]
            }
        }
        if let resultType = payload.resultType?.trimmingCharacters(in: .whitespacesAndNewlines), !resultType.isEmpty {
            clarified.resultType = resultType
            clarified.isAbstract = resultType != "结果"
        } else if !currentResult.isEmpty {
            clarified.isAbstract = isAbstractWish(currentResult)
        }
    }

    private static func nextUnansweredQuestion(in answered: Set<String>) -> GuidedQuestion? {
        guidedQuestions.first { !answered.contains($0.id) }
    }

    private static func replyFromNavigatorPayload(_ payload: TurnPayload) -> String {
        if let question = payload.question?.trimmingCharacters(in: .whitespacesAndNewlines), !question.isEmpty {
            var lines = [question]
            if let options = payload.options {
                for option in options {
                    let id = option.id?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    let text = option.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    guard !text.isEmpty else { continue }
                    lines.append(id.isEmpty ? text : "\(id) \(text)")
                }
            }
            if payload.nodeType == "confirmed",
               payload.canProceed == true || payload.canProceedToValidation == true {
                let result = payload.finalResult?.trimmingCharacters(in: .whitespacesAndNewlines)
                    ?? payload.finalGoal?.trimmingCharacters(in: .whitespacesAndNewlines)
                    ?? payload.currentNode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if !result.isEmpty {
                    lines.append("结果澄清完成。最终结果：\(result)。进入验证目标。")
                }
            }
            return lines.joined(separator: "\n")
        }
        return ""
    }

    private static func normalizeTurn(
        _ payload: TurnPayload,
        priorResult: ClarifiedResult,
        userTurnCount: Int,
        answeredQuestionIds: Set<String>
    ) -> TurnResult {
        var clarified = priorResult
        if let raw = payload.clarifiedResult {
            applyPayload(raw, to: &clarified)
        }
        applyJudgeTurnFields(payload, to: &clarified)
        applyFlatTurnFields(payload, to: &clarified)

        if clarified.title.isEmpty,
           let node = payload.currentNode?.trimmingCharacters(in: .whitespacesAndNewlines),
           !node.isEmpty,
           payload.nodeType == "result" || payload.nodeType == "confirmed" {
            clarified.title = node
            if payload.nodeType == "confirmed" {
                clarified.resultType = "结果"
                clarified.isAbstract = isAbstractWish(node)
            }
        }

        var answered = answeredQuestionIds
        if let ids = payload.answeredQuestionIds {
            answered.formUnion(ids)
        }
        if let active = payload.activeQuestionId, !active.isEmpty, active != "null" {
            answered.insert(active)
        }

        if let stage = payload.currentStage?.trimmingCharacters(in: .whitespacesAndNewlines), !stage.isEmpty {
            clarified.currentStage = stage
        }
        if let draft = payload.draftGoal?.trimmingCharacters(in: .whitespacesAndNewlines), !draft.isEmpty {
            clarified.draftGoal = draft
        }
        if let options = payload.options, !options.isEmpty {
            clarified.pendingOptions = options.compactMap {
                $0.text?.trimmingCharacters(in: .whitespacesAndNewlines)
            }.filter { !$0.isEmpty }
        }

        let draftGoal = payload.finalResult?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.draftGoal?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? clarified.draftGoal
        if !draftGoal.isEmpty {
            clarified.draftGoal = draftGoal
        }

        var canConfirm = payload.canProceedToValidation == true
            || (payload.canProceed == true && payload.currentStage == "confirm")
            || (payload.canProceed == true && clarified.currentStage == "confirm")
            || payload.nodeType == "confirmed"

        if canConfirm, !draftGoal.isEmpty, !ResultClarificationRefinement.isVerifiableResult(draftGoal) {
            canConfirm = false
            let initialWish = clarified.subtitle.isEmpty ? draftGoal : clarified.subtitle
            if let outcome = ResultClarificationRefinement.continueConvergenceIfNeeded(
                for: draftGoal,
                initialWish: initialWish
            ) {
                applyV4Outcome(outcome, to: &clarified, initialWish: initialWish)
                return TurnResult(
                    reply: outcome.reply,
                    clarifiedResult: clarified,
                    activeQuestionId: nil,
                    questionRound: userTurnCount,
                    canConfirm: false,
                    answeredQuestionIds: answered
                )
            }
        }

        if canConfirm, !draftGoal.isEmpty, ResultClarificationRefinement.needsRefinement(draftGoal) {
            canConfirm = false
            if let clarify = ResultClarificationRefinement.buildClarifyReply(for: draftGoal) {
                applyV4Outcome(clarify, to: &clarified, initialWish: clarified.subtitle)
                return TurnResult(
                    reply: clarify.reply,
                    clarifiedResult: clarified,
                    activeQuestionId: nil,
                    questionRound: userTurnCount,
                    canConfirm: false,
                    answeredQuestionIds: answered
                )
            }
        }

        if !canConfirm,
           payload.canProceedToValidation == true || payload.canProceed == true,
           !draftGoal.isEmpty,
           ResultClarificationRefinement.isVerifiableResult(draftGoal),
           clarified.currentStage != "confirm" {
            clarified.currentStage = "confirm"
        }

        if canConfirm {
            clarified = enrichLocalPresentation(clarified, history: [])
        }

        var reply = payload.reply?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if reply.isEmpty {
            reply = replyFromNavigatorPayload(payload)
        }
        if reply.isEmpty, canConfirm {
            reply = "目标已经比较清楚了。请查看下方目标澄清，确认是否与你的想法一致。"
        }

        return TurnResult(
            reply: reply,
            clarifiedResult: clarified,
            activeQuestionId: nil,
            questionRound: userTurnCount,
            canConfirm: canConfirm,
            answeredQuestionIds: answered
        )
    }

    private static func applyExpressionTypeFields(_ payload: TurnPayload, to clarified: inout ClarifiedResult) {
        guard let rawType = payload.expressionType?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawType.isEmpty
        else { return }

        var basis = clarified.judgmentBasis
        basis.insert("表达类型：\(rawType)", at: 0)
        if let reason = payload.reason?.trimmingCharacters(in: .whitespacesAndNewlines), !reason.isEmpty {
            basis.insert("类型判断：\(reason)", at: min(1, basis.count))
        }
        if let nextAction = payload.nextAction?.trimmingCharacters(in: .whitespacesAndNewlines), !nextAction.isEmpty {
            basis.append("下一步：\(nextAction)")
        }
        clarified.judgmentBasis = basis

        switch rawType.uppercased() {
        case "TYPE_1", "具体目标", "具体结果":
            clarified.resultType = "结果"
            clarified.isAbstract = false
        case "TYPE_2", "抽象目标", "抽象表达":
            if clarified.title.isEmpty {
                clarified.resultType = "愿望"
                clarified.isAbstract = true
            }
        case "TYPE_3", "价值观表达":
            if clarified.title.isEmpty {
                clarified.resultType = "愿望"
                clarified.isAbstract = true
            }
        case "TYPE_4", "情绪表达":
            if clarified.title.isEmpty {
                clarified.resultType = "愿望"
                clarified.isAbstract = true
            }
        case "TYPE_5", "身份表达":
            if clarified.title.isEmpty {
                clarified.resultType = "方向"
                clarified.isAbstract = true
            }
        case "TYPE_6", "手段表达":
            if clarified.title.isEmpty {
                clarified.resultType = "手段"
                clarified.isAbstract = true
            }
        default:
            break
        }
    }

    private static func applyJudgeTurnFields(_ payload: TurnPayload, to clarified: inout ClarifiedResult) {
        let finalGoal = payload.finalGoal?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.finalResult?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let whyFinal = payload.whyFinal?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.whyClear?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if !finalGoal.isEmpty {
            clarified.title = finalGoal
            clarified.resultType = "结果"
            clarified.isAbstract = isAbstractWish(finalGoal)
        } else if let recommended = recommendedText(from: payload.aiRecommended),
                  !recommended.isEmpty,
                  clarified.title.isEmpty {
            clarified.title = recommended
            clarified.isAbstract = isAbstractWish(recommended)
        }

        if !whyFinal.isEmpty {
            clarified.motivation = whyFinal
        } else if let reason = payload.aiRecommended?.reason?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !reason.isEmpty,
                  clarified.motivation.isEmpty {
            clarified.motivation = reason
        }

        let original = payload.originalInput?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? payload.userOriginalInput?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let original, !original.isEmpty, clarified.subtitle.isEmpty {
            clarified.subtitle = original
        }

        applyExpressionTypeFields(payload, to: &clarified)

        if let inputType = payload.inputType?.trimmingCharacters(in: .whitespacesAndNewlines), !inputType.isEmpty {
            switch inputType {
            case "具体结果":
                clarified.resultType = "结果"
                clarified.isAbstract = false
            case "抽象表达":
                if finalGoal.isEmpty, clarified.title.isEmpty {
                    clarified.resultType = "愿望"
                    clarified.isAbstract = true
                }
            default:
                break
            }
        }

        if let understanding = payload.aiUnderstanding {
            var basis: [String] = []
            if let surface = understanding.surfaceExpression?.trimmingCharacters(in: .whitespacesAndNewlines), !surface.isEmpty {
                basis.append("表面表达：\(surface)")
            }
            if let result = understanding.possibleResult?.trimmingCharacters(in: .whitespacesAndNewlines), !result.isEmpty {
                basis.append("可能想要的结果：\(result)")
            }
            if let method = understanding.possibleMethod?.trimmingCharacters(in: .whitespacesAndNewlines), !method.isEmpty {
                basis.append("可能使用的手段：\(method)")
            }
            if let motivation = understanding.possibleMotivation?.trimmingCharacters(in: .whitespacesAndNewlines), !motivation.isEmpty {
                basis.append("可能隐藏的动机：\(motivation)")
            }
            if !basis.isEmpty {
                clarified.judgmentBasis = basis
            }
        }

        if let resultType = payload.resultType?.trimmingCharacters(in: .whitespacesAndNewlines), !resultType.isEmpty {
            clarified.resultType = resultType
            if finalGoal.isEmpty, clarified.title.isEmpty {
                clarified.isAbstract = resultType != "结果"
            }
        }

        var basis = clarified.judgmentBasis
        if let primary = payload.primaryCategory?.trimmingCharacters(in: .whitespacesAndNewlines), !primary.isEmpty {
            basis.append("一级分类：\(primary)")
        }
        if let secondary = payload.secondaryCategory?.trimmingCharacters(in: .whitespacesAndNewlines), !secondary.isEmpty {
            basis.append("二级分类：\(secondary)")
        }
        if let stage = payload.userStage?.trimmingCharacters(in: .whitespacesAndNewlines), !stage.isEmpty {
            basis.append("用户阶段：\(stage)")
        }
        if let method = payload.methodCategory?.trimmingCharacters(in: .whitespacesAndNewlines), !method.isEmpty {
            basis.append("手段：\(method)")
        }

        let libraryCandidates = payload.internalCandidateResults?
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let structuredCandidates = payload.candidateResults ?? payload.candidateGoals
        if let libraryCandidates, !libraryCandidates.isEmpty {
            basis.append("案例库候选（\(libraryCandidates.count) 项）：")
            basis.append(contentsOf: libraryCandidates.prefix(5).map { "· \($0)" })
        } else if let candidates = structuredCandidates, !candidates.isEmpty {
            basis.append("候选结果（\(candidates.count) 项）：")
            basis.append(contentsOf: candidates.compactMap { item in
                guard let text = candidateGoalText(from: item), !text.isEmpty else { return nil }
                if let id = item.id?.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty {
                    return "· \(id). \(text)"
                }
                return "· \(text)"
            })
        }
        if !basis.isEmpty {
            clarified.judgmentBasis = basis
        }

        if payload.canProceedToValidation == true, !finalGoal.isEmpty {
            clarified.resultType = "结果"
            clarified.isAbstract = isAbstractWish(finalGoal)
        }
    }

    private static func recommendedText(from payload: RecommendedPayload?) -> String? {
        guard let payload else { return nil }
        let result = payload.result?.trimmingCharacters(in: .whitespacesAndNewlines)
        let goal = payload.goal?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let result, !result.isEmpty { return result }
        if let goal, !goal.isEmpty { return goal }
        return nil
    }

    private static func candidateGoalText(from item: CandidateGoalPayload) -> String? {
        let result = item.result?.trimmingCharacters(in: .whitespacesAndNewlines)
        let goal = item.goal?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let result, !result.isEmpty { return result }
        if let goal, !goal.isEmpty { return goal }
        return nil
    }

    private static func parseConfidenceHint(from lines: [String]) -> String {
        if let index = lines.firstIndex(where: { $0 == "AI认为：" || $0.hasPrefix("AI认为：") }) {
            if lines[index] == "AI认为：", index + 1 < lines.count {
                let next = lines[index + 1].trimmingCharacters(in: .whitespacesAndNewlines)
                if !next.isEmpty, !next.hasPrefix("【"), next != "⸻" {
                    return next
                }
            }
            if lines[index].hasPrefix("AI认为："), lines[index].count > "AI认为：".count {
                return String(lines[index].dropFirst("AI认为：".count)).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        if let inline = lines.first(where: { $0.hasPrefix("AI认为：") && $0.count > "AI认为：".count }) {
            return String(inline.dropFirst("AI认为：".count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }

    private static func parseStructuredResult(from text: String) -> ClarifiedResult? {
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        func value(after header: String) -> String {
            guard let index = lines.firstIndex(where: { $0.contains(header) }) else { return "" }
            let line = lines[index]
            if let colonRange = line.range(of: "：") ?? line.range(of: ":") {
                let inline = String(line[colonRange.upperBound...])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !inline.isEmpty, inline != "⸻" { return inline }
            }
            return lines.dropFirst(index + 1).first(where: {
                !$0.isEmpty && !$0.hasPrefix("【") && $0 != "⸻"
            }) ?? ""
        }

        let currentResult = value(after: "当前结果")
        let resultDescription = value(after: "结果描述")
        let whyChosen = value(after: "为什么选择它")
        let deferPrimary = value(after: "暂时放下")
        let deferList = deferPrimary.isEmpty ? value(after: "放弃清单") : deferPrimary

        var judgmentBasis: [String] = []
        if let basisStart = lines.firstIndex(where: { $0.contains("AI判断依据") || $0.contains("判断依据") }) {
            judgmentBasis = lines.dropFirst(basisStart + 1)
                .prefix(while: { !$0.hasPrefix("【") && $0 != "⸻" && !$0.isEmpty })
                .map { $0.hasPrefix("·") || $0.hasPrefix("*") ? String($0.dropFirst()).trimmingCharacters(in: .whitespaces) : $0 }
        }

        let title = currentResult.isEmpty
            ? (value(after: "北极星结果").isEmpty ? value(after: "用户真正想实现的结果") : value(after: "北极星结果"))
            : currentResult
        let subtitle = resultDescription.isEmpty ? value(after: "当前主线") : resultDescription
        let motivation = whyChosen.isEmpty ? value(after: "为什么是这个") : whyChosen

        guard !title.isEmpty || !subtitle.isEmpty else { return nil }
        return ClarifiedResult(
            title: title,
            subtitle: subtitle,
            motivation: motivation,
            deferList: deferList,
            judgmentBasis: judgmentBasis,
            aiConfidenceHint: parseConfidenceHint(from: lines),
            isAbstract: isAbstractWish(title.isEmpty ? subtitle : title)
        )
    }

    /// 聊天/UI 展示用：去掉内部结果 token，避免把 JSON 乱码显示给用户。
    static func displayContent(for text: String) -> String {
        var cleaned = text
        while let open = cleaned.range(of: resultTokenOpen),
              let close = cleaned.range(of: resultTokenClose, range: open.upperBound ..< cleaned.endIndex) {
            cleaned.removeSubrange(open.lowerBound ..< close.upperBound)
        }
        return cleaned
            .replacingOccurrences(of: "E 以上都不是", with: ResultClarificationGlobalRules.correctionOptionLine)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func peelResultToken(from text: String) -> ClarifiedResult? {
        guard let open = text.range(of: resultTokenOpen),
              let close = text.range(of: resultTokenClose, range: open.upperBound ..< text.endIndex)
        else { return nil }
        let inner = String(text[open.upperBound ..< close.lowerBound])
        guard let data = inner.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(ClarifiedResult.self, from: data)
        else { return nil }
        return decoded
    }

    private static func encodeResultToken(_ result: ClarifiedResult) -> String {
        (try? String(data: JSONEncoder().encode(result), encoding: .utf8)) ?? ""
    }

    private static func normalizedJSONText(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("```") {
            text = text
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    private enum CalibrationChoice {
        case acceptRecommended
        case needsTweak
        case redefine
    }

    private struct ParsedCalibration {
        let choice: CalibrationChoice?
        let explicitGoal: String?
    }

    private static func parseUserCalibration(_ text: String) -> ParsedCalibration {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return .init(choice: nil, explicitGoal: nil) }

        // 单字母 A/B/C/D/E 仅作歧义树选项，由 processTurn 处理；勿当作校准语义
        if normalized.contains("就是这个") || normalized.contains("选a") || normalized.contains("选 A")
            || (normalized == "确认" || (normalized.hasPrefix("确认") && !normalized.contains("不"))) {
            return .init(choice: .acceptRecommended, explicitGoal: nil)
        }
        if normalized.contains("接近") && normalized.contains("改")
            || normalized.contains("选b") || normalized.contains("选 B")
            || normalized.contains("调整") {
            return .init(choice: .needsTweak, explicitGoal: nil)
        }
        if normalized.contains("以上都不是") || normalized.contains("都不是")
            || normalized.contains("我真正想要") || normalized.contains("真正想要的是") {
            return .init(choice: .redefine, explicitGoal: extractExplicitGoal(from: normalized))
        }
        return .init(choice: nil, explicitGoal: nil)
    }

    private static func extractExplicitGoal(from text: String) -> String? {
        let separators = ["我真正想要的是", "真正想要的是", "我想要的是", "其实是", "应该是"]
        for separator in separators {
            if let range = text.range(of: separator) {
                let goal = String(text[range.upperBound...])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .trimmingCharacters(in: CharacterSet(charactersIn: "：:，,。._"))
                if !goal.isEmpty { return goal }
            }
        }
        return nil
    }

    private static func classificationRecommendedGoal(from prior: ClarifiedResult, anchor: String) -> String {
        if !prior.title.isEmpty, !isAbstractWish(prior.title) {
            return prior.title
        }
        for basis in prior.judgmentBasis {
            if basis.contains("推荐收成：") {
                return basis.replacingOccurrences(of: "推荐收成：", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        let classification = ResultClarificationClassifier.classify(userInput: anchor)
        if !classification.recommendedResult.isEmpty {
            return classification.recommendedResult
        }
        return classification.candidateResults.first ?? ""
    }

    private static func isValueExpression(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return false }

        let valueMarkers = [
            "成功", "优秀", "财富自由", "改变命运", "翻身", "有价值", "证明自己", "厉害", "幸福", "有出息",
            "活出价值", "活出意义", "不想平庸", "人生意义", "更好的人", "很厉害", "成功人士", "有价值的人",
            "优秀的人", "厉害的人", "变优秀", "变优秀", "自律变强", "变得更好",
        ]
        if valueMarkers.contains(where: { normalized.contains($0) }) { return true }
        if normalized.contains("成为") && normalized.contains("的人") { return true }
        return false
    }

    private static func valueExpressionNavigation(for text: String) -> NavigationTranslation? {
        guard isValueExpression(text) else { return nil }
        let anchor = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = anchor.lowercased()

        if lower.contains("财富自由") || lower.contains("财务自由") {
            return NavigationTranslation(
                reply: """
                【财富自由不是结果】
                因为：无法验证 / 无法判断 / 无法进入下一步
                财富自由可能代表：
                A 存款达到100万
                B 月收入达到1万
                C 被动收入覆盖生活费
                D 资产达到500万
                E 以上都不是
                请选择最接近的一项。
                """,
                options: [
                    "存款达到100万",
                    "月收入达到1万",
                    "被动收入覆盖生活费",
                    "资产达到500万",
                ]
            )
        }

        if lower.contains("成功") || lower.contains("翻身") || lower.contains("改变命运") || lower.contains("证明自己")
            || lower.contains("事业") {
            let options = concreteOptions(from: "事业", fallback: [
                "获得第一个付费客户",
                "月收入达到1万元",
                "完成一个可收费产品",
                "获得100位真实用户",
            ])
            return NavigationTranslation(
                reply: buildTranslationReply(
                    header: "【这不是结果】",
                    reason: "因为：无法验证 / 无法判断 / 无法进入下一步",
                    anchor: anchor,
                    hint: "可能代表",
                    options: options
                ),
                options: options
            )
        }

        return genericExcellenceNavigation(for: anchor)
    }

    private static func genericExcellenceNavigation(for text: String) -> NavigationTranslation? {
        let anchor = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !anchor.isEmpty else { return nil }
        let options = [
            "掌握一项可收费技能",
            "月收入达到1万元",
            "连续30天完成计划",
            "完成一个代表作品",
        ]
        return NavigationTranslation(
            reply: buildTranslationReply(
                header: "【这不是结果】",
                reason: "因为：无法验证 / 无法判断 / 无法进入下一步",
                anchor: anchor,
                hint: "无法直接验收。你必须选择",
                options: options
            ),
            options: options
        )
    }

    private static func valueExpressionTranslationReply(for text: String) -> String? {
        valueExpressionNavigation(for: text)?.reply
    }

    /// 从案例库取前 4 项具体结果，不足时用 fallback 补齐。
    private static func concreteOptions(from primaryCategory: String, fallback: [String]) -> [String] {
        let fromLibrary = ResultClarificationCaseLibrary.specificResults(for: primaryCategory).prefix(4)
        let merged = Array(fromLibrary) + fallback
        var seen = Set<String>()
        var result: [String] = []
        for item in merged {
            let trimmed = item.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !seen.contains(trimmed) else { continue }
            seen.insert(trimmed)
            result.append(trimmed)
            if result.count >= 4 { break }
        }
        return result
    }

    private static func buildTranslationReply(
        header: String,
        reason: String,
        anchor: String,
        hint: String,
        options: [String]
    ) -> String {
        let labels = ["A", "B", "C", "D"]
        let lines = options.prefix(4).enumerated().map { "\(labels[$0.offset]) \($0.element)" }
        let optionBlock = lines.joined(separator: "\n")
        return """
        \(header)
        \(reason)
        「\(anchor)」\(hint)：
        \(optionBlock)
        E 以上都不是
        请选择最接近的一项。
        """
    }

    private static func genericExcellenceTranslationReply(for text: String) -> String? {
        genericExcellenceNavigation(for: text)?.reply
    }

    private static func isAbstractWish(_ text: String) -> Bool {
        if isValueExpression(text) { return true }
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let abstractWords = [
            "财富自由", "变优秀", "幸福", "成功", "人际关系好", "自律变强", "变得更好",
            "创业成功", "更自律", "更幸福", "提升自己", "更健康", "成为厉害的人", "改变人生",
            "改变命运", "翻身", "证明自己", "不想平庸", "活出价值", "找到方向", "变好",
            "赚钱", "更优秀", "厉害", "自由", "做出一番事业", "有出息", "优秀", "有价值",
        ]
        return abstractWords.contains { normalized.localizedCaseInsensitiveContains($0) }
    }

    private static func classifyInput(_ text: String) -> String {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return "愿望" }

        if normalized.contains("每天") || normalized.hasPrefix("每天") {
            return "手段"
        }
        if ["开发", "考研", "开公司", "RMP", "做项目"].contains(where: { normalized.localizedCaseInsensitiveContains($0) }) {
            return "项目"
        }
        if ["创业", "减肥", "学英语", "提升能力", "学习"].contains(where: { normalized.localizedCaseInsensitiveContains($0) }) {
            return "方向"
        }
        if !isAbstractWish(normalized),
           [
            "达到", "获得", "通过", "考过", "考到", "拿到", "万", "公斤", "分", "用户", "收入", "上线",
            "四级", "六级", "雅思", "托福", "证书", "资格证", "考试",
           ].contains(where: { normalized.localizedCaseInsensitiveContains($0) }) {
            return "结果"
        }
        if isAbstractWish(normalized) {
            return "愿望"
        }
        return "方向"
    }

    private static func buildCaseLibraryPromptAddon(
        userMessage: String,
        userHistory: [String],
        priorResult: ClarifiedResult? = nil
    ) -> String {
        if let detection = ResultClarificationSpecificGoalEngine.detect(userInput: userMessage),
           detection.isSpecificGoal {
            return ResultClarificationSpecificGoalEngine.buildRuntimeAddon(for: detection)
        }

        if isValueExpression(userMessage) {
            return """
            【裁判长指令 · 价值观表达】
            当前输入属于 TYPE_3，currentStage=navigation，禁止案例库。
            reply 用 A/B/C/D/E 翻译；选完后进入 clarify 沿歧义树精炼，禁止直接 confirm。
            \(ResultClarificationRefinement.noEarlyFinishRule)
            """
        }

        let draftGoal = priorResult?.draftGoal.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? priorResult?.title.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? userMessage
        let stage = priorResult?.currentStage ?? ""
        let anchorWish = priorResult?.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? userHistory.first
            ?? userMessage
        let category = priorResult?.currentCategory.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? ResultClarificationClarifyTree.detectCategory(for: draftGoal)
            ?? ResultClarificationClassifier.classify(userInput: userMessage).primaryCategory

        var parts: [String] = []
        if stage == "navigation" || stage == "clarify" {
            parts.append(ResultClarificationRefinement.noEarlyFinishRule)
        }
        if let templateMatch = ResultClarificationCaseLibrary.matchStandardTemplate(
            userInput: anchorWish,
            conversationHistory: userHistory
        ) {
            parts.append(ResultClarificationCaseLibrary.buildStandardTemplatePromptAddon(for: templateMatch))
        }

        let clarifyAddon = ResultClarificationClarifyTree.buildPromptAddon(
            goal: draftGoal,
            primaryCategory: category.isEmpty ? nil : category
        )

        if stage == "clarify" || stage == "confirm" || ResultClarificationClarifyTree.needsClarification(draftGoal) {
            if !clarifyAddon.isEmpty {
                parts.append(clarifyAddon)
                return parts.joined(separator: "\n\n")
            }
        }

        if ResultClarificationClassifier.needsAmbiguityClarification(userMessage) {
            if !clarifyAddon.isEmpty { parts.append(clarifyAddon) }
            return parts.isEmpty ? ResultClarificationRefinement.noEarlyFinishRule : parts.joined(separator: "\n\n")
        }

        let classification = ResultClarificationClassifier.classify(userInput: userMessage)
        if !clarifyAddon.isEmpty { parts.append(clarifyAddon) }

        if !classification.primaryCategory.isEmpty {
            parts.append(ResultClarificationClassifier.buildInternalPromptAddon(classification: classification))
        } else if let match = ResultClarificationCaseLibrary.matchCategory(
            userInput: userMessage,
            conversationHistory: Array(userHistory.dropLast())
        ) {
            parts.append(ResultClarificationCaseLibrary.buildInternalPromptAddon(
                match: match,
                userInput: userMessage,
                conversationHistory: userHistory
            ))
        }
        return parts.joined(separator: "\n\n")
    }

    private static func localFollowUpReply(
        for text: String,
        kind: String,
        history: [ExpeditionChatMessage] = []
    ) -> String {
        let anchor = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let classification = ResultClarificationClassifier.classify(userInput: anchor)
        if !classification.primaryCategory.isEmpty {
            return ResultClarificationClassifier.buildReasoningReply(classification: classification)
        }

        let userHistory = history
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if let match = ResultClarificationCaseLibrary.matchCategory(
            userInput: anchor,
            conversationHistory: userHistory.filter { $0 != anchor }
        ) {
            return ResultClarificationCaseLibrary.buildReasoningFollowUp(
                match: match,
                userInput: anchor,
                conversationHistory: userHistory
            )
        }

        switch kind {
        case "项目":
            return """
            你说「\(anchor)」，做项目通常可以收成多种不同结果，比如上线、获得用户、获得收入、持续运营等。

            结合你的表达，我更想先确认：你心里真正想验收的是哪一类结果？
            可以直接用一句话说出你最想达成的具体结果。
            """
        case "手段":
            return """
            你坚持「\(anchor)」，手段本身不是结果。

            结合你的表达，你更想通过它换来什么可验证的变化？比如能力提升、收入、里程碑或稳定习惯。
            请用一句话说出你最想达成的具体结果。
            """
        default:
            return """
            当你说「\(anchor)」时，这类表达通常包含多种不同含义。

            结合你的说法，你更接近哪一种具体、可验证的结果？
            请直接告诉我你心里真正想达成的那一项；若有偏差我会继续帮你收成。
            """
        }
    }
}
