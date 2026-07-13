//
//  ResearchAIService.swift
//  mylifeos
//
//  调研类 AI：统一走 OpenAI ChatGPT（APIConfig.AIUseCase.research）。
//

import Foundation

@MainActor
enum ResearchAIService {

    private struct ChatMessage: Codable {
        let role: String
        let content: String
    }

    private struct ChatRequest: Encodable {
        let model: String
        let temperature: Double
        let messages: [ChatMessage]
    }

    private struct ChatResponse: Codable {
        struct Choice: Codable {
            struct Message: Codable { let content: String }
            let message: Message
        }
        let choices: [Choice]
    }

    private static let blueprintResearchSystem = """
    你是 RMP Life OS 的「目标调研官」。用户填写了目标与现状，你要输出一份简洁、可执行的调研报告（纯中文，适合移动端阅读）。

    结构（用短标题分段，不要 JSON）：
    1. 目标理解：一句话复述用户想达成什么
    2. 现状判断：从当前进度与障碍看，用户处在什么阶段
    3. 资源评估：根据可投入时间，判断节奏是否现实
    4. 建议起点：第一关应该从什么极小行动开始（5-15 分钟）
    5. 风险提醒：最可能失败的 1-2 个点
    6. 下一步：今天就能做的 1 个动作

    要求：具体、可验证、不鸡汤；总字数 400-700 字。
    """

    /// 蓝图 · AI 调研页：根据四栏表单生成调研报告。
    static func generateBlueprintResearchReport(form: BlueprintGoalResearchFormData) async throws -> String {
        let goal = form.goalText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else {
            throw ResearchAIError.emptyGoal
        }

        let userBlob = """
        你想实现什么目标：\(goal)
        你现在做到哪一步了：\(form.currentStep.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("（未填写）"))
        你最大的障碍是什么：\(form.biggestObstacle.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("（未填写）"))
        你每天能投入多久：\(form.dailyTimeInvestment.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("（未填写）"))
        """

        return try await complete(
            system: blueprintResearchSystem,
            user: userBlob,
            temperature: 0.45
        )
    }

    /// 「我有目标想做」完整表单 → 调研摘要（供生成计划前使用）。
    static func generateGoalSettingResearchSummary(form: GoalSettingFormData) async throws -> String {
        let goal = form.goalText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else {
            throw ResearchAIError.emptyGoal
        }

        let prefs = form.inferredActionPreferenceTypes.joined(separator: "、").ifEmpty("（待推断）")
        let userBlob = """
        目标：\(goal)
        为什么重要：\(form.whyWantToComplete.ifEmpty("（未填写）"))
        当前进度：\(form.currentLevel.ifEmpty("（未填写）"))
        每天投入：\(form.availableTime.ifEmpty("（未填写）"))
        最大障碍：\(form.biggestObstacle.ifEmpty("（未填写）"))
        完成标准：\(form.expectedGoalText.ifEmpty("（未填写）"))
        行动偏好（系统推断）：\(prefs)
        遇到任务卡点：\(form.taskStuckPoint.ifEmpty("（未填写）"))
        最易行动方式：\(form.actionTriggerStyle.ifEmpty("（未填写）"))
        曾成功坚持：\(form.hasPersistenceSuccess.ifEmpty("（未填写）"))
        """

        return try await complete(
            system: blueprintResearchSystem,
            user: userBlob,
            temperature: 0.45
        )
    }

    enum ResearchAIError: LocalizedError {
        case emptyGoal
        case emptyResponse

        var errorDescription: String? {
            switch self {
            case .emptyGoal: return "请先填写目标。"
            case .emptyResponse: return "ChatGPT 未返回有效内容，请稍后重试。"
            }
        }
    }

    // MARK: - HTTP

    private static func complete(system: String, user: String, temperature: Double) async throws -> String {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .research), !apiKey.isEmpty else {
            throw APIConfig.AIHTTPError.missingAPIKey(provider: .openAI)
        }

        let request = ChatRequest(
            model: APIConfig.chatModel(for: .research),
            temperature: temperature,
            messages: [
                ChatMessage(role: "system", content: system),
                ChatMessage(role: "user", content: user),
            ]
        )

        let data = try await postJSON(request: request, apiKey: apiKey, timeoutSeconds: 60)
        guard let chat = try? JSONDecoder().decode(ChatResponse.self, from: data),
              let text = chat.choices.first?.message.content
                  .trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty
        else {
            throw ResearchAIError.emptyResponse
        }
        return text
    }

    private static func postJSON<T: Encodable>(
        request: T,
        apiKey: String,
        timeoutSeconds: TimeInterval
    ) async throws -> Data {
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .research)) else {
            throw URLError(.badURL)
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONEncoder().encode(request)
        req.timeoutInterval = timeoutSeconds

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: req)
        } catch {
            throw APIConfig.AIHTTPError.transport(underlying: error, provider: .openAI)
        }
        guard let http = response as? HTTPURLResponse else {
            throw APIConfig.AIHTTPError.badStatus(code: -1, summary: nil, provider: .openAI)
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            let summary = APIConfig.aiErrorSummary(from: data)
            throw APIConfig.AIHTTPError.badStatus(code: http.statusCode, summary: summary, provider: .openAI)
        }
        return data
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : self
    }
}
