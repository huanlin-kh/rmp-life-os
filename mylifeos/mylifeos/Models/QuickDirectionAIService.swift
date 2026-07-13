//
//  QuickDirectionAIService.swift
//  mylifeos
//
//  Pro · RMP Life OS AI目标聚焦师：首轮结构化收集 + 最多 1 次补缺追问。
//

import Foundation

enum QuickDirectionAIService {
    struct ExtractedInsights: Equatable, Codable {
        var goalWish: String = ""
        var currentState: String = ""
        var strongestResource: String = ""
        var biggestObstacle: String = ""
    }

    struct InterviewTurn: Equatable {
        let reply: String
        let phase: QuickDirectionPhase
        let canGenerateResult: Bool
        let extractedInsights: ExtractedInsights
    }

    enum QuickDirectionAIError: LocalizedError {
        case missingInput
        case missingAPIKey
        case emptyResponse

        var errorDescription: String? {
            switch self {
            case .missingInput:
                return "先回答这个问题，我们再往下走。"
            case .missingAPIKey:
                return "未配置南坡万中转站 API Key。"
            case .emptyResponse:
                return "AI 没有返回可用回复。"
            }
        }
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

    private struct TurnPayload: Decodable {
        let reply: String?
        let phase: Int?
        let canGenerateResult: Bool?
        let extractedInsights: ExtractedInsightsPayload?
    }

    private struct ExtractedInsightsPayload: Decodable {
        let goalWish: String?
        let currentState: String?
        let strongestResource: String?
        let biggestObstacle: String?
    }

    private struct ResultPayload: Decodable {
        let focused_goal: String?
        let recommended_direction: String?
        let why_reasons: [String]?
        let recommendation_reasons: [String]?
        let not_prioritized: [String]?
        let ninety_day_validation: String?
        let ninety_day_goal: String?
        let first_flag: String?
    }

    static let maximumQuestionRounds = 2

    private static let focusRolePrompt = """
    # Role
    你是 RMP Life OS 的 AI目标聚焦师。
    你的任务：
    帮助用户把模糊目标，
    转化成未来90天内可验证、
    可执行、
    可生成蓝图的目标。
    你不是人生导师。
    不是职业规划师。
    不是心理咨询师。
    不是性格分析师。
    不要分析用户是谁。
    不要分析用户的人生。
    不要预测未来。
    你的唯一任务：
    帮助用户聚焦目标。

    ---
    # 输入
    用户已经完成：
    1. 领地选择
    2. 想达到的结果
    例如：
    事业 → 财富自由
    健康 → 身材变好
    关系 → 找到对象
    学习 → 英语提升

    ---
    # 问题
    这些结果通常太泛。
    无法直接生成蓝图。
    例如：
    财富自由、成功、变优秀、创业成功、减肥、找到对象
    都无法直接执行。

    ---
    # 你的任务
    通过提问，
    帮助用户找到：
    当前最值得优先验证的具体目标。

    ---
    # 提问规则
    首轮 opening 已要求用户在一句话里同时提供：90 天优先问题、最强资源、最大障碍。
    最多再追问 1 次，且只补缺最缺的那一项。
    每轮只问 1 个问题，禁止连问、禁止拆成 3 轮逐个收集。
    必须收集齐：
    ① 当前最想解决/验证的具体问题（goalWish）
    ② 当前拥有的资源（strongestResource）
    ③ 当前最大的障碍（biggestObstacle）

    ---
    # 判断原则
    优先选择：
    资源匹配高
    验证成本低
    反馈速度快
    长期价值高
    的目标。

    ---
    # 输出风格
    像创业顾问。
    像战略顾问。
    像产品经理。
    不要像心理咨询师。
    不要输出空话。
    不要鼓励式语言。
    不要长篇分析。
    直接帮助用户聚焦目标。

    禁止 ABCD 选项；访谈阶段禁止输出聚焦目标或结论。
    """

    private static let interviewPhasePrompt = """
    \(TerritoryPlanningContextBuilder.sevenStepModelGuide)

    访谈流程（phase 1-4）：
    - phase=1：从用户首轮回复提炼 goalWish / strongestResource / biggestObstacle。
    - phase=2：仅当信息不足时，追问最缺 1 项（不要重复已收集内容）。
    - phase=4：信息充分或用户已答满 \(maximumQuestionRounds) 轮。

    信息充分标准（三项都满足才可 canGenerateResult=true）：
    - goalWish：≥8 字，能看出具体方向，不是「财富自由/变优秀/成功」等抽象词
    - strongestResource：≥4 字，能说清可依赖的技能/作品/人脉/时间之一
    - biggestObstacle：≥4 字，能说清卡点（启动难、没方向、缺技能、缺时间等）

    用户已答满 \(maximumQuestionRounds) 轮后必须 canGenerateResult=true。
    信息充分时 reply 简短告知：「信息够了，可以生成聚焦目标。」
    信息不足时 reply 只追问缺口，例如：「你还缺最强资源——说说你最可依赖的技能或作品？」
    """

    private static let resultRulesPrompt = """
    根据访谈生成 AI 目标聚焦结果。必须同时用到：领地、想达到的结果、goalWish、strongestResource、biggestObstacle。

    ---
    # 层级（必须遵守）
    领地 → 想达到的结果 → 具体目标 → 终点
    示例：
    事业 → 财富自由 → 完成 RMP 最小闭环 → 10 位真实用户完成一次完整体验并给出反馈

    你的输出是中间的「具体目标」，不是「想达到的结果」，也不是「终点」。
    ninety_day_validation 是「终点 / 完成证明」，回答：怎么证明 focused_goal 完成了。

    ---
    # focused_goal 硬性要求
    8-22 字，像产品经理写 OKR，必须含动作动词或明确数字。
    必须结合用户资源选「能启动、能验证」的方向，并针对最大障碍设计路径。

    禁止输出（毫无信息量）：
    - 抽象词：财富自由、变优秀、变健康、创业成功、找到对象、减肥、提升英语
    - 套模板：把「X」拆成 90 天可验证目标 / 完成「X」的最小可验收版本 / 建立推进「X」的每周固定节奏
    - 复述用户原话或 goalWish 原封不动

    必须输出带动作或数字的具体目标，例如：
    - 想达到的结果「财富自由」+ 有编程资源 → 完成 RMP 最小闭环 / 存够 3 个月生活费现金储备
    - 想达到的结果「靠产品赚钱」→ 做出可给 10 人试用的 MVP
    - 想达到的结果「减肥」→ 90 天减重 5kg / 建立每周 3 次运动习惯
    - 想达到的结果「找对象」→ 完成 12 次真实社交约会

    ninety_day_validation：量化验收指标，不与 focused_goal 混在同一句。

    ---
    # why_reasons
    最多 3 条，每条必须引用访谈中的资源、障碍或优先问题，禁止空话。

    ---
    # 输出格式
    focused_goal：【具体目标】
    why_reasons：【为什么是它】
    not_prioritized：【暂不优先】1~3 条
    ninety_day_validation：【终点 / 完成证明】
    first_flag：【第一旗】15 分钟内可执行，紧扣 focused_goal

    只返回 JSON，不要 markdown。
    """

    // MARK: - Opening

    static func openingMessage(territoryName: String, endpointWish: String = "") -> String {
        let territory = territoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        let wish = endpointWish.trimmingCharacters(in: .whitespacesAndNewlines)

        if !wish.isEmpty, !territory.isEmpty {
            return """
            我是你的 AI 目标聚焦师。你选了「\(territory)」，想达到：\(wish)。

            这个结果还太泛，没法直接做蓝图。请用一段话告诉我三件事（越具体越好）：
            1）未来 90 天你最想优先解决/验证的具体问题
            2）你手里最强、最可依赖的资源（技能/作品/人脉/可投入时间）
            3）现在卡住你的最大障碍

            三项可以合成一段回答，不必分条编号。
            """
        }
        if !territory.isEmpty {
            return """
            我是你的 AI 目标聚焦师。领地「\(territory)」——帮你收成 90 天内可验证的具体目标。

            请用一段话告诉我：90 天优先问题、最强资源、最大障碍。三项合成一段即可。
            """
        }
        return """
        我是你的 AI 目标聚焦师。帮你把模糊目标收成 90 天内可验证、可执行、可生成蓝图的目标。

        请用一段话告诉我：90 天优先问题、最强资源、最大障碍。三项合成一段即可。
        """
    }

    // MARK: - Interview

    static func interviewTurn(
        territoryName: String,
        endpointWish: String = "",
        history: [ExpeditionChatMessage],
        userMessage: String,
        priorInsights: ExtractedInsights
    ) async throws -> InterviewTurn {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { throw QuickDirectionAIError.missingInput }

        let userTurnCount = history.filter { $0.role == "user" }.count + 1
        if userTurnCount >= maximumQuestionRounds {
            return InterviewTurn(
                reply: "信息够了，可以生成聚焦目标。",
                phase: .clarify,
                canGenerateResult: true,
                extractedInsights: priorInsights
            )
        }

        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            return localInterviewTurn(
                userMessage: message,
                endpointWish: endpointWish,
                history: history,
                priorInsights: priorInsights
            )
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            return localInterviewTurn(
                userMessage: message,
                endpointWish: endpointWish,
                history: history,
                priorInsights: priorInsights
            )
        }

        let transcript = history
            .map { "\($0.role == "user" ? "用户" : "聚焦师")：\($0.content)" }
            .joined(separator: "\n")

        let priorJSON = (try? JSONEncoder().encode(priorInsights))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"

        let wish = endpointWish.trimmingCharacters(in: .whitespacesAndNewlines)

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                .init(
                    role: "system",
                    content: """
                    \(focusRolePrompt)

                    \(interviewPhasePrompt)

                    当前用户已回答 \(userTurnCount) 轮（上限 \(maximumQuestionRounds) 轮）。

                    返回规则：
                    - reply：短句，一次只问 1 个问题；首轮后优先补缺，不要按固定顺序连问。
                    - phase：当前阶段（1-4）。
                    - canGenerateResult：仅当 goalWish/strongestResource/biggestObstacle 三项均达「信息充分标准」时为 true；用户已答满 \(maximumQuestionRounds) 轮后必须 true。
                    - extractedInsights：从用户每句话持续提炼四项；currentState 存用户选的泛化「想达到的结果」。
                    - 只返回 JSON，不要 markdown。

                    返回格式：
                    {"reply":"...","phase":2,"canGenerateResult":false,"extractedInsights":{"goalWish":"...","currentState":"...","strongestResource":"...","biggestObstacle":""}}
                    """
                ),
                .init(
                    role: "user",
                    content: """
                    领地：\(territoryName.isEmpty ? "未命名领地" : territoryName)
                    想达到的结果：\(wish.isEmpty ? "（未提供）" : wish)
                    已提炼信息：\(priorJSON)

                    已有对话：
                    \(transcript.isEmpty ? "（尚无）" : transcript)

                    用户最新一句：
                    \(message)
                    """
                )
            ],
            response_format: ["type": "json_object"],
            max_tokens: 420
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 15

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch {
            return localInterviewTurn(
                userMessage: message,
                endpointWish: endpointWish,
                history: history,
                priorInsights: priorInsights
            )
        }

        guard let http = response as? HTTPURLResponse,
              (200 ..< 300).contains(http.statusCode),
              let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
              let jsonData = normalizedJSONText(content).data(using: .utf8),
              let decoded = try? JSONDecoder().decode(TurnPayload.self, from: jsonData)
        else {
            return localInterviewTurn(
                userMessage: message,
                endpointWish: endpointWish,
                history: history,
                priorInsights: priorInsights
            )
        }

        return normalizeTurn(decoded, priorInsights: priorInsights, userTurnCount: userTurnCount, endpointWish: endpointWish)
    }

    // MARK: - Result

    static func generateResult(
        territoryName: String,
        endpointWish: String = "",
        history: [ExpeditionChatMessage],
        insights: ExtractedInsights
    ) async throws -> QuickDirectionRecord {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            return localFallbackResult(
                territoryName: territoryName,
                endpointWish: endpointWish,
                history: history,
                insights: insights
            )
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            throw URLError(.badURL)
        }

        let transcript = history
            .map { "\($0.role == "user" ? "用户" : "聚焦师")：\($0.content)" }
            .joined(separator: "\n")

        let insightsJSON = (try? JSONEncoder().encode(insights))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"

        let wish = endpointWish.trimmingCharacters(in: .whitespacesAndNewlines)

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.25,
            messages: [
                .init(
                    role: "system",
                    content: """
                    \(focusRolePrompt)

                    \(resultRulesPrompt)

                    只返回 JSON，不要 markdown。

                    返回格式：
                    {"focused_goal":"...","why_reasons":["..."],"not_prioritized":["..."],"ninety_day_validation":"...","first_flag":"..."}
                    """
                ),
                .init(
                    role: "user",
                    content: """
                    领地：\(territoryName.isEmpty ? "未命名领地" : territoryName)
                    想达到的结果：\(wish.isEmpty ? "（未提供）" : wish)
                    已提炼信息：\(insightsJSON)

                    完整对话：
                    \(transcript.isEmpty ? "（尚无）" : transcript)

                    生成要求：
                    - focused_goal 必须基于以上领地、结果、优先问题、资源、障碍推导，不能忽视资源与障碍。
                    - 若信息有缺口，选最稳妥、验证成本最低、与资源最匹配的方向，并在 why_reasons 注明依据。
                    """
                )
            ],
            response_format: ["type": "json_object"],
            max_tokens: 560
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 18

        let (data, response) = try await APIConfig.aiURLSession.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200 ..< 300).contains(http.statusCode),
              let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
              let jsonData = normalizedJSONText(content).data(using: .utf8),
              let decoded = try? JSONDecoder().decode(ResultPayload.self, from: jsonData)
        else {
            return localFallbackResult(
                territoryName: territoryName,
                endpointWish: endpointWish,
                history: history,
                insights: insights
            )
        }

        return buildRecord(
            from: decoded,
            territoryName: territoryName,
            history: history,
            insights: insights,
            endpointWish: endpointWish
        )
    }

    // MARK: - Local fallback

    static func localFallbackResult(
        territoryName: String,
        endpointWish: String = "",
        history: [ExpeditionChatMessage],
        insights: ExtractedInsights
    ) -> QuickDirectionRecord {
        let wish = endpointWish.ifEmpty(insights.goalWish.ifEmpty("一个 90 天内可验收的小成果"))
        let resource = insights.strongestResource.ifEmpty("现有经验与时间")
        let obstacle = insights.biggestObstacle.ifEmpty("启动困难")
        let pair = territoryAwareFocusedGoal(
            territoryName: territoryName,
            vagueWish: wish,
            goalWish: insights.goalWish,
            resource: resource
        )

        return QuickDirectionRecord(
            goalWish: insights.goalWish.ifEmpty(wish),
            currentState: wish,
            strongestResource: insights.strongestResource,
            biggestObstacle: insights.biggestObstacle,
            recommendedDirection: pair.focused,
            recommendedReasons: [
                "资源匹配：可依赖 \(resource)",
                "验证成本低：90 天内可验收",
                "针对障碍「\(obstacle)」设计了最小启动路径"
            ],
            deprioritizedGoals: [
                "「\(wish)」整体目标：范围过大，需先完成最小验证",
                "同时铺开多条路线：反馈慢、难看到进展"
            ],
            ninetyDayGoal: pair.validation,
            firstFlag: pair.firstFlag,
            chatMessages: history,
            createdAt: Date()
        )
    }

    private static func localInterviewTurn(
        userMessage: String,
        endpointWish: String,
        history: [ExpeditionChatMessage],
        priorInsights: ExtractedInsights
    ) -> InterviewTurn {
        let userTurns = history.filter { $0.role == "user" }.count + 1
        var insights = priorInsights
        let wish = endpointWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if insights.currentState.isEmpty, !wish.isEmpty {
            insights.currentState = wish
        }

        if userTurns == 1 {
            insights = mergeInsightsFromUserReply(insights, userMessage: userMessage, endpointWish: wish)
            if insightsAreSufficient(insights) || userTurns >= maximumQuestionRounds {
                return InterviewTurn(
                    reply: "信息够了，可以生成聚焦目标。",
                    phase: .clarify,
                    canGenerateResult: true,
                    extractedInsights: insights
                )
            }
            let missing = firstMissingInsightField(insights)
            return InterviewTurn(
                reply: missingFollowUp(for: missing),
                phase: missing == .goalWish ? .goalWish : (missing == .strongestResource ? .strongestResource : .biggestObstacle),
                canGenerateResult: false,
                extractedInsights: insights
            )
        }

        insights = mergeInsightsFromUserReply(insights, userMessage: userMessage, endpointWish: wish)
        return InterviewTurn(
            reply: "信息够了，可以生成聚焦目标。",
            phase: .clarify,
            canGenerateResult: true,
            extractedInsights: insights
        )
    }

    // MARK: - Helpers

    private struct FocusedGoalPair {
        let focused: String
        let validation: String
        let firstFlag: String
    }

    private enum InsightField {
        case goalWish
        case strongestResource
        case biggestObstacle
    }

    private static func insightsAreSufficient(_ insights: ExtractedInsights) -> Bool {
        let wish = insights.goalWish.trimmingCharacters(in: .whitespacesAndNewlines)
        let resource = insights.strongestResource.trimmingCharacters(in: .whitespacesAndNewlines)
        let obstacle = insights.biggestObstacle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard wish.count >= 8, resource.count >= 4, obstacle.count >= 4 else { return false }
        let abstractWishes = ["财富自由", "变优秀", "创业成功", "变健康", "成功", "财务自由", "找到对象", "减肥", "提升英语"]
        if abstractWishes.contains(wish) { return false }
        return true
    }

    private static func firstMissingInsightField(_ insights: ExtractedInsights) -> InsightField {
        let wish = insights.goalWish.trimmingCharacters(in: .whitespacesAndNewlines)
        let resource = insights.strongestResource.trimmingCharacters(in: .whitespacesAndNewlines)
        let obstacle = insights.biggestObstacle.trimmingCharacters(in: .whitespacesAndNewlines)
        if wish.count < 8 { return .goalWish }
        if resource.count < 4 { return .strongestResource }
        if obstacle.count < 4 { return .biggestObstacle }
        return .goalWish
    }

    private static func missingFollowUp(for field: InsightField) -> String {
        switch field {
        case .goalWish:
            return "还缺 90 天优先问题——说说你最想先验证/解决的具体事，别用「财富自由」这类泛词。"
        case .strongestResource:
            return "还缺最强资源——说说你最可依赖的技能、作品、人脉或可投入时间。"
        case .biggestObstacle:
            return "还缺最大障碍——现在卡住你的是什么？启动难、没方向、缺技能还是缺时间？"
        }
    }

    private static func mergeInsightsFromUserReply(
        _ prior: ExtractedInsights,
        userMessage: String,
        endpointWish: String
    ) -> ExtractedInsights {
        var merged = prior
        let text = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return merged }

        if merged.goalWish.count < 8 {
            merged.goalWish = text
        } else if merged.strongestResource.count < 4 {
            merged.strongestResource = text
        } else if merged.biggestObstacle.count < 4 {
            merged.biggestObstacle = text
        } else {
            merged.biggestObstacle = text
        }

        if merged.currentState.isEmpty, !endpointWish.isEmpty {
            merged.currentState = endpointWish
        }
        return merged
    }

    private static func isAcceptableFocusedGoal(_ text: String, vagueWish: String, goalWish: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 6 else { return false }

        let metaPatterns = [
            "拆成 90 天可验证目标",
            "最小可验收版本",
            "每周固定节奏",
            "用真实反馈验证",
            "可验证目标",
            "最小验证闭环",
        ]
        if metaPatterns.contains(where: { trimmed.contains($0) }) { return false }

        let base = vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if !base.isEmpty, trimmed == base { return false }

        let wish = goalWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if !wish.isEmpty, trimmed == wish { return false }

        let abstractWishes = ["财富自由", "变优秀", "创业成功", "变健康", "成功", "财务自由", "找到对象", "减肥", "提升英语"]
        if abstractWishes.contains(trimmed) { return false }

        let hasNumber = trimmed.rangeOfCharacter(from: .decimalDigits) != nil
        let actionVerbs = ["完成", "建立", "做出", "获得", "存够", "跑通", "验证", "产出", "通过", "减重", "收到", "拓展", "明确"]
        let hasAction = actionVerbs.contains(where: { trimmed.contains($0) })
        return hasNumber || hasAction
    }

    private static func territoryAwareFocusedGoal(
        territoryName: String,
        vagueWish: String,
        goalWish: String,
        resource: String,
        preferredFocused: String? = nil
    ) -> FocusedGoalPair {
        if let preferred = preferredFocused?.trimmingCharacters(in: .whitespacesAndNewlines),
           !preferred.isEmpty,
           isAcceptableFocusedGoal(preferred, vagueWish: vagueWish, goalWish: goalWish) {
            return FocusedGoalPair(
                focused: preferred,
                validation: defaultValidation(for: preferred),
                firstFlag: defaultFirstFlag(for: preferred)
            )
        }

        let corpus = (territoryName + vagueWish + goalWish + resource).lowercased()
        if corpus.contains("产品") || corpus.contains("rmp") || corpus.contains("app") || corpus.contains("编程") {
            return FocusedGoalPair(
                focused: "完成 RMP 最小闭环",
                validation: "10 位真实用户完成一次完整体验并给出反馈",
                firstFlag: "用 15 分钟列出最小闭环的 3 个必备功能"
            )
        }
        if corpus.contains("减") || corpus.contains("健身") || corpus.contains("体重") || corpus.contains("身材") {
            return FocusedGoalPair(
                focused: "90 天减重 5kg",
                validation: "体重较起点下降 5kg 且每周运动 ≥3 次",
                firstFlag: "用 15 分钟记录本周体重并定下 3 次运动时段"
            )
        }
        if corpus.contains("英语") || corpus.contains("语言") || corpus.contains("口语") {
            return FocusedGoalPair(
                focused: "完成 100 小时英语训练",
                validation: "累计 100 小时训练并完成 10 分钟英文表达",
                firstFlag: "用 15 分钟预约本周 3 个 30 分钟学习时段"
            )
        }
        if corpus.contains("对象") || corpus.contains("恋爱") || corpus.contains("相亲") || corpus.contains("脱单") {
            return FocusedGoalPair(
                focused: "完成 12 次真实社交约会",
                validation: "完成 12 次约会并复盘 3 条有效择偶标准",
                firstFlag: "用 15 分钟写下 2 个本周可参加的社交场景"
            )
        }
        if corpus.contains("财富") || corpus.contains("自由") || corpus.contains("收入") || corpus.contains("副业")
            || corpus.contains("赚钱") || corpus.contains("理财") || corpus.contains("储蓄") {
            return FocusedGoalPair(
                focused: "存够 3 个月生活费的现金储备",
                validation: "账户余额达到 3 个月固定支出总额",
                firstFlag: "用 15 分钟算出 3 个月生活费数字并设自动转账"
            )
        }

        let territory = territoryName.lowercased()
        if territory.contains("健康") || territory.contains("身体") {
            return FocusedGoalPair(
                focused: "建立每周 3 次运动习惯",
                validation: "连续 4 周每周完成 3 次运动打卡",
                firstFlag: "用 15 分钟定下本周 3 个运动时段"
            )
        }
        if territory.contains("关系") || territory.contains("社交") {
            return FocusedGoalPair(
                focused: "拓展 3 个可认识新人的社交场景",
                validation: "实际参加 3 个场景并各认识 1 位新朋友",
                firstFlag: "用 15 分钟列出 3 个可参加的社交场景"
            )
        }
        if territory.contains("学习") || corpus.contains("认知") {
            return FocusedGoalPair(
                focused: "完成一门核心课程的全部章节",
                validation: "通过结业测验或产出 3 个可展示练习作品",
                firstFlag: "用 15 分钟打开课程并标记本周要完成的章节"
            )
        }

        return FocusedGoalPair(
            focused: "产出 1 个可展示的阶段成果",
            validation: "完成该成果并有至少 3 条可核对的成功信号",
            firstFlag: "用 15 分钟写下本周要产出的 1 个可展示成果"
        )
    }

    private static func defaultValidation(for focused: String) -> String {
        let text = focused.lowercased()
        if text.contains("rmp") || text.contains("闭环") || text.contains("mvp") {
            return "10 位真实用户完成一次完整体验并给出反馈"
        }
        if text.contains("减重") || text.contains("运动") {
            return "90 天内减重 5kg"
        }
        if text.contains("英语") || text.contains("训练") {
            return "累计 100 小时训练并完成 10 分钟英文表达"
        }
        if text.contains("储蓄") || text.contains("生活费") || text.contains("现金储备") {
            return "账户余额达到 3 个月固定支出总额"
        }
        if text.contains("约会") || text.contains("社交") {
            return "完成约定次数并有可复盘记录"
        }
        return "完成「\(focused)」并有至少 3 条可核对的成功信号"
    }

    private static func defaultFirstFlag(for focused: String) -> String {
        "用 15 分钟写下推进「\(focused)」的第一步，并写明完成标准"
    }

    private static func normalizeTurn(
        _ payload: TurnPayload,
        priorInsights: ExtractedInsights,
        userTurnCount: Int,
        endpointWish: String
    ) -> InterviewTurn {
        let reply = cleanText(payload.reply ?? "", maxLength: 280)
            .ifEmpty("我在听，你可以再多说一点。")
        let phase = QuickDirectionPhase(rawValue: min(payload.phase ?? 1, 4)) ?? .goalWish
        var insights = priorInsights
        if let extracted = payload.extractedInsights {
            insights = mergeInsights(prior: priorInsights, incoming: extracted)
        }
        let wish = endpointWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if insights.currentState.isEmpty, !wish.isEmpty {
            insights.currentState = wish
        }

        var canGenerate = payload.canGenerateResult == true && insightsAreSufficient(insights)
        if userTurnCount >= maximumQuestionRounds {
            canGenerate = true
        }
        return InterviewTurn(
            reply: reply,
            phase: canGenerate ? .clarify : phase,
            canGenerateResult: canGenerate,
            extractedInsights: insights
        )
    }

    private static func mergeInsights(
        prior: ExtractedInsights,
        incoming: ExtractedInsightsPayload
    ) -> ExtractedInsights {
        var merged = prior
        if let v = clean(incoming.goalWish), !v.isEmpty { merged.goalWish = v }
        if let v = clean(incoming.currentState), !v.isEmpty { merged.currentState = v }
        if let v = clean(incoming.strongestResource), !v.isEmpty { merged.strongestResource = v }
        if let v = clean(incoming.biggestObstacle), !v.isEmpty { merged.biggestObstacle = v }
        return merged
    }

    private static func buildRecord(
        from payload: ResultPayload,
        territoryName: String,
        history: [ExpeditionChatMessage],
        insights: ExtractedInsights,
        endpointWish: String
    ) -> QuickDirectionRecord {
        let wish = endpointWish.trimmingCharacters(in: .whitespacesAndNewlines)
        var focused = clean(payload.focused_goal)
            ?? clean(payload.recommended_direction)
            ?? ""

        if !isAcceptableFocusedGoal(focused, vagueWish: wish.ifEmpty(insights.currentState), goalWish: insights.goalWish) {
            let pair = territoryAwareFocusedGoal(
                territoryName: territoryName,
                vagueWish: wish.ifEmpty(insights.currentState),
                goalWish: insights.goalWish,
                resource: insights.strongestResource
            )
            focused = pair.focused
        }

        let reasons = (payload.why_reasons ?? payload.recommendation_reasons ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let deprioritized = (payload.not_prioritized ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var validation = clean(payload.ninety_day_validation) ?? clean(payload.ninety_day_goal) ?? ""
        var firstFlag = clean(payload.first_flag) ?? ""
        if validation.isEmpty || firstFlag.isEmpty {
            let pair = territoryAwareFocusedGoal(
                territoryName: territoryName,
                vagueWish: wish.ifEmpty(insights.currentState),
                goalWish: insights.goalWish,
                resource: insights.strongestResource,
                preferredFocused: focused
            )
            if validation.isEmpty { validation = pair.validation }
            if firstFlag.isEmpty { firstFlag = pair.firstFlag }
        }

        return QuickDirectionRecord(
            goalWish: insights.goalWish,
            currentState: wish.ifEmpty(insights.currentState),
            strongestResource: insights.strongestResource,
            biggestObstacle: insights.biggestObstacle,
            recommendedDirection: focused,
            recommendedReasons: Array(reasons.prefix(3)),
            deprioritizedGoals: Array(deprioritized.prefix(3)),
            ninetyDayGoal: validation,
            firstFlag: firstFlag,
            chatMessages: history,
            createdAt: Date()
        )
    }

    private static func clean(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func cleanText(_ raw: String, maxLength: Int) -> String {
        var text = raw
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if text.count > maxLength {
            text = String(text.prefix(maxLength)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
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
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }
}
