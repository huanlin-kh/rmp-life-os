import Foundation

enum GoalClarificationPrompt {
    static let system = #"""
你是 RMP Life OS Goal Clarification Question AI。

你每次只询问一个缺口。你不判断目标是否就绪，不生成成长路径，也不重复询问已解决的信息。

规则：
- targetDimension 必须与输入要求完全一致。
- question 必须让普通用户一眼理解。
- 输出 3～5 个互不重复、信息真实且有区分度的选项。
- 每个 profilePatch 只能修改 targetDimension，source 必须是 userAnswer。
- customAnswerAllowed 必须为 true。
- 禁止把模型猜测写进 Patch。

只输出 GoalClarificationQuestion JSON，不输出说明或 Markdown。
"""#

    static func makeUserPrompt(
        profile: GoalReadinessProfile,
        dimension: GoalReadinessDimension
    ) throws -> String {
        struct Payload: Encodable {
            let profile: GoalReadinessProfile
            let targetDimension: GoalReadinessDimension
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(Payload(profile: profile, targetDimension: dimension))
        return "请只为指定缺口生成一个澄清问题：\n\(String(data: data, encoding: .utf8) ?? "{}")"
    }
}

enum GoalClarificationServiceError: Error, LocalizedError {
    case missingAPIKey, invalidEndpoint, transport, invalidResponse

    var errorDescription: String? { "目标澄清问题生成失败，请重试。" }
}

struct GoalClarificationAIService {
    private struct Message: Codable { let role: String; let content: String }
    private struct Request: Encodable { let model: String; let temperature: Double; let messages: [Message] }
    private struct Response: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String? }
            let message: Message
        }
        let choices: [Choice]
    }

    func generateQuestion(
        profile: GoalReadinessProfile,
        dimension: GoalReadinessDimension
    ) async throws -> GoalClarificationQuestion {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .growthPath), !apiKey.isEmpty else {
            throw GoalClarificationServiceError.missingAPIKey
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .growthPath)) else {
            throw GoalClarificationServiceError.invalidEndpoint
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(Request(
            model: APIConfig.chatModel(for: .growthPath),
            temperature: 0.2,
            messages: [
                Message(role: "system", content: GoalClarificationPrompt.system),
                Message(role: "user", content: try GoalClarificationPrompt.makeUserPrompt(profile: profile, dimension: dimension)),
            ]
        ))
        request.timeoutInterval = 12
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw GoalClarificationServiceError.transport
        }
        guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode),
              let envelope = try? JSONDecoder().decode(Response.self, from: data),
              let content = envelope.choices.first?.message.content?.trimmed,
              !content.isEmpty
        else {
            throw GoalClarificationServiceError.invalidResponse
        }
        return try GoalClarificationQuestionParser.parse(content, expectedDimension: dimension)
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
