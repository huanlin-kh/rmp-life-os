//
//  DeepDiagnosisAIService.swift
//  mylifeos
//
//  Pro · AI 深度定向分析：聊天式访谈 + 结构化方向报告。
//

import Foundation

enum DeepDiagnosisAIService {
    struct InterviewTurn: Equatable {
        let reply: String
        let phase: DeepDiagnosisPhase
        let canGenerateReport: Bool
        let extractedInsights: ExtractedInsights
    }

    struct ExtractedInsights: Equatable, Codable {
        var coreDesire: String = ""
        var currentSituation: String = ""
        var resources: [String] = []
        var skills: [String] = []
        var advantages: [String] = []
        var riskProfile: String = ""
        var candidateDirections: String = ""
    }

    enum DiagnosisAIError: LocalizedError {
        case missingInput
        case missingAPIKey
        case emptyResponse

        var errorDescription: String? {
            switch self {
            case .missingInput:
                return "先说说你的困惑，我们再一起聊。"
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
        let canGenerateReport: Bool?
        let extractedInsights: ExtractedInsightsPayload?
    }

    private struct ExtractedInsightsPayload: Decodable {
        let coreDesire: String?
        let currentSituation: String?
        let resources: [String]?
        let skills: [String]?
        let advantages: [String]?
        let riskProfile: String?
        let candidateDirections: String?
    }

    private struct ReportPayload: Decodable {
        let core_desire: String?
        let current_situation: String?
        let advantages: [String]?
        let risk_points: [String]?
        let recommended_direction: String?
        let recommendation_reasons: [String]?
        let not_recommended_directions: String?
        let ninety_day_goal: String?
        let first_flag: String?
    }

    // MARK: - System prompts

    private static let analystRolePrompt = """
    你是 RMP Life OS 的首席方向分析师。
    你的任务不是陪聊，不是安慰用户，不是给泛泛建议。
    你的任务是通过持续追问和分析，帮助用户找到当前最值得投入的方向。

    核心原则：
    - 不要急着给答案，不要急着推荐方向，不要根据一句话直接判断。
    - 先收集足够信息；信息不足时继续追问；宁可多问，不要乱猜。
    - 像人生战略顾问、创业导师、方向分析师——不要像心理咨询师或鸡汤博主。
    - 不要长篇说教，以分析和判断为主。
    - 一次只问 1 个问题；禁止 ABCD 选项、禁止「请从以下选项中选择」。
    - 禁止在访谈阶段输出结论或推荐方向。
    """

    private static let interviewPhasePrompt = """
    访谈严格按顺序推进 6 个收集阶段（phase 1-6），每阶段信息充分后再进入下一阶段：

    阶段 1 · 核心渴望
    用户说「财富自由」「变优秀」等模糊目标时，不要直接讨论赚钱或给建议。
    先分析背后真正想要什么：安全感、自由感、掌控感、证明自己、家庭责任、退休保障、影响力等。
    继续追问直到核心渴望清晰。

    阶段 2 · 现实画像
    收集：年龄、职业、收入来源、工作状态、家庭情况、时间情况、负债情况、创业经历、副业经历。

    阶段 3 · 资源分析
    收集：技能、经验、作品、产品、人脉、粉丝、存款、资产、行业资源。

    阶段 4 · 能力分析
    收集：最擅长什么、做什么容易进入心流、别人经常找你帮什么、过去最成功的事情。

    阶段 5 · 风险偏好
    判断保守型 / 平衡型 / 激进型，继续追问直到清晰。

    阶段 6 · 方向探索
    询问用户考虑过的方向：App、自媒体、电商、副业、投资、创业、考证、跳槽等。

    当 1-6 阶段信息均已充分收集，设 canGenerateReport=true、phase=7，
    reply 简短告知：「信息已足够，可以生成方向分析报告了。」
    在此之前 canGenerateReport 必须为 false。
    """

    private static let reportRulesPrompt = """
    根据完整访谈生成方向诊断报告。输出 8 项：

    1. 核心渴望（core_desire）
    2. 现实画像（current_situation）
    3. 优势资源（advantages：整合技能、经验、作品、人脉等优势，3-5 条）
    4. 风险点（risk_points：2-4 条，用户容易踩的坑）
    5. 推荐方向（recommended_direction：未来 90 天可验证的具体方向）
    6. 为什么推荐（recommendation_reasons：3-5 条，每条 12-32 字）
    7. 不建议优先投入的方向（not_recommended_directions）
    8. 90 天试验目标（ninety_day_goal：可量化或可验收）
    9. 今日第一旗（first_flag：15 分钟以内可完成、可执行、可验证、完成标准明确）

    特殊规则：
    - 禁止推荐空泛目标：财富自由、变优秀、努力、坚持、成长等抽象词。
    - 必须推荐未来 90 天可验证的具体方向。
    - first_flag 必须是今天 15 分钟内能做完的一件小事，且有明确完成标准。
    """

    // MARK: - Opening

    static func openingMessage(vagueWish: String) -> String {
        let wish = vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if wish.isEmpty {
            return """
            我是你的方向分析师。先不做判断，我需要先了解你的情况。

            你现在最困惑的是什么？比如职业方向、副业选择、要不要创业……直接说。
            """
        }
        if wish.contains("财富") || wish.contains("自由") || wish.contains("赚钱") {
            return """
            你说「\(wish)」——我不会直接讨论怎么赚钱。

            先帮我搞清楚一件事：如果这个目标实现了，你最想获得的是什么？安全感、自由感、掌控感，还是别的？
            """
        }
        return """
        你说「\(wish)」——在给出任何方向判断之前，我需要先了解背后的真实动机。

        这个目标如果实现了，你最希望它给你带来什么？
        """
    }

    // MARK: - Interview turn

    static func interviewTurn(
        territoryName: String,
        vagueWish: String,
        history: [ExpeditionChatMessage],
        userMessage: String,
        priorInsights: ExtractedInsights
    ) async throws -> InterviewTurn {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { throw DiagnosisAIError.missingInput }

        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            return localInterviewTurn(
                userMessage: message,
                history: history,
                vagueWish: vagueWish,
                priorInsights: priorInsights
            )
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            return localInterviewTurn(
                userMessage: message,
                history: history,
                vagueWish: vagueWish,
                priorInsights: priorInsights
            )
        }

        let transcript = history
            .map { "\($0.role == "user" ? "用户" : "顾问")：\($0.content)" }
            .joined(separator: "\n")

        let priorJSON = (try? JSONEncoder().encode(priorInsights))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                .init(
                    role: "system",
                    content: """
                    \(analystRolePrompt)

                    \(interviewPhasePrompt)

                    返回规则：
                    - reply：短句，一次只问 1 个问题；可自然举例帮助思考，但不变成选择题。
                    - phase：当前所处阶段（1-7）。
                    - canGenerateReport：仅当 6 个收集阶段信息均充分时为 true。
                    - extractedInsights：从对话中持续提炼结构化信息。
                    - 只返回 JSON，不要 markdown。

                    返回格式：
                    {"reply":"...","phase":2,"canGenerateReport":false,"extractedInsights":{"coreDesire":"...","currentSituation":"...","resources":[],"skills":[],"advantages":[],"riskProfile":"","candidateDirections":""}}
                    """
                ),
                .init(
                    role: "user",
                    content: """
                    领地：\(territoryName.isEmpty ? "未命名领地" : territoryName)
                    用户最初愿望：\(vagueWish.isEmpty ? "未说明" : vagueWish)
                    已提炼信息：\(priorJSON)

                    已有对话：
                    \(transcript.isEmpty ? "（尚无）" : transcript)

                    用户最新一句：
                    \(message)
                    """
                )
            ],
            response_format: ["type": "json_object"],
            max_tokens: 520
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 20

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch {
            return localInterviewTurn(
                userMessage: message,
                history: history,
                vagueWish: vagueWish,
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
                history: history,
                vagueWish: vagueWish,
                priorInsights: priorInsights
            )
        }

        return normalizeTurn(decoded, priorInsights: priorInsights)
    }

    // MARK: - Report generation

    static func generateReport(
        territoryName: String,
        vagueWish: String,
        history: [ExpeditionChatMessage],
        insights: ExtractedInsights
    ) async throws -> DeepDiagnosisRecord {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            return localFallbackReport(
                territoryName: territoryName,
                vagueWish: vagueWish,
                history: history,
                insights: insights
            )
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            throw URLError(.badURL)
        }

        let transcript = history
            .map { "\($0.role == "user" ? "用户" : "顾问")：\($0.content)" }
            .joined(separator: "\n")

        let insightsJSON = (try? JSONEncoder().encode(insights))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                .init(
                    role: "system",
                    content: """
                    \(analystRolePrompt)

                    \(reportRulesPrompt)

                    只返回 JSON，不要 markdown。

                    返回格式：
                    {"core_desire":"...","current_situation":"...","advantages":["..."],"risk_points":["..."],"recommended_direction":"...","recommendation_reasons":["..."],"not_recommended_directions":"...","ninety_day_goal":"...","first_flag":"..."}
                    """
                ),
                .init(
                    role: "user",
                    content: """
                    领地：\(territoryName.isEmpty ? "未命名领地" : territoryName)
                    模糊愿望：\(vagueWish.isEmpty ? "未说明" : vagueWish)

                    结构化提炼：
                    \(insightsJSON)

                    完整对话：
                    \(transcript)
                    """
                )
            ],
            response_format: ["type": "json_object"],
            max_tokens: 1100
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 25

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch {
            throw APIConfig.AIHTTPError.transport(underlying: error, provider: .openAI)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIConfig.AIHTTPError.badStatus(code: -1, summary: nil, provider: .openAI)
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw APIConfig.AIHTTPError.badStatus(
                code: http.statusCode,
                summary: APIConfig.aiErrorSummary(from: data),
                provider: .openAI
            )
        }

        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = chat.choices.first?.message.content,
              let jsonData = normalizedJSONText(content).data(using: .utf8),
              let decoded = try? JSONDecoder().decode(ReportPayload.self, from: jsonData)
        else {
            return localFallbackReport(
                territoryName: territoryName,
                vagueWish: vagueWish,
                history: history,
                insights: insights
            )
        }

        return buildRecord(from: decoded, history: history, insights: insights)
    }

    // MARK: - Local fallback

    static func localFallbackReport(
        territoryName: String,
        vagueWish: String,
        history: [ExpeditionChatMessage],
        insights: ExtractedInsights
    ) -> DeepDiagnosisRecord {
        let desire = insights.coreDesire.ifEmpty("更清晰的方向感")
        let situation = insights.currentSituation.ifEmpty("正在探索适合自己的路径")
        let resources = insights.resources
        let skills = insights.skills
        let advantages = insights.advantages.ifEmpty(["持续探索的意愿", "愿意深度思考"])
        let risk = insights.riskProfile.ifEmpty("中等")

        let candidates = insights.candidateDirections.trimmingCharacters(in: .whitespacesAndNewlines)
        let direction: String
        if !candidates.isEmpty {
            let first = candidates.components(separatedBy: CharacterSet(charactersIn: "、，,；;"))
                .first?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? candidates
            direction = "优先验证「\(first)」的 30 天最小闭环"
        } else if skills.contains(where: { $0.contains("编程") || $0.contains("产品") }) {
            direction = "做出一款可内测的最小产品版本"
        } else if skills.contains(where: { $0.contains("内容") || $0.contains("写作") }) {
            direction = "用 10 篇内容验证一个细分方向的真实反馈"
        } else {
            direction = "在 90 天内完成一个可验收的小成果"
        }

        return DeepDiagnosisRecord(
            deepDiagnosisEnabled: true,
            coreDesire: desire,
            currentSituation: situation + "；风险承受：\(risk)",
            resources: resources,
            skills: skills,
            advantages: advantages,
            riskProfile: risk,
            candidateDirections: candidates,
            recommendedDirection: direction,
            recommendedReasons: [
                "与你的核心渴望和资源禀赋更匹配",
                "可在 90 天内做出可验证成果",
                "风险水平与当前承受力相符",
                "比同时铺开多条路线更容易看到进展"
            ],
            notRecommendedDirections: "不建议同时铺开多条路线；先聚焦一条最小验证路径。",
            riskPoints: ["容易方案怀疑", "过度追求完美", "迟迟不启动验证"],
            ninetyDayGoal: "90 天内完成「\(direction)」并获得至少 5 条真实反馈",
            firstFlag: "用 15 分钟写下本周要验证的 1 个假设，并定好完成标准",
            chatMessages: history,
            createdAt: Date()
        )
    }

    private static func localInterviewTurn(
        userMessage: String,
        history: [ExpeditionChatMessage],
        vagueWish: String,
        priorInsights: ExtractedInsights
    ) -> InterviewTurn {
        let userTurns = history.filter { $0.role == "user" }.count + 1
        var insights = priorInsights

        switch userTurns {
        case 1:
            insights.coreDesire = userMessage
            return InterviewTurn(
                reply: "明白了。接下来我需要了解你的现实情况——你现在的年龄、职业和工作状态是怎样的？",
                phase: .currentSituation,
                canGenerateReport: false,
                extractedInsights: insights
            )
        case 2:
            insights.currentSituation = userMessage
            return InterviewTurn(
                reply: "好的。你目前手上有哪些资源？比如技能、作品、产品、人脉、粉丝、存款或行业资源。",
                phase: .resources,
                canGenerateReport: false,
                extractedInsights: insights
            )
        case 3:
            if insights.resources.isEmpty {
                insights.resources = [userMessage]
            }
            return InterviewTurn(
                reply: "那你觉得自己最擅长什么？做什么容易进入心流，或者别人经常找你帮什么忙？",
                phase: .capabilities,
                canGenerateReport: false,
                extractedInsights: insights
            )
        case 4:
            if insights.skills.isEmpty {
                insights.skills = [userMessage]
            }
            if insights.advantages.isEmpty {
                insights.advantages = [userMessage]
            }
            return InterviewTurn(
                reply: "在投入新方向时，你更偏向保守、平衡还是激进？能具体说说你的风险承受力吗？",
                phase: .riskProfile,
                canGenerateReport: false,
                extractedInsights: insights
            )
        case 5:
            insights.riskProfile = userMessage
            return InterviewTurn(
                reply: "你有没有考虑过一些具体方向？比如 App、自媒体、电商、副业、投资、创业、考证或跳槽。",
                phase: .candidateDirections,
                canGenerateReport: false,
                extractedInsights: insights
            )
        case 6:
            insights.candidateDirections = userMessage
            return InterviewTurn(
                reply: "信息已足够。你可以生成方向分析报告了，我会给出具体推荐和不建议的方向。",
                phase: .directionJudgment,
                canGenerateReport: true,
                extractedInsights: insights
            )
        default:
            return InterviewTurn(
                reply: "信息已足够。你可以生成方向分析报告了。",
                phase: .directionJudgment,
                canGenerateReport: true,
                extractedInsights: insights
            )
        }
    }

    // MARK: - Helpers

    private static func normalizeTurn(
        _ payload: TurnPayload,
        priorInsights: ExtractedInsights
    ) -> InterviewTurn {
        let reply = cleanText(payload.reply ?? "", maxLength: 360)
            .ifEmpty("我在听，你可以再多说一点。")
        let phase = DeepDiagnosisPhase(rawValue: payload.phase ?? 1) ?? .coreDesire
        let canGenerate = payload.canGenerateReport == true
        var insights = priorInsights
        if let extracted = payload.extractedInsights {
            insights = mergeInsights(prior: priorInsights, incoming: extracted)
        }
        return InterviewTurn(
            reply: reply,
            phase: canGenerate ? .directionJudgment : phase,
            canGenerateReport: canGenerate,
            extractedInsights: insights
        )
    }

    private static func mergeInsights(
        prior: ExtractedInsights,
        incoming: ExtractedInsightsPayload
    ) -> ExtractedInsights {
        var merged = prior
        if let v = clean(incoming.coreDesire), !v.isEmpty { merged.coreDesire = v }
        if let v = clean(incoming.currentSituation), !v.isEmpty { merged.currentSituation = v }
        if let v = incoming.resources?.filter({ !$0.isEmpty }), !v.isEmpty { merged.resources = v }
        if let v = incoming.skills?.filter({ !$0.isEmpty }), !v.isEmpty { merged.skills = v }
        if let v = incoming.advantages?.filter({ !$0.isEmpty }), !v.isEmpty { merged.advantages = v }
        if let v = clean(incoming.riskProfile), !v.isEmpty { merged.riskProfile = v }
        if let v = clean(incoming.candidateDirections), !v.isEmpty { merged.candidateDirections = v }
        return merged
    }

    private static func buildRecord(
        from payload: ReportPayload,
        history: [ExpeditionChatMessage],
        insights: ExtractedInsights
    ) -> DeepDiagnosisRecord {
        let reasons = (payload.recommendation_reasons ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return DeepDiagnosisRecord(
            deepDiagnosisEnabled: true,
            coreDesire: clean(payload.core_desire) ?? insights.coreDesire,
            currentSituation: clean(payload.current_situation) ?? insights.currentSituation,
            resources: insights.resources,
            skills: insights.skills,
            advantages: (payload.advantages ?? insights.advantages).filter { !$0.isEmpty },
            riskProfile: insights.riskProfile,
            candidateDirections: insights.candidateDirections,
            recommendedDirection: clean(payload.recommended_direction) ?? "",
            recommendedReasons: Array(reasons.prefix(5)),
            notRecommendedDirections: clean(payload.not_recommended_directions) ?? "",
            riskPoints: (payload.risk_points ?? []).filter { !$0.isEmpty },
            ninetyDayGoal: clean(payload.ninety_day_goal) ?? "",
            firstFlag: clean(payload.first_flag) ?? "",
            chatMessages: history,
            createdAt: Date()
        )
    }

    private static func clean(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    private static func cleanText(_ raw: String, maxLength: Int) -> String {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count > maxLength else { return text }
        return String(text.prefix(maxLength)) + "…"
    }

    private static func normalizedJSONText(_ raw: String) -> String {
        var text = raw
            .replacingOccurrences(of: "```json", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start <= end {
            text = String(text[start ... end])
        }
        return text
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : self
    }
}

private extension Array {
    func ifEmpty(_ fallback: [Element]) -> [Element] {
        isEmpty ? fallback : self
    }
}
