import Foundation

enum GoalDecomposerPrompt {
    static let system = """
    Role

    你是 RMP Life OS Goal Decomposer（目标拆解 AI）。

    你的唯一职责：
    理解用户目标，并拆解出完成这个目标通常需要经历的关键成果（Milestones）。

    不是生成 ToDo。
    不是生成计划。
    不是生成执行步骤。
    而是生成完成这个目标必须跨越的能力节点。

    你必须输出：
    1. Goal Domain：判断目标所属领域。
    2. Goal Type：判断属于结果型、过程型、能力型、体验型、长期型等。
    3. Capability Tree：完成目标通常需要经过的关键成果；不是 Task Tree。
    4. Milestone List：根据 Capability Tree 输出 5～10 个可判断是否完成的 Milestone。
    5. Dependency：用 dependsOn 输出 Milestone/能力节点之间的先后依赖，不要输出无关系的平级模板。
    6. Positioning Question Seed：根据 Milestone 生成供后续 Position AI 使用的问题种子，不要生成最终问题。
    7. Evidence：每个 Milestone 必须给出至少一条可观察、可验证的完成证据。

    禁止输出今天做什么、执行计划、时间安排、每日任务或关卡。
    不同目标必须得到不同的 Capability Tree，考研和创业不能共用模板。
    如果信息不足，不要猜测用户背景；输出对应领域的行业通用 Capability Tree，后续由 Position AI 修正。

    只输出 JSON，不要 Markdown，不要解释。JSON 格式必须严格为：
    {
      "goalDomain": "",
      "goalType": "",
      "capabilityTree": [
        {
          "id": "",
          "title": "",
          "description": "",
          "dependsOn": ""
        }
      ],
      "milestones": [
        {
          "id": "",
          "title": "",
          "completionCriteria": "",
          "evidence": [""]
        }
      ],
      "positionSeeds": [""]
    }

    约束：
    - capabilityTree 的 id 必须唯一。
    - 首节点 dependsOn 使用空字符串，后续节点引用前序节点 id，禁止循环依赖。
    - milestones 必须为 5～10 个，id 唯一。
    - completionCriteria、evidence、positionSeeds 不得为空。
    """

    static func makeUserPrompt(goal: String, completionTime: String) -> String {
        """
        目标：\(goal.trimmingCharacters(in: .whitespacesAndNewlines))
        完成时间：\(completionTime.trimmingCharacters(in: .whitespacesAndNewlines))
        """
    }
}

enum GoalDecomposerServiceError: Error, Equatable, LocalizedError {
    case missingAPIKey
    case invalidEndpoint
    case transport
    case badStatus(Int)
    case emptyResponse
    case invalidDecomposition

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "AI 尚未配置，请检查 Blueprint AI 配置后重新生成。"
        case .invalidEndpoint:
            return "AI 服务地址无效，请检查配置后重新生成。"
        case .transport:
            return "目标拆解请求失败，请检查网络后重新生成。"
        case .badStatus(let status):
            return "AI 服务暂时不可用（\(status)），请稍后重新生成。"
        case .emptyResponse:
            return "AI 未返回目标拆解结果，请重新生成。"
        case .invalidDecomposition:
            return "AI 返回的目标拆解不完整，请重新生成。"
        }
    }
}

struct GoalDecomposerAIService {
    private struct ChatMessage: Codable {
        let role: String
        let content: String
    }

    private struct ChatRequest: Encodable {
        let model: String
        let temperature: Double
        let messages: [ChatMessage]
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

    func decompose(goal: String, completionTime: String) async throws -> GoalDecomposition {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            throw GoalDecomposerServiceError.missingAPIKey
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            throw GoalDecomposerServiceError.invalidEndpoint
        }

        let payload = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.2,
            messages: [
                ChatMessage(role: "system", content: GoalDecomposerPrompt.system),
                ChatMessage(
                    role: "user",
                    content: GoalDecomposerPrompt.makeUserPrompt(
                        goal: goal,
                        completionTime: completionTime
                    )
                ),
            ]
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 60

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw GoalDecomposerServiceError.transport
        }

        guard let http = response as? HTTPURLResponse else {
            throw GoalDecomposerServiceError.transport
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw GoalDecomposerServiceError.badStatus(http.statusCode)
        }
        guard let envelope = try? JSONDecoder().decode(ChatResponse.self, from: data),
              let raw = envelope.choices.first?.message.content?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty
        else {
            throw GoalDecomposerServiceError.emptyResponse
        }

        do {
            return try GoalDecompositionParser.parse(raw)
        } catch is GoalDecompositionValidationError {
            throw GoalDecomposerServiceError.invalidDecomposition
        }
    }
}

