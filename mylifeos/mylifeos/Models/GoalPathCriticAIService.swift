import Foundation

enum GoalPathCriticDecision: String, Codable, Equatable, Sendable {
    case accept
    case repair
    case clarify
}

enum GoalPathCriticIssueType: String, Codable, Equatable, Sendable {
    case genericStage
    case unverifiable
    case causalGap
    case goalClosure
    case inventedFact
    case evidenceGap
}

struct GoalPathCriticIssue: Codable, Equatable, Sendable {
    let stageId: String?
    let type: GoalPathCriticIssueType
    let reason: String
}

struct GoalPathCriticReview: Codable, Equatable, Sendable {
    let decision: GoalPathCriticDecision
    let issues: [GoalPathCriticIssue]
    let missingSuccessEvidence: [String]
    let repairInstructions: [String]
}

enum GoalPathCriticValidationError: Error, Equatable, LocalizedError {
    case invalidJSON
    case invalidIssue
    case inconsistentDecision

    var errorDescription: String? { "AI 路径审查结果无效，请重试。" }
}

enum GoalPathCriticParser {
    static func parse(_ raw: String) throws -> GoalPathCriticReview {
        for candidate in jsonCandidates(in: raw) {
            guard let data = candidate.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(GoalPathCriticReview.self, from: data)
            else { continue }
            let value = GoalPathCriticReview(
                decision: decoded.decision,
                issues: decoded.issues.map {
                    GoalPathCriticIssue(
                        stageId: $0.stageId?.trimmed.nilIfEmpty,
                        type: $0.type,
                        reason: $0.reason.trimmed
                    )
                },
                missingSuccessEvidence: decoded.missingSuccessEvidence.map(\.trimmed).filter { !$0.isEmpty },
                repairInstructions: decoded.repairInstructions.map(\.trimmed).filter { !$0.isEmpty }
            )
            try validate(value)
            return value
        }
        throw GoalPathCriticValidationError.invalidJSON
    }

    static func validate(_ value: GoalPathCriticReview) throws {
        guard value.issues.allSatisfy({ !$0.reason.isEmpty }) else {
            throw GoalPathCriticValidationError.invalidIssue
        }
        switch value.decision {
        case .accept:
            guard value.issues.isEmpty,
                  value.missingSuccessEvidence.isEmpty,
                  value.repairInstructions.isEmpty
            else { throw GoalPathCriticValidationError.inconsistentDecision }
        case .repair:
            guard !value.issues.isEmpty, !value.repairInstructions.isEmpty else {
                throw GoalPathCriticValidationError.inconsistentDecision
            }
        case .clarify:
            guard !value.issues.isEmpty || !value.missingSuccessEvidence.isEmpty else {
                throw GoalPathCriticValidationError.inconsistentDecision
            }
        }
    }

    private static func stripMarkdownFence(_ raw: String) -> String {
        var text = raw.trimmed
        guard text.hasPrefix("```") else { return text }
        if let lineBreak = text.firstIndex(of: "\n") {
            text = String(text[text.index(after: lineBreak)...])
        }
        if text.hasSuffix("```") { text.removeLast(3) }
        return text.trimmed
    }

    private static func jsonCandidates(in raw: String) -> [String] {
        let text = stripMarkdownFence(raw)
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

enum GoalPathCriticPrompt {
    static let system = #"""
你是 RMP Life OS Goal Path Critic，是独立于路径生成器的质量审查者。

你不能生成替代路径，只能输出 accept、repair 或 clarify 以及具体问题。

逐项审查：
1. 目标专属性：阶段能否原样替换到完全不同的目标；能替换就是 genericStage。
2. 状态变化：stateBefore 与 stateAfter 是否代表真实成长或成果变化。
3. 可验证性：完成证据是否能在现实中观察，禁止“掌握、了解、基本完成”等自我评价。
4. 因果完整性：阶段依赖是否为终点提供必要条件。
5. 终点闭环：最终阶段是否直接满足目标档案中的成功证据。
6. 事实真实性：是否补造用户没有确认的用途、资源、对象或成功标准。

decision 规则：
- accept：没有阻塞问题。
- repair：信息足够，但路径必须按 repairInstructions 修复。
- clarify：缺少用户事实，不能通过改写路径解决。

只输出 JSON：
{
  "decision": "accept | repair | clarify",
  "issues": [{ "stageId": null, "type": "genericStage | unverifiable | causalGap | goalClosure | inventedFact | evidenceGap", "reason": "" }],
  "missingSuccessEvidence": [],
  "repairInstructions": []
}
"""#

    static func makeUserPrompt(
        profile: GoalReadinessProfile,
        architecture: GoalPathArchitecture
    ) throws -> String {
        struct Payload: Encodable {
            let profile: GoalReadinessProfile
            let architecture: GoalPathArchitecture
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(Payload(profile: profile, architecture: architecture))
        return "请独立审查以下目标路径，不要生成替代路径：\n\(String(data: data, encoding: .utf8) ?? "{}")"
    }
}

enum GoalPathCriticServiceError: Error, LocalizedError {
    case missingAPIKey, invalidEndpoint, transport, invalidResponse

    var errorDescription: String? { "成长路径质量审查失败，请重试。" }
}

struct GoalPathCriticAIService {
    private struct Message: Codable { let role: String; let content: String }
    private struct Request: Encodable { let model: String; let temperature: Double; let messages: [Message] }
    private struct Response: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String? }
            let message: Message
        }
        let choices: [Choice]
    }

    func review(
        profile: GoalReadinessProfile,
        architecture: GoalPathArchitecture
    ) async throws -> GoalPathCriticReview {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .growthPath), !apiKey.isEmpty else {
            throw GoalPathCriticServiceError.missingAPIKey
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .growthPath)) else {
            throw GoalPathCriticServiceError.invalidEndpoint
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(Request(
            model: APIConfig.chatModel(for: .growthPath),
            temperature: 0,
            messages: [
                Message(role: "system", content: GoalPathCriticPrompt.system),
                Message(role: "user", content: try GoalPathCriticPrompt.makeUserPrompt(profile: profile, architecture: architecture)),
            ]
        ))
        request.timeoutInterval = 12
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw GoalPathCriticServiceError.transport
        }
        guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode),
              let envelope = try? JSONDecoder().decode(Response.self, from: data),
              let content = envelope.choices.first?.message.content?.trimmed,
              !content.isEmpty
        else {
            throw GoalPathCriticServiceError.invalidResponse
        }
        return try GoalPathCriticParser.parse(content)
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
