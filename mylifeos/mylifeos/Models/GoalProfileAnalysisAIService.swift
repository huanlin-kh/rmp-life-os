import Foundation

enum GoalProfileAnalysisPrompt {
    static let system = #"""
你是 RMP Life OS Goal Profile Fact Extractor。

你只提取用户明确表达的目标事实，不做推荐、不做常识补全、不猜测用户意图。
你不得生成成长路径、阶段、任务或建议。

字段规则：
- normalizedGoal：只有用户已说清具体终点时填写，否则为空。
- goalDomain：只填写明显可判断的领域，否则为空。
- intendedOutcome：只有明确能力或成果时填写；“学会、变好、成功”这类抽象词不能单独构成结果。
- applicationContext：只有用户明确说明用途、对象或现实场景时填写。
- successEvidence：只有用户明确给出可观察验收事实时填写。
- source 必须是 explicitGoal。

缺少的信息保持空值，禁止为了让档案完整而编造。
只输出 JSON：
{
  "normalizedGoal": null,
  "goalDomain": null,
  "intendedOutcome": null,
  "applicationContext": null,
  "successEvidence": [],
  "source": "explicitGoal"
}
"""#

    static func makeUserPrompt(goal: String, deadline: String) -> String {
        let payload = ["goal": goal.trimmed, "deadline": deadline.trimmed]
        let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
        let json = data.flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return "请忠实提取下列目标中已经明确的事实：\n\(json)"
    }
}

enum GoalProfileAnalysisError: Error, LocalizedError {
    case missingAPIKey, invalidEndpoint, transport, invalidResponse, invalidPatch

    var errorDescription: String? { "目标事实分析失败，请重试。" }
}

enum GoalProfileAnalysisParser {
    static func parse(_ raw: String) throws -> GoalProfilePatch {
        for candidate in jsonCandidates(in: raw) {
            guard let data = candidate.data(using: .utf8),
                  let patch = try? JSONDecoder().decode(GoalProfilePatch.self, from: data),
                  patch.source == .explicitGoal
            else { continue }
            return patch
        }
        throw GoalProfileAnalysisError.invalidPatch
    }

    private static func jsonCandidates(in raw: String) -> [String] {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var candidates = [text]
        guard let closingBrace = text.lastIndex(of: "}") else { return candidates }
        var cursor = text.startIndex
        while cursor < closingBrace,
              let openingBrace = text[cursor...].firstIndex(of: "{") {
            candidates.append(String(text[openingBrace ... closingBrace]))
            cursor = text.index(after: openingBrace)
        }
        return Array(candidates.reversed())
    }
}

struct GoalProfileAnalysisAIService {
    private struct Message: Codable { let role: String; let content: String }
    private struct Request: Encodable { let model: String; let temperature: Double; let messages: [Message] }
    private struct Response: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String? }
            let message: Message
        }
        let choices: [Choice]
    }

    func analyze(goal: String, deadline: String) async throws -> GoalProfilePatch {
        let raw = try await request(goal: goal, deadline: deadline)
        return try GoalProfileAnalysisParser.parse(raw)
    }

    private func request(goal: String, deadline: String) async throws -> String {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .growthPath), !apiKey.isEmpty else {
            throw GoalProfileAnalysisError.missingAPIKey
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .growthPath)) else {
            throw GoalProfileAnalysisError.invalidEndpoint
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(Request(
            model: APIConfig.chatModel(for: .growthPath),
            temperature: 0,
            messages: [
                Message(role: "system", content: GoalProfileAnalysisPrompt.system),
                Message(role: "user", content: GoalProfileAnalysisPrompt.makeUserPrompt(goal: goal, deadline: deadline)),
            ]
        ))
        request.timeoutInterval = 12
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw GoalProfileAnalysisError.transport
        }
        guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode),
              let envelope = try? JSONDecoder().decode(Response.self, from: data),
              let content = envelope.choices.first?.message.content?.trimmed,
              !content.isEmpty
        else {
            throw GoalProfileAnalysisError.invalidResponse
        }
        return content
    }

}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
