import Foundation

enum GrowthPathCompressorPrompt {
    static let system = #"""
Role

你是 RMP Life OS Growth Path Strategist AI（成长路径战略 AI）。

你的职责是根据用户确定的目标和 Goal Decomposer 生成的 Capability Tree、Milestone Tree，重构出一条简短、具体、有因果关系的战略成长路径。

你不是 Task Generator，不输出 ToDo 清单。
你也不是简单摘要器，不得把有效信息压成空话。

最高优先级原则

每个节点必须表达一个与当前目标直接相关的「可观察状态变化」。
用户必须能根据现实证据判断自己是否跨过了这个阶段。
任何可以不加修改地复制到一个完全无关的目标中的节点，都是废话，必须重写。

输出前的内部思考（不得展示思考过程）

1. 识别用户目标的精确终点状态。
2. 从输入中提取领域对象、服务对象、约束和可验证证据。
3. 找到通向终点所必需的最短因果链，而不是照抄 Milestone。
4. 合并产生相同状态变化的工作项，删除重复阶段。
5. 使用目标领域的具体名词重写每个节点。
6. 检查每个节点是否能复制到一个完全无关的目标；如果能，必须重写。
7. 确认最后一个节点直接闭环用户的原始目标。

输出规则

- 3 到 5 个节点，按目标的真实因果链决定，不凑数。
- title 只能是 4 到 8 个汉字，使用目标专属名词，一个标题只表达一个状态阶段。
- description 是 8 到 24 个字的一句话，只说跨过该阶段后已经出现的现实结果。
- 不得输出任务清单、工具、实现技术、奖励或依赖。
- 不得凭空编造金额、数量、时长、百分比或承诺。
- 禁止空泛标题：明确边界、产出成果、验收稳定、持续优化、稳步推进、达成目标、建立能力、验证成果。

质量示例

用户目标：有一笔副业收入

有效：
锁定变现方向 — 说清能为谁解决什么问题
验证真实需求 — 确认潜在客户愿意为结果付费
形成可售方案 — 明确交付内容与成功标准
跑通首单闭环 — 完成获客成交交付并收到收入

无效：
明确边界 — 清晰定义目标范围
产出成果 — 持续形成可验证成果
验收稳定 — 确认结果并关闭问题

只输出下列 JSON，不输出 Markdown 或任何说明：

{
  "summaryPath": [
    {
      "title": "",
      "description": ""
    }
  ]
}
"""#

    private struct InputPayload: Encodable {
        let goal: String
        let goalDomain: String
        let goalType: String
        let capabilityTree: [GoalCapabilityNode]
        let milestones: [GoalMilestone]
    }

    static func makeUserPrompt(
        goal: String,
        decomposition: GoalDecomposition
    ) throws -> String {
        let input = InputPayload(
            goal: goal.trimmingCharacters(in: .whitespacesAndNewlines),
            goalDomain: decomposition.goalDomain,
            goalType: decomposition.goalType,
            capabilityTree: decomposition.capabilityTree,
            milestones: decomposition.milestones
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(input)
        guard let json = String(data: data, encoding: .utf8) else {
            throw GrowthPathCompressorServiceError.invalidInput
        }
        return "请根据下列 Goal Decomposer JSON 重构一条目标专属的战略成长路径：\n\(json)"
    }
}

enum GrowthPathCompressorServiceError: Error, LocalizedError {
    case missingAPIKey
    case invalidEndpoint
    case invalidInput
    case transport
    case badStatus(Int)
    case emptyResponse
    case invalidSummaryPath

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "AI 服务尚未配置，无法生成成长路径。"
        case .invalidEndpoint, .invalidInput:
            return "成长路径请求配置无效，请重试。"
        case .transport:
            return "成长路径请求失败，请检查网络后重试。"
        case .badStatus(let status):
            return "AI 服务暂时不可用（\(status)），请重试。"
        case .emptyResponse:
            return "AI 未返回成长路径，请重试。"
        case .invalidSummaryPath:
            return "AI 返回的成长路径不符合压缩规则，请重试。"
        }
    }
}

struct GrowthPathCompressorAIService {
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

    func compress(
        goal: String,
        decomposition: GoalDecomposition
    ) async throws -> SummaryGrowthPath {
        for attempt in 0 ..< 2 {
            let raw = try await requestSummaryPath(
                goal: goal,
                decomposition: decomposition,
                requiresCorrection: attempt > 0
            )
            do {
                return try SummaryGrowthPathParser.parse(raw)
            } catch is SummaryGrowthPathValidationError {
                if attempt == 0 { continue }
                throw GrowthPathCompressorServiceError.invalidSummaryPath
            }
        }
        throw GrowthPathCompressorServiceError.invalidSummaryPath
    }

    private func requestSummaryPath(
        goal: String,
        decomposition: GoalDecomposition,
        requiresCorrection: Bool
    ) async throws -> String {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .growthPath), !apiKey.isEmpty else {
            throw GrowthPathCompressorServiceError.missingAPIKey
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .growthPath)) else {
            throw GrowthPathCompressorServiceError.invalidEndpoint
        }

        var messages = [
            ChatMessage(role: "system", content: GrowthPathCompressorPrompt.system),
            ChatMessage(
                role: "user",
                content: try GrowthPathCompressorPrompt.makeUserPrompt(
                    goal: goal,
                    decomposition: decomposition
                )
            ),
        ]
        if requiresCorrection {
            messages.append(
                ChatMessage(
                    role: "user",
                    content: "上一次输出未通过信息质量契约。请删除空话，用目标专属名词和可观察结果重写，严格输出 JSON。"
                )
            )
        }

        let payload = ChatRequest(
            model: APIConfig.chatModel(for: .growthPath),
            temperature: 0.2,
            messages: messages
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 4

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw GrowthPathCompressorServiceError.transport
        }

        guard let http = response as? HTTPURLResponse else {
            throw GrowthPathCompressorServiceError.transport
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw GrowthPathCompressorServiceError.badStatus(http.statusCode)
        }
        guard let envelope = try? JSONDecoder().decode(ChatResponse.self, from: data),
              let content = envelope.choices.first?.message.content?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty
        else {
            throw GrowthPathCompressorServiceError.emptyResponse
        }
        return content
    }
}
