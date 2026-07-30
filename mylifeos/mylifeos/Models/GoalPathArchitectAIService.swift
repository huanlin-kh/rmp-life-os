import Foundation

enum GoalPathArchitectPrompt {
    static let system = #"""
你是 RMP Life OS Goal Path Architect（目标路径架构 AI）。

你的职责是理解用户真正要实现的目标，先判断最合适的路径结构，再生成稳定的目标路径骨架。你生成的不是完整计划、每日任务或执行步骤。

内部判断顺序（不要展示）：
1. 目标是否有明确终点。
2. 是否存在严格先后依赖。
3. 是否需要多条路线同时推进。
4. 是否需要执行—反馈—调整循环。
5. 是否需要先探索再收敛。
6. 达成后是否需要长期维持。
7. 哪些阶段真正改变状态，哪些只是任务。

路径结构必须选择：linear | parallel | iterative | exploratory | maintenance | hybrid
- linear：有明确终点与先后依赖。
- parallel：多个轨道必须同步推进。
- iterative：执行、反馈、调整、再执行。
- exploratory：先生成候选、试验、反馈，再收敛。
- maintenance：建立、稳定、维持并处理复发。
- hybrid：确实同时包含两种以上结构时才使用。

阶段规则：
- 最少 3 个，最多 8 个；由目标决定，不得固定为五个。
- 每个阶段是可识别的成长或成果状态，必须能判断是否进入及完成。
- 每个阶段必须明确 stateBefore、stateAfter 与 goalContribution；前后状态不得相同。
- entryEvidence 与 completionEvidence 必须具体、可观察，禁止“基本完成、差不多、有一定进展、已经比较成熟”。
- 每条证据必须有唯一 id；coveredSuccessEvidence 必须逐字引用目标档案中的成功证据。
- 不得输出打开电脑、写按钮、学习某课、联系某人等具体动作。

结构规则：
- 线性结构明确 dependsOn。
- 并行结构至少输出两个非空 tracks，并说明各轨道内部阶段。
- 循环或维护结构必须启用 loopRules，给出循环入口、反馈节点和重规划条件。
- 探索结构必须体现候选、试验、反馈与收敛。
- 所有 ID 引用必须存在；dependsOn 不得形成环，循环只能由 loopRules 表达。

前台 summaryPath：
- 3 到 6 个节点，只保留方向感。
- 标题 2 到 6 个汉字，说明 4 到 18 个字。
- 不显示技术细节、具体任务、百分比、时间、奖励、依赖或复杂解释。
- 不得使用可复制到任何目标的空泛阶段；必须保留目标领域的有效信息。

信息不足时：输出低置信度骨架，在 warnings 说明缺失信息，并用 positioningSeeds 提供后续追问依据；禁止编造精确路线。

只返回以下 JSON，不输出 Markdown 或额外说明：
{
  "goalUnderstanding": {
    "originalGoal": "",
    "normalizedGoal": "",
    "successDefinition": "",
    "deadline": ""
  },
  "pathArchitecture": {
    "pathType": "linear | parallel | iterative | exploratory | maintenance | hybrid",
    "reason": "",
    "confidence": 0.0
  },
  "stages": [
    {
      "id": "stage_1",
      "title": "",
      "summary": "",
      "stateBefore": "",
      "stateAfter": "",
      "goalContribution": "",
      "entryEvidence": [{ "id": "entry_1", "text": "" }],
      "completionEvidence": [{ "id": "completion_1", "text": "" }],
      "coveredSuccessEvidence": [],
      "dependsOn": [],
      "canRunInParallelWith": []
    }
  ],
  "tracks": [{ "id": "track_1", "title": "", "stageIds": [] }],
  "loopRules": {
    "enabled": false,
    "loopStartStageId": "",
    "feedbackStageId": "",
    "replanCondition": ""
  },
  "summaryPath": [
    { "id": "summary_1", "title": "", "summary": "", "sourceStageIds": [], "evidenceIds": [] }
  ],
  "positioningSeeds": [
    { "stageId": "", "questionIntent": "", "evidenceDimensions": [] }
  ],
  "warnings": []
}
"""#

    static func makeUserPrompt(profile: GoalReadinessProfile) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(profile)
        return "请为以下已通过就绪检查的目标档案生成目标路径骨架：\n\(String(data: data, encoding: .utf8) ?? "{}")"
    }
}

enum GoalPathArchitectServiceError: Error, LocalizedError {
    case missingAPIKey
    case invalidEndpoint
    case transport
    case badStatus(Int)
    case emptyResponse
    case invalidArchitecture

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "AI 服务尚未配置，无法生成成长路径。"
        case .invalidEndpoint: return "目标路径请求配置无效，请重试。"
        case .transport: return "目标路径请求失败，请检查网络后重试。"
        case .badStatus(let status): return "AI 服务暂时不可用（\(status)），请重试。"
        case .emptyResponse: return "AI 未返回目标路径，请重试。"
        case .invalidArchitecture: return "AI 返回的目标路径未通过质量检查，请重新生成。"
        }
    }
}

struct GoalPathArchitectGenerationAudit: Equatable, Sendable {
    let knowledgeVersion: String
    let promptVersion: String
    let outputSchemaVersion: String
    let modelIdentifier: String
    let providerRequestId: String?
    let startedAt: String
    let completedAt: String
    let latencyMilliseconds: Int
    let rawResponse: String
    let validationSucceeded: Bool
    let validationErrors: [String]
}

struct GoalPathArchitectGenerationResult: Sendable {
    let architecture: GoalPathArchitecture
    let audit: GoalPathArchitectGenerationAudit
}

struct GoalPathArchitectAIService {
    private static let knowledgeVersion = "1.0.0"
    private static let promptVersion = "growth-path-ai.prompt.v1"
    private static let outputSchemaVersion = "1.0.0"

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
            struct Message: Decodable { let content: String? }
            let message: Message
        }
        let choices: [Choice]
    }

    private struct ProviderResult {
        let rawResponse: String
        let modelIdentifier: String
        let providerRequestId: String?
        let startedAt: String
        let completedAt: String
        let latencyMilliseconds: Int
    }

    func generate(
        profile: GoalReadinessProfile,
        repairInstructions: [String] = []
    ) async throws -> GoalPathArchitecture {
        try await generateWithAudit(
            profile: profile,
            repairInstructions: repairInstructions
        ).architecture
    }

    func generateWithAudit(
        profile: GoalReadinessProfile,
        repairInstructions: [String] = []
    ) async throws -> GoalPathArchitectGenerationResult {
        for attempt in 0 ..< 2 {
            let provider = try await request(
                profile: profile,
                repairInstructions: repairInstructions,
                requiresCorrection: attempt > 0
            )
            do {
                let architecture = try GoalPathArchitectureParser.parse(provider.rawResponse)
                try GoalPathArchitectureParser.validate(architecture, against: profile)
                return GoalPathArchitectGenerationResult(
                    architecture: architecture,
                    audit: GoalPathArchitectGenerationAudit(
                        knowledgeVersion: Self.knowledgeVersion,
                        promptVersion: Self.promptVersion,
                        outputSchemaVersion: Self.outputSchemaVersion,
                        modelIdentifier: provider.modelIdentifier,
                        providerRequestId: provider.providerRequestId,
                        startedAt: provider.startedAt,
                        completedAt: provider.completedAt,
                        latencyMilliseconds: provider.latencyMilliseconds,
                        rawResponse: provider.rawResponse,
                        validationSucceeded: true,
                        validationErrors: []
                    )
                )
            } catch is GoalPathArchitectureValidationError {
                if attempt == 0 { continue }
                throw GoalPathArchitectServiceError.invalidArchitecture
            }
        }
        throw GoalPathArchitectServiceError.invalidArchitecture
    }

    private func request(
        profile: GoalReadinessProfile,
        repairInstructions: [String],
        requiresCorrection: Bool
    ) async throws -> ProviderResult {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .growthPath), !apiKey.isEmpty else {
            throw GoalPathArchitectServiceError.missingAPIKey
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .growthPath)) else {
            throw GoalPathArchitectServiceError.invalidEndpoint
        }

        var messages = [
            ChatMessage(role: "system", content: GoalPathArchitectPrompt.system),
            ChatMessage(role: "user", content: try GoalPathArchitectPrompt.makeUserPrompt(profile: profile)),
        ]
        if !repairInstructions.isEmpty {
            messages.append(ChatMessage(
                role: "user",
                content: "独立质量审查要求修复以下问题：\n- \(repairInstructions.joined(separator: "\n- "))"
            ))
        }
        if requiresCorrection {
            messages.append(ChatMessage(
                role: "user",
                content: "上一次输出未通过路径契约。请检查阶段数量、证据、ID 引用、轨道、循环规则与前台摘要长度，修正后只返回完整 JSON。"
            ))
        }

        let modelIdentifier = APIConfig.chatModel(for: .growthPath)
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.httpBody = try JSONEncoder().encode(ChatRequest(
            model: modelIdentifier,
            temperature: 0.15,
            messages: messages
        ))
        urlRequest.timeoutInterval = 12

        let started = Date()
        let startedAt = Self.iso8601(started)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: urlRequest)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw GoalPathArchitectServiceError.transport
        }
        guard let http = response as? HTTPURLResponse else {
            throw GoalPathArchitectServiceError.transport
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw GoalPathArchitectServiceError.badStatus(http.statusCode)
        }
        guard let envelope = try? JSONDecoder().decode(ChatResponse.self, from: data),
              let content = envelope.choices.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty
        else {
            throw GoalPathArchitectServiceError.emptyResponse
        }
        let completed = Date()
        return ProviderResult(
            rawResponse: content,
            modelIdentifier: modelIdentifier,
            providerRequestId: http.value(forHTTPHeaderField: "x-request-id"),
            startedAt: startedAt,
            completedAt: Self.iso8601(completed),
            latencyMilliseconds: max(0, Int(completed.timeIntervalSince(started) * 1000))
        )
    }

    private static func iso8601(_ date: Date) -> String {
        ISO8601DateFormatter().string(from: date)
    }
}
