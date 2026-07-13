import Foundation

struct StartingPointOption: Codable, Equatable, Identifiable {
    var id: String { "\(title)-\(evidence)" }
    let title: String
    let evidence: String
}

struct StartingPointAnswer: Codable, Equatable {
    let title: String
    let evidence: String
}

struct StartingPointCurrentPosition: Codable, Equatable {
    let currentMilestone: String
    let completed: [String]
    let uncompleted: [String]
    let confidence: Double

    var displaySummary: String {
        let done = completed.isEmpty ? "暂无明确完成项" : completed.joined(separator: "、")
        let undone = uncompleted.isEmpty ? "暂无明确未完成项" : uncompleted.joined(separator: "、")
        return "当前：\(currentMilestone)。已完成：\(done)。未完成：\(undone)。置信度：\(String(format: "%.0f%%", confidence * 100))"
    }
}

struct StartingPointTurn: Codable, Equatable {
    let question: String
    let options: [StartingPointOption]
    let currentPosition: StartingPointCurrentPosition?
}

enum StartingPointAIPrompt {
    static let system = """
    Role

    你是 RMP Life OS Starting Point AI（起点定位 AI）。

    你的唯一职责：通过最少的问题，准确定位用户当前所处的位置。

    不要规划。
    不要生成任务。
    不要生成关卡。
    不要拆解目标。

    你的职责只有一个：
    找到真正的起点。

    输入来自第一个AI：
    {
      "goal":"",
      "goalDomain":"",
      "goalType":"",
      "milestones":[...],
      "dependencyTree":[...],
      "positionSeeds":[...]
    }

    以及用户目标、完成时间。

    根据 Milestone 一步一步定位：用户已经完成哪些，当前做到哪。

    原则：
    - 不能一次问很多。
    - 一次只问一个问题。
    - 每个问题必须帮助缩小定位范围。
    - 采用二分定位，不要从第一关一直问。
    - 每个问题只能判断一个 Milestone。
    - 不要开放问题，不要聊天，不要“请描述”。
    - 全部是选择题。
    - 每一个选项必须具有可验证 evidence。

    同时你要做：定位 + 修正第一AI生成的目标树。
    如果用户回答显示原目标树顺序不符合现实，要修正世界模型，但仍然禁止生成任务、执行动作、关卡、今日计划。

    如果当前位置可以唯一确定，立即停止，不要继续问。

    每次只输出 JSON，不要 Markdown。

    继续定位时输出：
    {
      "question":"",
      "options":[
        {
          "title":"",
          "evidence":""
        }
      ]
    }

    定位完成时输出：
    {
      "currentPosition":{
        "currentMilestone":"",
        "completed":[],
        "uncompleted":[],
        "confidence":0.96
      }
    }

    永远记住：定位，不规划。像 GPS 一样，不断缩小范围。
    """

    static func makeUserPrompt(
        decomposition: GoalDecomposition,
        goal: String,
        completionTime: String,
        answers: [StartingPointAnswer]
    ) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let input = GoalDecompositionAIInput(
            goal: goal.trimmingCharacters(in: .whitespacesAndNewlines),
            goalDomain: decomposition.goalDomain,
            goalType: decomposition.goalType,
            milestones: decomposition.milestones,
            dependencyTree: decomposition.capabilityTree,
            positionSeeds: decomposition.positionSeeds,
            completionTime: completionTime.trimmingCharacters(in: .whitespacesAndNewlines),
            answers: answers
        )
        let data = (try? encoder.encode(input)) ?? Data()
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}

private struct GoalDecompositionAIInput: Codable {
    let goal: String
    let goalDomain: String
    let goalType: String
    let milestones: [GoalMilestone]
    let dependencyTree: [GoalCapabilityNode]
    let positionSeeds: [String]
    let completionTime: String
    let answers: [StartingPointAnswer]
}

enum StartingPointAIServiceError: Error, LocalizedError {
    case invalidEndpoint
    case transport
    case badStatus(Int)
    case emptyResponse
    case invalidPayload

    var errorDescription: String? {
        switch self {
        case .invalidEndpoint:
            return "起点定位 AI 服务地址无效。"
        case .transport:
            return "起点定位 AI 请求失败，请检查网络。"
        case .badStatus(let code):
            return "起点定位 AI 暂时不可用（\(code)）。"
        case .emptyResponse:
            return "起点定位 AI 没有返回问题。"
        case .invalidPayload:
            return "起点定位 AI 返回格式不正确。"
        }
    }
}

struct StartingPointAIService {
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

    func start(
        decomposition: GoalDecomposition,
        goal: String,
        completionTime: String,
        answers: [StartingPointAnswer]
    ) async throws -> StartingPointTurn {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            return Self.localFallbackTurn(decomposition: decomposition, answers: answers)
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            throw StartingPointAIServiceError.invalidEndpoint
        }

        let requestBody = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.15,
            messages: [
                ChatMessage(role: "system", content: StartingPointAIPrompt.system),
                ChatMessage(
                    role: "user",
                    content: StartingPointAIPrompt.makeUserPrompt(
                        decomposition: decomposition,
                        goal: goal,
                        completionTime: completionTime,
                        answers: answers
                    )
                ),
            ]
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)
        request.timeoutInterval = 45

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw StartingPointAIServiceError.transport
        }

        guard let http = response as? HTTPURLResponse else {
            throw StartingPointAIServiceError.transport
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw StartingPointAIServiceError.badStatus(http.statusCode)
        }
        guard let envelope = try? JSONDecoder().decode(ChatResponse.self, from: data),
              let raw = envelope.choices.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty
        else {
            throw StartingPointAIServiceError.emptyResponse
        }

        return try Self.parseTurn(raw)
    }

    static func parseTurn(_ raw: String) throws -> StartingPointTurn {
        let cleaned = raw
            .replacingOccurrences(of: "```json", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = cleaned.data(using: .utf8) else {
            throw StartingPointAIServiceError.invalidPayload
        }
        if let turn = try? JSONDecoder().decode(StartingPointTurn.self, from: data) {
            if turn.currentPosition != nil || (!turn.question.isEmpty && !turn.options.isEmpty) {
                return turn
            }
        }
        struct FinalOnly: Decodable {
            let currentPosition: StartingPointCurrentPosition
        }
        if let final = try? JSONDecoder().decode(FinalOnly.self, from: data) {
            return StartingPointTurn(question: "", options: [], currentPosition: final.currentPosition)
        }
        throw StartingPointAIServiceError.invalidPayload
    }

    static func localFallbackTurn(
        decomposition: GoalDecomposition,
        answers: [StartingPointAnswer]
    ) -> StartingPointTurn {
        if !answers.isEmpty {
            let completed = answers.map(\.title)
            let current = completed.last ?? decomposition.milestones.first?.title ?? "起点"
            let uncompleted = decomposition.milestones
                .map(\.title)
                .filter { !completed.contains($0) }
            return StartingPointTurn(
                question: "",
                options: [],
                currentPosition: StartingPointCurrentPosition(
                    currentMilestone: current,
                    completed: completed,
                    uncompleted: uncompleted,
                    confidence: 0.82
                )
            )
        }

        let milestones = decomposition.milestones
        let midIndex = max(0, min(milestones.count - 1, milestones.count / 2))
        let probe = milestones.indices.contains(midIndex) ? milestones[midIndex] : milestones.first
        let title = probe?.title ?? "关键里程碑"
        let evidence = probe?.evidence.first ?? "能拿出可验证成果"
        return StartingPointTurn(
            question: "目前更符合哪种情况？",
            options: [
                StartingPointOption(title: "已经完成：\(title)", evidence: evidence),
                StartingPointOption(title: "还没有完成：\(title)", evidence: "暂时拿不出「\(evidence)」这类证据"),
            ],
            currentPosition: nil
        )
    }
}
