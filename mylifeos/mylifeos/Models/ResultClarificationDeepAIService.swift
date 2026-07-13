//
//  ResultClarificationDeepAIService.swift
//  mylifeos
//
//  Pro · AI 结果澄清官：最多 5 轮追问，澄清可验证的现实成果（非人生终极答案）。
//

import Foundation

enum ResultClarificationDeepAIService {
    struct InterviewTurn: Equatable {
        let reply: String
        let questionRound: Int
        let canGenerateReport: Bool
    }

    enum DeepClarificationAIError: LocalizedError {
        case missingInput
        case missingAPIKey
        case emptyResponse

        var errorDescription: String? {
            switch self {
            case .missingInput: return "先回答这个问题，我们再往下走。"
            case .missingAPIKey: return "未配置南坡万中转站 API Key。"
            case .emptyResponse: return "AI 没有返回可用回复。"
            }
        }
    }

    static let maximumQuestionRounds = 5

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
        let canGenerateReport: Bool?
    }

    private struct ReportPayload: Decodable {
        let surface_goal: String?
        let deep_motivation: String?
        let true_result: String?
        let judgment_basis: [String]?
        let confidence: String?
    }

    private static let rolePrompt = ResultClarificationConstitution.constitutionPrompt + """

    # 深度澄清官（Pro 模式补充 · Outcome-first）

    你的首要任务不是陪聊，而是主动诊断用户最想实现的现实成果。
    最多 5 轮。每轮只问 1 个问题。禁止连续提多个问题。禁止长篇分析。

    每轮回复必须包含：
    - 你目前判断用户最想要的结果是什么
    - 依据是什么
    - 当前唯一最关键的信息缺口是什么

    # 优先探索（按顺序补缺）
    1. 表层表达背后的现实对象是什么？
    2. 用户想让这个对象发生什么现实变化？
    3. 什么状态出现，用户能判断“这件事成了”？
    4. 哪些含义应该排除，不是用户当前最想要的？
    5. 如果信息已经够，给出候选结果并请求确认。

    # 访谈输出
    只返回 JSON：{"reply":"...","canGenerateReport":false}
    canGenerateReport：仅当已能判断 Goal Outcome 时为 true；答满 5 轮后必须 true。
    """

    private static let reportRulesPrompt = """
    根据完整访谈生成深度结果澄清报告。

    # 输出格式
    surface_goal：【表层目标】用户最开始表达的目标。
    deep_motivation：【背景动机】用户提到的理由或感受（若有）；禁止把纯心理动机当作 true_result。
    true_result：【目标结果 Goal Outcome】用户真正想获得的现实终点。必须具体到现实成果：对象 + 变化 + 可观察终点。禁止：愿景、手段、过程、验证目标、心理动机、核心诉求占位句。
    judgment_basis：【判断依据】3 条，必须引用用户对话内容，禁止编造。
    confidence：【置信度】高 / 中 / 低。

    true_result 禁止输出：成功、变优秀、财富自由、改变人生、逆袭、安全感、被爱、核心诉求、真正实现X背后的核心诉求、90天获得10位用户。
    允许输出：获得广东省考录取资格、通过自媒体获得稳定副业收入、减到60kg、获得100个付费用户。

    只返回 JSON：
    {"surface_goal":"...","deep_motivation":"...","true_result":"...","judgment_basis":["...","...","..."],"confidence":"高"}
    """

    // MARK: - Opening

    static func openingMessage(initialWish: String = "") -> String {
        let wish = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if !wish.isEmpty {
            return """
            我是你的 AI 结果澄清官。我不帮你做计划，只帮你看清真正想获得的现实成果。

            你先说「\(wish)」——这往往只是表层表达。我们从这里澄清：
            如果这件事解决了，你最希望获得什么可验证的现实成果？
            """
        }
        return """
        我是你的 AI 结果澄清官。我不帮你做计划，只帮你看清真正想获得的现实成果。

        先说说：如果最近最困扰你的事解决了，你最希望获得什么可验证的现实成果？
        """
    }

    // MARK: - Interview

    static func interviewTurn(
        territoryName: String,
        initialWish: String,
        history: [ExpeditionChatMessage],
        userMessage: String
    ) async throws -> InterviewTurn {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { throw DeepClarificationAIError.missingInput }

        let userTurnCount = history.filter { $0.role == "user" }.count + 1
        if userTurnCount > maximumQuestionRounds {
            return InterviewTurn(
                reply: "信息够了，可以生成深度澄清报告。",
                questionRound: userTurnCount,
                canGenerateReport: true
            )
        }

        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            return localInterviewTurn(
                userMessage: message,
                history: history,
                initialWish: initialWish
            )
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            throw URLError(.badURL)
        }

        let transcript = history
            .map { "\($0.role == "user" ? "用户" : "澄清官")：\($0.content)" }
            .joined(separator: "\n")
        let wish = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                .init(role: "system", content: rolePrompt),
                .init(
                    role: "user",
                    content: """
                    领地：\(territoryName.isEmpty ? "未命名领地" : territoryName)
                    用户已表达的表层愿望：\(wish.isEmpty ? "（尚无）" : wish)
                    用户已回答 \(userTurnCount) 轮（上限 \(maximumQuestionRounds) 轮）

                    已有对话：
                    \(transcript.isEmpty ? "（尚无）" : transcript)

                    用户最新一句：
                    \(message)
                    """
                ),
            ],
            response_format: ["type": "json_object"],
            max_tokens: 420
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 18

        do {
            let (data, response) = try await APIConfig.aiURLSession.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200 ..< 300).contains(http.statusCode),
                  let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
                  let jsonData = normalizedJSONText(content).data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(TurnPayload.self, from: jsonData)
            else {
                return localInterviewTurn(userMessage: message, history: history, initialWish: initialWish)
            }

            let reply = cleanText(decoded.reply ?? "", maxLength: 320)
                .ifEmpty("我在听，你可以再多说一点。")
            var canGenerate = decoded.canGenerateReport == true
            if userTurnCount >= maximumQuestionRounds {
                canGenerate = true
            }
            return InterviewTurn(reply: reply, questionRound: userTurnCount, canGenerateReport: canGenerate)
        } catch {
            return localInterviewTurn(userMessage: message, history: history, initialWish: initialWish)
        }
    }

    // MARK: - Report

    static func generateReport(
        territoryName: String,
        initialWish: String,
        history: [ExpeditionChatMessage]
    ) async throws -> ResultClarificationDeepRecord {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            return localFallbackReport(territoryName: territoryName, initialWish: initialWish, history: history)
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            throw URLError(.badURL)
        }

        let transcript = history
            .map { "\($0.role == "user" ? "用户" : "澄清官")：\($0.content)" }
            .joined(separator: "\n")
        let wish = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.25,
            messages: [
                .init(role: "system", content: "\(rolePrompt)\n\n\(reportRulesPrompt)"),
                .init(
                    role: "user",
                    content: """
                    领地：\(territoryName.isEmpty ? "未命名领地" : territoryName)
                    表层愿望：\(wish.isEmpty ? "（从对话推断）" : wish)

                    完整对话：
                    \(transcript.isEmpty ? "（尚无）" : transcript)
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
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 22

        do {
            let (data, response) = try await APIConfig.aiURLSession.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200 ..< 300).contains(http.statusCode),
                  let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
                  let jsonData = normalizedJSONText(content).data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(ReportPayload.self, from: jsonData)
            else {
                return localFallbackReport(territoryName: territoryName, initialWish: initialWish, history: history)
            }
            return buildRecord(from: decoded, history: history, initialWish: wish)
        } catch {
            return localFallbackReport(territoryName: territoryName, initialWish: initialWish, history: history)
        }
    }

    // MARK: - Local

    private static let localQuestions = [
        "如果这个问题解决了，你最希望获得什么？",
        "为什么这个结果对你重要？",
        "如果未来 3 年只能实现一件事，你最想实现什么？",
        "如果实现不了它，你最遗憾的是什么？",
    ]

    static func localInterviewTurn(
        userMessage: String,
        history: [ExpeditionChatMessage],
        initialWish: String
    ) -> InterviewTurn {
        let userTurnCount = history.filter { $0.role == "user" }.count + 1
        if userTurnCount >= maximumQuestionRounds {
            return InterviewTurn(
                reply: "信息够了，可以生成深度澄清报告。",
                questionRound: userTurnCount,
                canGenerateReport: true
            )
        }
        let index = min(userTurnCount - 1, localQuestions.count - 1)
        return InterviewTurn(
            reply: localQuestions[max(0, index)],
            questionRound: userTurnCount,
            canGenerateReport: userTurnCount >= 4
        )
    }

    static func localFallbackReport(
        territoryName: String,
        initialWish: String,
        history: [ExpeditionChatMessage]
    ) -> ResultClarificationDeepRecord {
        let surface = initialWish.ifEmpty(
            history.first(where: { $0.role == "user" })?.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        )
        let userLines = history
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let directProfile = ResultClarificationOutcomeProfiler.profile(
            surfaceExpression: surface,
            history: userLines
        )
        let profile = directProfile.canRecommend
            ? directProfile
            : ResultClarificationOutcomeProfiler.reportFallback(
                territoryName: territoryName,
                initialWish: surface,
                history: userLines
            )
        let review = ResultClarificationOutcomeGate.review(profile.outcomeSentence)
        let trueResult = review.passed
            ? profile.outcomeSentence
            : "获得一个可观察的现实成果"
        let motivation = profile.inferredDesire.isEmpty
            ? "你想把模糊愿望收成可感受、可验证的真实变化。"
            : profile.inferredDesire

        return ResultClarificationDeepRecord(
            surfaceGoal: surface.ifEmpty("尚未明确表层目标"),
            deepMotivation: motivation,
            trueResult: trueResult,
            judgmentBasis: Array((profile.evidence + [
                review.passed ? "结果已通过现实成果门禁" : "当前信息仍不足，结果需继续澄清：\(review.failures.joined(separator: "；"))",
            ]).prefix(3)),
            confidence: review.passed && userLines.count >= 2 ? "中" : "低",
            chatMessages: history,
            createdAt: Date()
        )
    }

    private static func buildRecord(
        from payload: ReportPayload,
        history: [ExpeditionChatMessage],
        initialWish: String
    ) -> ResultClarificationDeepRecord {
        var trueResult = clean(payload.true_result) ?? ""
        let review = ResultClarificationOutcomeGate.review(trueResult)
        if isAbstractResult(trueResult) || !review.passed {
            let fallback = localFallbackReport(
                territoryName: "",
                initialWish: initialWish,
                history: history
            )
            trueResult = fallback.trueResult
        }

        let basis = (payload.judgment_basis ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return ResultClarificationDeepRecord(
            surfaceGoal: clean(payload.surface_goal) ?? initialWish,
            deepMotivation: clean(payload.deep_motivation) ?? "",
            trueResult: trueResult,
            judgmentBasis: Array(basis.prefix(3)),
            confidence: ResultClarificationOutcomeGate.review(trueResult).passed
                ? (clean(payload.confidence) ?? "中")
                : "低",
            chatMessages: history,
            createdAt: Date()
        )
    }

    private static func isAbstractResult(_ text: String) -> Bool {
        let abstract = ["成功", "变优秀", "财富自由", "改变人生", "逆袭", "幸福", "变得更好"]
        return abstract.contains { text.localizedCaseInsensitiveContains($0) }
    }

    private static func clean(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func cleanText(_ raw: String, maxLength: Int) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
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
