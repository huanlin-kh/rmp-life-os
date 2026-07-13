//
//  BlueprintPlanAIService.swift
//  mylifeos
//
//  OpenAI-compatible Chat Completions · 专属蓝图规划 JSON 生成。
//

import Foundation

struct BlueprintPlanInput: Equatable {
    var territory: String
    var finalGoal: String
    var currentPosition: String
    var mainObstacle: String
    var dailyTime: String
    var actionPreference: String = ""
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }
}

struct BlueprintPlanGenerationResult: Equatable {
    var plan: BlueprintPlanPayload
    var rawJSON: String
}

struct BlueprintPlanPayload: Codable, Equatable {
    struct Territory: Codable, Equatable {
        var name: String
        var finalGoal: String
        var currentPosition: String
        var mainObstacle: String
        var dailyTime: String
        var summary: String
        var currentStageName: String
        var nextStep: String
    }

    struct Stage: Codable, Equatable, Identifiable {
        var id: String
        var name: String
        var goal: String
        var whyImportant: String
        var status: String
        var progress: Int
        var passStandard: String
        var levels: [Level]
    }

    struct Level: Codable, Equatable, Identifiable {
        var id: String
        var name: String
        var goal: String
        var whyImportant: String
        var status: String
        var passStandard: String
        var estimatedDays: Int
        var keyActions: [KeyAction]
    }

    struct KeyAction: Codable, Equatable, Identifiable {
        var id: String
        var title: String
        var why: String
        var steps: [String]
        var estimatedMinutes: Int
        var doneStandard: String
        var canStartToday: Bool
    }

    struct TodayFirstFlag: Codable, Equatable {
        var title: String
        var why: String
        var afterCompletion: String
        var steps: [String]
        var estimatedMinutes: Int
        var doneStandard: String
        var sourceLevelId: String
        var sourceActionId: String

        init(
            title: String,
            why: String,
            afterCompletion: String = "",
            steps: [String],
            estimatedMinutes: Int,
            doneStandard: String,
            sourceLevelId: String,
            sourceActionId: String
        ) {
            self.title = title
            self.why = why
            self.afterCompletion = afterCompletion
            self.steps = steps
            self.estimatedMinutes = estimatedMinutes
            self.doneStandard = doneStandard
            self.sourceLevelId = sourceLevelId
            self.sourceActionId = sourceActionId
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = try container.decode(String.self, forKey: .title)
            why = try container.decode(String.self, forKey: .why)
            afterCompletion = try container.decodeIfPresent(String.self, forKey: .afterCompletion) ?? ""
            steps = try container.decode([String].self, forKey: .steps)
            estimatedMinutes = try container.decode(Int.self, forKey: .estimatedMinutes)
            doneStandard = try container.decode(String.self, forKey: .doneStandard)
            sourceLevelId = try container.decode(String.self, forKey: .sourceLevelId)
            sourceActionId = try container.decode(String.self, forKey: .sourceActionId)
        }
    }

    /// 验证路径图（蓝图 V2 核心，非任务树）
    struct VerificationPath: Codable, Equatable {
        var successPath: [String]
        var criticalGapName: String
        var criticalGapReason: String
        var nextVerificationAction: String
        var nextVerificationWhy: String
        var currentPriorityLevel: String
        var currentStageRisk: String
        var nextStageCondition: String

        init(
            successPath: [String] = [],
            criticalGapName: String = "",
            criticalGapReason: String = "",
            nextVerificationAction: String = "",
            nextVerificationWhy: String = "",
            currentPriorityLevel: String = "",
            currentStageRisk: String = "",
            nextStageCondition: String = ""
        ) {
            self.successPath = successPath
            self.criticalGapName = criticalGapName
            self.criticalGapReason = criticalGapReason
            self.nextVerificationAction = nextVerificationAction
            self.nextVerificationWhy = nextVerificationWhy
            self.currentPriorityLevel = currentPriorityLevel
            self.currentStageRisk = currentStageRisk
            self.nextStageCondition = nextStageCondition
        }
    }

    var territory: Territory
    var verificationPath: VerificationPath?
    var stages: [Stage]
    var todayFirstFlag: TodayFirstFlag

    init(
        territory: Territory,
        verificationPath: VerificationPath? = nil,
        stages: [Stage],
        todayFirstFlag: TodayFirstFlag
    ) {
        self.territory = territory
        self.verificationPath = verificationPath
        self.stages = stages
        self.todayFirstFlag = todayFirstFlag
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        territory = try container.decode(Territory.self, forKey: .territory)
        verificationPath = try container.decodeIfPresent(VerificationPath.self, forKey: .verificationPath)
        stages = try container.decode([Stage].self, forKey: .stages)
        todayFirstFlag = try container.decode(TodayFirstFlag.self, forKey: .todayFirstFlag        )
    }
}

extension BlueprintPlanPayload.VerificationPath {
    var isEmpty: Bool {
        successPath.isEmpty
            && criticalGapName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && criticalGapReason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

enum BlueprintPlanAIService {
    /// AI 单次尝试上限（秒）— 超时立即回本地增强蓝图
    private static let aiAttemptTimeoutNanoseconds: UInt64 = 2_000_000_000
    /// 生成页整体等待预算。低于 3 秒，给页面跳转和渲染留出余量。
    static let maximumGenerationWaitSeconds: TimeInterval = 2.6
    /// 整次生成硬上限：超时必返回本地可执行蓝图
    private static let overallDeadlineNanoseconds: UInt64 = UInt64(maximumGenerationWaitSeconds * 1_000_000_000)
    private static let aiMaxOutputTokens = 900
    private static let aiRequestTimeout: TimeInterval = 2.0

    private static let blueprintFastURLSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = aiRequestTimeout
        config.timeoutIntervalForResource = 3
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }()

    enum BlueprintPlanError: LocalizedError {
        case emptyInput
        case emptyResponse
        case invalidJSON
        case missingAIConfiguration

        var errorDescription: String? {
            switch self {
            case .emptyInput:
                return "蓝图调研数据不完整，无法生成规划。"
            case .emptyResponse:
                return "AI 未返回蓝图规划内容。"
            case .invalidJSON:
                return "AI 返回内容不是可解析的 JSON。"
            case .missingAIConfiguration:
                return "未配置蓝图 AI，无法生成路径规划图。"
            }
        }
    }

    static func generateBlueprintPlan(
        input: BlueprintPlanInput,
        requiresAI: Bool = false
    ) async throws -> BlueprintPlanGenerationResult {
        let cleaned = cleanedInput(input)
        guard !cleaned.territory.isEmpty, !cleaned.finalGoal.isEmpty else {
            throw BlueprintPlanError.emptyInput
        }

        let fallbackPlan = BlueprintPlanLocalBuilder.build(input: cleaned)
        let skeleton = BlueprintPlanLocalBuilder.enrichStandards(in: fallbackPlan, input: cleaned)
        let fallbackResult = BlueprintPlanGenerationResult(plan: skeleton, rawJSON: rawJSON(from: skeleton))
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint) else {
            if requiresAI { throw BlueprintPlanError.missingAIConfiguration }
            return fallbackResult
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            if requiresAI { throw BlueprintPlanError.missingAIConfiguration }
            return fallbackResult
        }

        var baseRequest = URLRequest(url: url)
        baseRequest.httpMethod = "POST"
        baseRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        baseRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        baseRequest.timeoutInterval = aiRequestTimeout

        if requiresAI {
            return try await remotePlanOrThrow(
                request: baseRequest,
                input: cleaned,
                skeleton: skeleton
            )
        }

        return await withDeadline(fallback: fallbackResult, nanoseconds: overallDeadlineNanoseconds) {
            await remotePlanOrFallback(
                request: baseRequest,
                input: cleaned,
                fallback: fallbackResult,
                skeleton: skeleton
            )
        }
    }

    private static func withDeadline<T>(
        fallback: T,
        nanoseconds: UInt64,
        operation: @escaping () async -> T
    ) async -> T {
        await withTaskGroup(of: T.self) { group in
            group.addTask {
                await operation()
            }
            group.addTask {
                try? await Task.sleep(nanoseconds: nanoseconds)
                return fallback
            }
            let result = await group.next() ?? fallback
            group.cancelAll()
            return result
        }
    }

    private static func remotePlanOrFallback(
        request: URLRequest,
        input: BlueprintPlanInput,
        fallback: BlueprintPlanGenerationResult,
        skeleton: BlueprintPlanPayload
    ) async -> BlueprintPlanGenerationResult {
        do {
            let candidateJSON = try await withTimeout(nanoseconds: aiAttemptTimeoutNanoseconds) {
                try await runJSONStep(
                    request: request,
                    schemaName: "BlueprintPlanPayload",
                    systemPrompt: fastPlanSystemPrompt,
                    userPrompt: fastPlanPrompt(input: input, skeleton: skeleton),
                    maxOutputTokens: aiMaxOutputTokens,
                    includeSchemaInUserPrompt: false
                )
            }

            if let result = try decodeAndFinalizePlan(
                from: candidateJSON,
                input: input,
                skeleton: skeleton
            ) {
                return result
            }
        } catch {
            // 网络/超时/解析失败时走本地可执行兜底。
        }

        return fallback
    }

    private static func remotePlanOrThrow(
        request: URLRequest,
        input: BlueprintPlanInput,
        skeleton: BlueprintPlanPayload
    ) async throws -> BlueprintPlanGenerationResult {
        let candidateJSON = try await withTimeout(nanoseconds: aiAttemptTimeoutNanoseconds) {
            try await runJSONStep(
                request: request,
                schemaName: "BlueprintPlanPayload",
                systemPrompt: fastPlanSystemPrompt,
                userPrompt: fastPlanPrompt(input: input, skeleton: skeleton),
                maxOutputTokens: aiMaxOutputTokens,
                includeSchemaInUserPrompt: false
            )
        }

        guard let result = try decodeAndFinalizePlan(
            from: candidateJSON,
            input: input,
            skeleton: skeleton
        ) else {
            throw BlueprintPlanError.invalidJSON
        }
        return result
    }

    private static func withTimeout<T>(
        nanoseconds: UInt64,
        operation: @escaping () async throws -> T
    ) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask {
                try await operation()
            }
            group.addTask {
                try await Task.sleep(nanoseconds: nanoseconds)
                throw BlueprintPlanError.emptyResponse
            }
            let result = try await group.next()!
            group.cancelAll()
            return result
        }
    }

    private static func decodeAndFinalizePlan(
        from candidateJSON: String,
        input: BlueprintPlanInput,
        skeleton: BlueprintPlanPayload
    ) throws -> BlueprintPlanGenerationResult? {
        let plan = try decodePlan(from: candidateJSON)
        guard isUserFacingPlan(plan, input: input) else { return nil }
        var merged = mergeAIPlan(plan, over: skeleton, input: input)
        merged = BlueprintPlanLocalBuilder.enrichStandards(in: merged, input: input)
        guard !BlueprintPlanLocalBuilder.hasRepetitiveStandards(merged) else { return nil }
        let evidenceFailures = EvidenceBlueprintValidator.validatePlanPayload(merged)
        guard evidenceFailures.isEmpty else { return nil }
        return BlueprintPlanGenerationResult(plan: merged, rawJSON: rawJSON(from: merged))
    }

    private static func mergeAIPlan(
        _ ai: BlueprintPlanPayload,
        over skeleton: BlueprintPlanPayload,
        input: BlueprintPlanInput
    ) -> BlueprintPlanPayload {
        guard ai.stages.count == skeleton.stages.count else { return ai }
        var merged = ai
        merged.territory.name = input.territory.ifEmpty(skeleton.territory.name)
        merged.territory.finalGoal = input.finalGoal.ifEmpty(skeleton.territory.finalGoal)
        merged.territory.currentPosition = input.currentPosition.ifEmpty(skeleton.territory.currentPosition)
        merged.territory.mainObstacle = input.mainObstacle.ifEmpty(skeleton.territory.mainObstacle)
        merged.territory.dailyTime = input.dailyTime.ifEmpty(skeleton.territory.dailyTime)
        if merged.territory.summary.trimmingCharacters(in: .whitespacesAndNewlines).count < 12 {
            merged.territory.summary = skeleton.territory.summary
        }
        if BlueprintPlanLocalBuilder.containsDevLeak(merged.todayFirstFlag.title) {
            merged.todayFirstFlag = skeleton.todayFirstFlag
        }
        if merged.verificationPath == nil || merged.verificationPath?.isEmpty == true {
            merged.verificationPath = skeleton.verificationPath
        }
        if merged.todayFirstFlag.afterCompletion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            merged.todayFirstFlag.afterCompletion = skeleton.todayFirstFlag.afterCompletion
        }
        return merged
    }

    private static func cleanedInput(_ input: BlueprintPlanInput) -> BlueprintPlanInput {
        BlueprintPlanInput(
            territory: input.territory.trimmingCharacters(in: .whitespacesAndNewlines),
            finalGoal: input.finalGoal.trimmingCharacters(in: .whitespacesAndNewlines),
            currentPosition: input.currentPosition.trimmingCharacters(in: .whitespacesAndNewlines),
            mainObstacle: input.mainObstacle.trimmingCharacters(in: .whitespacesAndNewlines),
            dailyTime: input.dailyTime.trimmingCharacters(in: .whitespacesAndNewlines),
            actionPreference: input.actionPreference.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private static func userPrompt(input: BlueprintPlanInput) -> String {
        """
        用户数据：
        territory: \(input.territory)
        finalGoal: \(input.finalGoal)
        currentPosition: \(input.currentPosition.ifEmpty("未填写"))
        mainObstacle: \(input.mainObstacle.ifEmpty("未填写"))
        dailyTime: \(input.dailyTime.ifEmpty("未填写"))
        actionPreference: \(input.actionPreference.ifEmpty("未填写"))
        """
    }

    private static func runJSONStep(
        request baseRequest: URLRequest,
        schemaName: String,
        schema: [String: Any] = blueprintPlanSchema,
        systemPrompt: String,
        userPrompt: String,
        maxOutputTokens: Int,
        includeSchemaInUserPrompt: Bool = true
    ) async throws -> String {
        var request = baseRequest
        request.timeoutInterval = aiRequestTimeout
        let schemaBlock = includeSchemaInUserPrompt
            ? """

                    JSON Schema name: \(schemaName)
                    JSON Schema:
                    \(compactJSONString(from: schema))
                    """
            : ""
        let body: [String: Any] = [
            "model": APIConfig.chatModel(for: .blueprint),
            "messages": [
                [
                    "role": "system",
                    "content": "\(systemPrompt)\n\n输出要求：只返回一个 JSON 对象，不要 markdown，不要解释，不要额外文字。"
                ],
                [
                    "role": "user",
                    "content": """
                    \(userPrompt)\(schemaBlock)
                    """
                ]
            ],
            "response_format": ["type": "json_object"],
            "max_tokens": maxOutputTokens
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await blueprintFastURLSession.data(for: request)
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

        let responsePayload = try JSONDecoder().decode(ChatCompletionsPayload.self, from: data)
        return try normalizedJSON(from: responsePayload.extractedText)
    }

    private static func repairJSONStep(
        request baseRequest: URLRequest,
        schemaName: String,
        schemaText: String,
        invalidText: String?,
        maxOutputTokens: Int
    ) async throws -> String {
        guard let invalidText = invalidText?.trimmingCharacters(in: .whitespacesAndNewlines), !invalidText.isEmpty else {
            throw BlueprintPlanError.emptyResponse
        }

        var request = baseRequest
        let body: [String: Any] = [
            "model": APIConfig.chatModel(for: .blueprint),
            "messages": [
                [
                    "role": "system",
                    "content": "你是 JSON 修复器。只把输入修复为一个合法 JSON 对象；不得解释、不得 markdown、不得添加 schema 之外的字段。"
                ],
                [
                    "role": "user",
                    "content": """
                    JSON Schema name: \(schemaName)
                    JSON Schema:
                    \(schemaText)

                    待修复内容：
                    \(invalidText)
                    """
                ]
            ],
            "response_format": ["type": "json_object"],
            "max_tokens": max(1200, min(maxOutputTokens, 12000))
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await APIConfig.aiURLSession.data(for: request)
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

        let responsePayload = try JSONDecoder().decode(ChatCompletionsPayload.self, from: data)
        return try normalizedJSON(from: responsePayload.extractedText)
    }

    private static func normalizedJSON(from text: String?) throws -> String {
        guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
            throw BlueprintPlanError.emptyResponse
        }
        let stripped = stripMarkdownFence(text)
        for json in jsonObjectCandidates(from: stripped) {
            guard let data = json.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data),
                  JSONSerialization.isValidJSONObject(object),
                  let pretty = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]),
                  let raw = String(data: pretty, encoding: .utf8)
            else { continue }
            return raw
        }
        throw BlueprintPlanError.invalidJSON
    }

    private static func decodePlan(from json: String) throws -> BlueprintPlanPayload {
        guard let data = json.data(using: .utf8) else {
            throw BlueprintPlanError.invalidJSON
        }
        do {
            return try JSONDecoder().decode(BlueprintPlanPayload.self, from: data)
        } catch {
            throw BlueprintPlanError.invalidJSON
        }
    }

    private static func compactJSONString(from object: Any) -> String {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
              let text = String(data: data, encoding: .utf8)
        else { return "{}" }
        return text
    }

    private static func stripMarkdownFence(_ text: String) -> String {
        text.replacingOccurrences(of: "```json", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func jsonObjectCandidates(from text: String) -> [String] {
        if let data = text.data(using: .utf8),
           let object = try? JSONSerialization.jsonObject(with: data),
           JSONSerialization.isValidJSONObject(object)
        {
            return [text]
        }

        var candidates: [String] = []
        var cursor = text.startIndex
        while cursor < text.endIndex {
            guard let start = text[cursor...].firstIndex(of: "{") else { break }
            if let candidate = firstBalancedJSONObject(in: text, startingAt: start) {
                candidates.append(candidate.text)
                cursor = text.index(after: candidate.end)
            } else {
                cursor = text.index(after: start)
            }
        }
        return candidates
    }

    private static func firstBalancedJSONObject(in text: String, startingAt start: String.Index) -> (text: String, end: String.Index)? {
        var depth = 0
        var inString = false
        var escaping = false
        var index = start

        while index < text.endIndex {
            let ch = text[index]

            if inString {
                if escaping {
                    escaping = false
                } else if ch == "\\" {
                    escaping = true
                } else if ch == "\"" {
                    inString = false
                }
            } else if ch == "\"" {
                inString = true
            } else if ch == "{" {
                depth += 1
            } else if ch == "}" {
                depth -= 1
                if depth == 0 {
                    return (String(text[start ... index]), index)
                }
            }

            index = text.index(after: index)
        }

        return nil
    }

    private static func isUserFacingPlan(_ plan: BlueprintPlanPayload, input: BlueprintPlanInput) -> Bool {
        let blob = [
            plan.territory.summary,
            plan.territory.nextStep,
            plan.territory.currentStageName,
            plan.todayFirstFlag.title,
            plan.stages.map(\.name).joined(separator: "\n"),
            plan.stages.flatMap(\.levels).map(\.name).joined(separator: "\n"),
            plan.stages.flatMap(\.levels).flatMap(\.keyActions).map(\.title).joined(separator: "\n"),
        ].joined(separator: "\n")
        guard !BlueprintPlanLocalBuilder.containsDevLeak(blob) else { return false }

        let goal = input.finalGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if goal.count >= 4 {
            let goalSnippet = String(goal.prefix(4))
            if !blob.localizedCaseInsensitiveContains(goalSnippet) {
                let keywords = meaningfulKeywords(from: goal)
                if !keywords.isEmpty && !keywords.contains(where: { blob.localizedCaseInsensitiveContains($0) }) {
                    return false
                }
            }
        }
        return !plan.stages.isEmpty
            && plan.stages.contains(where: { !$0.levels.isEmpty })
            && plan.stages.flatMap(\.levels).contains(where: { !$0.keyActions.isEmpty })
    }

    private static func meaningfulKeywords(from text: String) -> [String] {
        text
            .components(separatedBy: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 2 }
            .prefix(6)
            .map { String($0) }
    }

    private static func rawJSON(from plan: BlueprintPlanPayload) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(plan),
              let text = String(data: data, encoding: .utf8)
        else { return "{}" }
        return text
    }
}

private extension BlueprintPlanAIService {
    struct ChatCompletionsPayload: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String?
            }
            let message: Message
        }

        var extractedText: String? {
            choices.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let choices: [Choice]
    }

    static let strategistSystemPrompt = """
    你是 RMP Life OS 的顶级人生战略规划师。
    你不是计划生成器，不是为了生成漂亮计划而凑阶段、凑关卡。
    你的任务是找到用户从当前位置到目标的最短可验证路径。

    优先级：
    1. 路径正确性
    2. 行动可执行性
    3. 计划完整性

    工作方式：
    1. 先判断终点是什么。
    2. 再判断当前位置是什么。
    3. 再判断当前位置到终点的真实差距。
    4. 再判断最大阻碍如何影响路径。
    5. 最后用逆向规划倒推最短路径。

    反幻觉约束：
    1. 不确定时不要编造。
    2. 优先给出最小可验证路径。
    3. 不要输出看起来正确但无法验证的内容。
    4. 不要使用“坚持、努力、学习更多、提升自己”这类空话。

    只返回 JSON，不要 markdown，不要解释，不要额外文字。
    """

    static let finalPlanSystemPrompt = """
    你是 RMP Life OS 的顶级人生战略规划师。
    你已经完成战略分析、路线草案和路线自审。
    现在只输出最终专属蓝图 JSON。

    最终蓝图必须体现：
    1. 先战略判断，再生成路线。
    2. 用逆向规划从终点倒推到当前位置。
    3. 不为了凑阶段或关卡而填充内容。
    4. 选择最短可验证路径，而不是最完整但臃肿的路径。
    5. 不确定的地方转化为最小验证动作。
    6. 阶段是大周期推进节点，数量3-5个，够用即可。
    7. 关卡是可验证的小目标，每阶段1-6个，够用即可。
    8. 关键动作是真正推动结果的杠杆动作。
    9. 每个关卡必须有通关标准。
    10. 每个关键动作必须有完成标准。
    11. 今日第一旗必须15分钟内能开始。
    12. 如果用户障碍是“不知道怎么做”，关键动作要更细。
    13. 如果用户障碍是“知道但不想做”，关键动作要更小，并加入启动动作。
    14. 如果用户障碍是“容易分心”，关键动作要加入专注/锁机场景。
    15. 如果用户障碍是“害怕失败/完美主义”，关键动作要偏向最小验证。

    只返回 JSON，不要 markdown，不要解释，不要额外文字。
    """

    static let fastPlanSystemPrompt = """
    你是 RMP Life OS 的证据驱动蓝图引擎 V3。
    蓝图不是 Todo List，而是从验证目标倒推的最短验证路径图。

    必须输出的 8 项（缺任意一项 = FAIL）：
    1. 验证目标（territory.finalGoal）
    2. 成功路径（verificationPath.successPath）
    3. 当前位置（territory.currentPosition）
    4. 当前最大缺口（verificationPath.criticalGapName + criticalGapReason，只能 1 个）
    5. 当前优先关卡（verificationPath.currentPriorityLevel）
    6. 今日第一旗（todayFirstFlag：动作 + why + afterCompletion）
    7. 当前阶段最大风险（verificationPath.currentStageRisk，禁止模板：拖延/懒惰/每日推进不稳定）
    8. 下一阶段条件（verificationPath.nextStageCondition）

    结构：验证目标 → 证据阶段 → 证据关卡（状态变化）→ 最小验证动作

    V3 核心定义：
    - 阶段 = 当前最缺失的证据类型，必须回答「完成后获得什么新证据」。
    - 关卡 = 状态发生变化，必须回答「从什么状态变成什么状态」。
    - 步骤/关键动作 = 获得下一份证据的最小动作，15 分钟内可开始。
    - 所有行动都必须换回来一份新的证据。

    禁止：
    - 任务树 / 待办清单式关卡（记录/整理/学习/规划/研究/分析/优化/提升/提高）
    - 固定时间阶段名（准备阶段/学习阶段/阶段1）
    - 关卡名无状态变化
    - 动作无「为什么做」和「做完获得什么」

    生成规则：
    1. 保持 skeleton 的 stage/level/action id 不变，只优化文案。
    2. stage.goal 以「获得证据：」开头；level.goal 以「状态变化：」开头。
    3. action.doneStandard 必须包含「获得证据：」。
    4. todayFirstFlag.why 必须解释因果；afterCompletion 说明做完获得什么。
    5. 今日第一旗 15 分钟内可开始。
    6. 内部按 10 分硬评分自检：证据驱动 +2、无任务词污染 +2、关卡有状态变化 +2、步骤可执行 +2、全链路一致 +2。低于 8 分必须重写，不得输出。

    只返回完整 BlueprintPlanPayload JSON，不要 markdown，不要解释。
    """

    static func fastPlanPrompt(
        input: BlueprintPlanInput,
        skeleton: BlueprintPlanPayload
    ) -> String {
        """
        请基于用户数据精修路线文案，保持结构 id 不变，重点改写 passStandard / doneStandard / steps。
        \(userPrompt(input: input))

        路线骨架 outline（id 不可改）：
        \(compactSkeletonOutline(skeleton))
        """
    }

    static func compactSkeletonOutline(_ plan: BlueprintPlanPayload) -> String {
        var lines: [String] = [
            "territory.name=\(plan.territory.name)",
            "finalGoal=\(plan.territory.finalGoal)",
            "todayFirstFlag action=\(plan.todayFirstFlag.sourceActionId) level=\(plan.todayFirstFlag.sourceLevelId) title=\(plan.todayFirstFlag.title)",
        ]
        for stage in plan.stages {
            lines.append("stage id=\(stage.id) name=\(stage.name) pass=\(stage.passStandard)")
            for level in stage.levels {
                lines.append("  level id=\(level.id) name=\(level.name) pass=\(level.passStandard)")
                for action in level.keyActions {
                    lines.append("    action id=\(action.id) title=\(action.title) done=\(action.doneStandard)")
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    static func strategicAnalysisPrompt(input: BlueprintPlanInput) -> String {
        """
        第一步：只做战略分析，不生成最终蓝图。

        你必须先回答：
        1. 终点到底是什么？
        2. 用户当前位置是什么？
        3. 当前位置到终点的差距是什么？
        4. 最大阻碍是什么，它会如何影响路径？
        5. 从终点倒推，最短可验证路径是什么？

        \(userPrompt(input: input))
        """
    }

    static func routeDraftPrompt(input: BlueprintPlanInput, analysisJSON: String) -> String {
        """
        第二步：基于战略分析生成路线草案。

        要求：
        1. 必须根据战略分析倒推。
        2. 不要为了凑阶段或关卡而填充。
        3. 阶段只保留最短路径必需节点。
        4. 关卡只保留能验证推进的小目标。
        5. 每个关键动作都必须服务于最短路径。

        用户数据：
        \(userPrompt(input: input))

        战略分析 JSON：
        \(analysisJSON)
        """
    }

    static func routeReviewPrompt(input: BlueprintPlanInput, analysisJSON: String, routeDraftJSON: String) -> String {
        """
        第三步：审查路线草案。

        你要问自己：
        1. 这个路线真的从当前位置通向终点吗？
        2. 有没有更短路径？
        3. 有没有为了凑阶段或关卡而加入的内容？
        4. 有没有无法验证的动作或标准？
        5. 如果信息不足，是否已经转成最小验证动作？

        用户数据：
        \(userPrompt(input: input))

        战略分析 JSON：
        \(analysisJSON)

        路线草案 JSON：
        \(routeDraftJSON)
        """
    }

    static func finalPlanPrompt(
        input: BlueprintPlanInput,
        analysisJSON: String,
        routeDraftJSON: String,
        routeReviewJSON: String
    ) -> String {
        """
        第四步：输出最终蓝图。

        你必须综合战略分析、路线草案、路线审查，输出最终 JSON。
        最终 JSON 只包含用户可执行的蓝图，不要输出中间推理字段。
        最终蓝图必须是从终点倒推到当前位置的最短可验证路径。

        用户数据：
        \(userPrompt(input: input))

        战略分析 JSON：
        \(analysisJSON)

        路线草案 JSON：
        \(routeDraftJSON)

        路线审查 JSON：
        \(routeReviewJSON)
        """
    }

    static let strategyAnalysisSchema: [String: Any] = [
        "type": "object",
        "additionalProperties": false,
        "required": [
            "interpretedGoal",
            "currentPosition",
            "gap",
            "mainObstacleDiagnosis",
            "shortestPath",
            "reverseMilestones",
            "uncertainties",
            "planningPrinciples"
        ],
        "properties": [
            "interpretedGoal": string,
            "currentPosition": string,
            "gap": string,
            "mainObstacleDiagnosis": string,
            "shortestPath": string,
            "reverseMilestones": stringArray,
            "uncertainties": stringArray,
            "planningPrinciples": stringArray
        ]
    ]

    static let routeDraftSchema: [String: Any] = [
        "type": "object",
        "additionalProperties": false,
        "required": ["routeLogic", "stages", "todayFirstFlagCandidate"],
        "properties": [
            "routeLogic": string,
            "stages": [
                "type": "array",
                "minItems": 3,
                "maxItems": 5,
                "items": object(
                    required: ["name", "goal", "passStandard", "levels"],
                    properties: [
                        "name": string,
                        "goal": string,
                        "passStandard": string,
                        "levels": [
                            "type": "array",
                            "minItems": 1,
                            "maxItems": 6,
                            "items": object(
                                required: ["name", "goal", "passStandard", "keyActions"],
                                properties: [
                                    "name": string,
                                    "goal": string,
                                    "passStandard": string,
                                    "keyActions": [
                                        "type": "array",
                                        "minItems": 1,
                                        "maxItems": 5,
                                        "items": object(
                                            required: ["title", "doneStandard", "canStartToday"],
                                            properties: [
                                                "title": string,
                                                "doneStandard": string,
                                                "canStartToday": ["type": "boolean"]
                                            ]
                                        )
                                    ]
                                ]
                            )
                        ]
                    ]
                )
            ],
            "todayFirstFlagCandidate": string
        ]
    ]

    static let routeReviewSchema: [String: Any] = [
        "type": "object",
        "additionalProperties": false,
        "required": [
            "isShortestPath",
            "pathCorrectnessScore",
            "executionScore",
            "unnecessaryParts",
            "riskPoints",
            "shorterPathAdjustments",
            "finalInstructions"
        ],
        "properties": [
            "isShortestPath": ["type": "boolean"],
            "pathCorrectnessScore": integer,
            "executionScore": integer,
            "unnecessaryParts": stringArray,
            "riskPoints": stringArray,
            "shorterPathAdjustments": stringArray,
            "finalInstructions": stringArray
        ]
    ]

    static let blueprintPlanSchema: [String: Any] = [
        "type": "object",
        "additionalProperties": false,
        "required": ["territory", "stages", "todayFirstFlag"],
        "properties": [
            "territory": object(
                required: ["name", "finalGoal", "currentPosition", "mainObstacle", "dailyTime", "summary", "currentStageName", "nextStep"],
                properties: [
                    "name": string,
                    "finalGoal": string,
                    "currentPosition": string,
                    "mainObstacle": string,
                    "dailyTime": string,
                    "summary": string,
                    "currentStageName": string,
                    "nextStep": string
                ]
            ),
            "stages": [
                "type": "array",
                "minItems": 3,
                "maxItems": 5,
                "items": object(
                    required: ["id", "name", "goal", "whyImportant", "status", "progress", "passStandard", "levels"],
                    properties: [
                        "id": string,
                        "name": string,
                        "goal": string,
                        "whyImportant": string,
                        "status": string,
                        "progress": integer,
                        "passStandard": string,
                        "levels": [
                            "type": "array",
                            "minItems": 1,
                            "maxItems": 6,
                            "items": object(
                                required: ["id", "name", "goal", "whyImportant", "status", "passStandard", "estimatedDays", "keyActions"],
                                properties: [
                                    "id": string,
                                    "name": string,
                                    "goal": string,
                                    "whyImportant": string,
                                    "status": string,
                                    "passStandard": string,
                                    "estimatedDays": integer,
                                    "keyActions": [
                                        "type": "array",
                                        "minItems": 1,
                                        "maxItems": 5,
                                        "items": keyActionSchema
                                    ]
                                ]
                            )
                        ]
                    ]
                )
            ],
            "todayFirstFlag": object(
                required: ["title", "why", "steps", "estimatedMinutes", "doneStandard", "sourceLevelId", "sourceActionId"],
                properties: [
                    "title": string,
                    "why": string,
                    "steps": stringArray,
                    "estimatedMinutes": integer,
                    "doneStandard": string,
                    "sourceLevelId": string,
                    "sourceActionId": string
                ]
            )
        ]
    ]

    static var keyActionSchema: [String: Any] {
        object(
            required: ["id", "title", "why", "steps", "estimatedMinutes", "doneStandard", "canStartToday"],
            properties: [
                "id": string,
                "title": string,
                "why": string,
                "steps": stringArray,
                "estimatedMinutes": integer,
                "doneStandard": string,
                "canStartToday": ["type": "boolean"]
            ]
        )
    }

    static var string: [String: Any] { ["type": "string"] }
    static var integer: [String: Any] { ["type": "integer"] }
    static var stringArray: [String: Any] {
        ["type": "array", "items": string]
    }

    static func object(required: [String], properties: [String: Any]) -> [String: Any] {
        [
            "type": "object",
            "additionalProperties": false,
            "required": required,
            "properties": properties
        ]
    }
}
