//
//  PathStagePlanningAIService.swift
//  mylifeos
//
//  蓝图 · AI 阶段规划师：根据验证目标规划从当前位置到验证成功的阶段路径。
//

import Foundation

enum PathStagePlanningAIService {
    enum AccuracyChoice: String, Equatable {
        case correct = "A"
        case tweak = "B"
        case wrong = "C"
    }

    struct PlannedStage: Equatable {
        let name: String
        let purpose: String
        let completionFlag: String
    }

    struct Result: Equatable {
        let stages: [PlannedStage]
        let whyReasons: [String]
        let accuracyPrompt: String
        let needsFollowUp: Bool
        let followUpQuestion: String
        let canProceed: Bool
    }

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

    private struct StagePayload: Decodable {
        let name: String?
        let purpose: String?
        let completionFlag: String?
        let completion_flag: String?
    }

    private struct GenerationPayload: Decodable {
        let stages: [StagePayload]?
        let whyReasons: [String]?
        let why_reasons: [String]?
        let accuracyPrompt: String?
        let accuracy_prompt: String?
        let needsFollowUp: Bool?
        let needs_follow_up: Bool?
        let followUpQuestion: String?
        let follow_up_question: String?
        let canProceed: Bool?
        let can_proceed: Bool?
    }

    static let rolePrompt = """
    # Role
    你是 RMP Life OS 的 AI阶段规划师。
    你的任务不是生成完整蓝图。
    不是生成每日任务。
    不是生成行动步骤。
    你的任务只有一个：
    根据用户的验证目标，
    规划从当前位置到验证成功需要经过的阶段。

    ---
    # 已知输入
    【北极星结果】
    【当前主线】
    【验证目标】
    【当前位置】
    （以上由用户消息提供，须全部纳入规划判断）

    ---
    # 核心定义
    路径规划 = 阶段规划。
    阶段 = 从现在到验证目标之间必须经历的关键过程。
    例如：
    当前主线：完成RMP MVP验证
    验证目标：10位真实用户完成体验并反馈
    阶段规划：
    阶段1：跑通核心闭环
    阶段2：提升AI输出准确率
    阶段3：完成内测版本
    阶段4：收集真实用户反馈

    ---
    # 输出规则
    只输出 3-5 个阶段。
    每个阶段包含：
    1. 阶段名称
    2. 阶段目的
    3. 阶段完成标志
    不要输出具体步骤。
    不要输出每日计划。
    不要输出第一旗。
    不要输出详细任务。

    ---
    # 判断原则
    阶段必须满足：
    1. 顺序合理
    2. 能逐步接近验证目标
    3. 每阶段有明确完成标志
    4. 不能太细
    5. 不能太空泛

    ---
    # 输出格式（语义）
    【AI推荐阶段路径】
    阶段1：
    名称：
    目的：
    完成标志：
    …
    【为什么这样排序】
    最多 3 条。
    【准确度确认】
    A. 完全正确，进入当前位置判断
    B. 基本正确，需要微调
    C. 不正确，重新规划

    ---
    # 禁止
    不要生成关卡。
    不要生成步骤。
    不要生成每日任务。
    不要生成蓝图。
    不要生成第一旗。
    路径规划只负责：阶段。

    ---
    # 关键约束
    阶段规划必须从用户当前位置开始，不要重复已经完成的阶段。
    若【当前位置】表明用户已完成某阶段对应的成果，该阶段不得出现在输出中；第一阶段应对应当前位置之后的下一步。

    只返回 JSON，不要 markdown。字段：
    {
      "stages": [
        {"name": "阶段名称", "purpose": "阶段目的", "completion_flag": "阶段完成标志"}
      ],
      "why_reasons": ["排序理由1", "排序理由2"],
      "accuracy_prompt": "【准确度确认】请选择：\\nA. 完全正确，进入当前位置判断\\nB. 基本正确，需要微调\\nC. 不正确，重新规划",
      "needs_follow_up": false,
      "follow_up_question": "",
      "can_proceed": false
    }
    stages 数量必须为 3-5。
    """

    private static let accuracyFollowUpPrompt = """
    你是 RMP Life OS 的 AI阶段规划师。
    用户已对阶段路径做出准确度选择。根据选择继续对话，仍只输出阶段规划，不生成计划/步骤/蓝图/第一旗。

    如果用户选择 B（基本正确，需要微调）：
    询问：你想调整哪一部分？
    - 阶段顺序
    - 阶段数量
    - 阶段名称
    - 完成标志

    如果用户选择 C（不正确，重新规划）：
    询问：你认为必须先经历哪个阶段？

    如果用户已补充微调意见：
    输出更新后的 3-5 个阶段，并再次给出准确度确认。

    只返回 JSON，字段同首次生成。
    """

    // MARK: - Public

    static func generate(
        northStar: String,
        mainLine: String,
        verificationGoal: String,
        currentPosition: String = "",
        supplement: String = "",
        territoryName: String = ""
    ) async -> Result {
        let star = northStar.trimmingCharacters(in: .whitespacesAndNewlines)
        let line = mainLine.trimmingCharacters(in: .whitespacesAndNewlines)
        let goal = verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let position = currentPosition.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !line.isEmpty, !goal.isEmpty else {
            return localResult(
                northStar: star,
                mainLine: line,
                verificationGoal: goal,
                currentPosition: position,
                territoryName: territoryName
            )
        }

        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else {
            return localResult(
                northStar: star,
                mainLine: line,
                verificationGoal: goal,
                currentPosition: position,
                territoryName: territoryName
            )
        }

        let userBlob = userInputBlock(
            northStar: star,
            mainLine: line,
            verificationGoal: goal,
            currentPosition: position,
            supplement: supplement,
            territoryName: territoryName
        )

        if let payload: GenerationPayload = await requestJSON(
            url: url,
            apiKey: apiKey,
            system: rolePrompt,
            user: userBlob,
            maxTokens: 900
        ) {
            let parsed = normalize(
                payload,
                northStar: star,
                mainLine: line,
                verificationGoal: goal,
                currentPosition: position,
                territoryName: territoryName
            )
            if parsed.stages.count >= 3 {
                return parsed
            }
        }

        return localResult(
            northStar: star,
            mainLine: line,
            verificationGoal: goal,
            currentPosition: position,
            territoryName: territoryName
        )
    }

    static func handleAccuracyChoice(
        choice: AccuracyChoice,
        northStar: String,
        mainLine: String,
        verificationGoal: String,
        currentPosition: String = "",
        supplement: String = "",
        current: Result,
        userReply: String = "",
        territoryName: String = ""
    ) async -> Result {
        switch choice {
        case .correct:
            return Result(
                stages: current.stages,
                whyReasons: current.whyReasons,
                accuracyPrompt: current.accuracyPrompt,
                needsFollowUp: false,
                followUpQuestion: "",
                canProceed: true
            )
        case .tweak:
            if userReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return Result(
                    stages: current.stages,
                    whyReasons: current.whyReasons,
                    accuracyPrompt: current.accuracyPrompt,
                    needsFollowUp: true,
                    followUpQuestion: """
                    你想调整哪一部分？
                    - 阶段顺序
                    - 阶段数量
                    - 阶段名称
                    - 完成标志
                    """,
                    canProceed: false
                )
            }
        case .wrong:
            if userReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return Result(
                    stages: current.stages,
                    whyReasons: current.whyReasons,
                    accuracyPrompt: current.accuracyPrompt,
                    needsFollowUp: true,
                    followUpQuestion: "你认为必须先经历哪个阶段？",
                    canProceed: false
                )
            }
        }

        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else {
            return localResult(
                northStar: northStar,
                mainLine: mainLine,
                verificationGoal: verificationGoal,
                currentPosition: currentPosition,
                territoryName: territoryName
            )
        }

        let userBlob = """
        \(userInputBlock(
            northStar: northStar,
            mainLine: mainLine,
            verificationGoal: verificationGoal,
            currentPosition: currentPosition,
            supplement: supplement,
            territoryName: territoryName
        ))

        当前阶段路径：
        \(formattedStageList(current.stages))

        用户准确度选择：\(choice.rawValue)
        用户补充：\(userReply.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("（无）"))
        """

        if let payload: GenerationPayload = await requestJSON(
            url: url,
            apiKey: apiKey,
            system: accuracyFollowUpPrompt,
            user: userBlob,
            maxTokens: 900
        ) {
            return normalize(
                payload,
                northStar: northStar,
                mainLine: mainLine,
                verificationGoal: verificationGoal,
                currentPosition: currentPosition,
                territoryName: territoryName
            )
        }

        return localResult(
            northStar: northStar,
            mainLine: mainLine,
            verificationGoal: verificationGoal,
            currentPosition: currentPosition,
            territoryName: territoryName
        )
    }

    static func mapToPersonalizedStages(_ stages: [PlannedStage]) -> [TerritoryPlanningPersonalizedStage] {
        stages.enumerated().map { index, stage in
            let id = index + 1
            let name = stage.name.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("阶段\(id)")
            let purpose = stage.purpose.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("朝验证目标再进一步")
            let flag = stage.completionFlag.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("完成本阶段验收")
            return TerritoryPlanningPersonalizedStage(
                id: id,
                phaseLabel: "阶段\(id) \(name)",
                cardTitle: "阶段\(id)：\(name)",
                subtitle: purpose,
                goals: [flag, "达成阶段验收标准", "为下一阶段做好准备"],
                activities: [
                    .init(icon: "flag.fill", text: "阶段推进"),
                    .init(icon: "checkmark.seal.fill", text: "完成标志验收"),
                    .init(icon: "arrow.right", text: "进入下一阶段"),
                ]
            )
        }
    }

    static func formattedDisplay(_ result: Result) -> String {
        var lines: [String] = []
        lines.append("【AI推荐阶段路径】")
        for (index, stage) in result.stages.enumerated() {
            lines.append("阶段\(index + 1)：")
            lines.append("名称：\(stage.name)")
            lines.append("目的：\(stage.purpose)")
            lines.append("完成标志：\(stage.completionFlag)")
            if index < result.stages.count - 1 { lines.append("") }
        }
        if !result.whyReasons.isEmpty {
            lines.append("")
            lines.append("【为什么这样排序】")
            lines.append(contentsOf: result.whyReasons.prefix(3))
        }
        lines.append("")
        lines.append(result.accuracyPrompt)
        if result.needsFollowUp, !result.followUpQuestion.isEmpty {
            lines.append("")
            lines.append(result.followUpQuestion)
        }
        return lines.joined(separator: "\n")
    }

    static func pathSummary(from stages: [PlannedStage]) -> String {
        stages.map(\.name).joined(separator: " → ")
    }

    static func pathSuggestions(from stages: [PlannedStage]) -> [String] {
        stages.map { stage in
            let name = stage.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let flag = stage.completionFlag.trimmingCharacters(in: .whitespacesAndNewlines)
            return flag.isEmpty ? name : "\(name)：\(flag)"
        }
    }

    // MARK: - Local

    /// 本地兜底：根据当前位置跳过已完成阶段，保证第一阶段对应当前位置之后的下一步。
    private static func stagesFilteredFromCurrentPosition(
        _ stages: [PlannedStage],
        currentPosition: String
    ) -> [PlannedStage] {
        let position = currentPosition.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !position.isEmpty, stages.count > 1 else { return stages }

        let lower = position.lowercased()
        var skipCount = 0

        if let stageMatch = lower.range(of: #"阶段\s*(\d+)"#, options: .regularExpression) {
            let digits = String(lower[stageMatch]).filter(\.isNumber)
            if let n = Int(digits), n > 1 {
                skipCount = max(skipCount, n - 1)
            }
        }

        let phaseSkipRules: [(keywords: [String], skip: Int)] = [
            (["优化期", "收到反馈", "迭代完成", "已修改"], 3),
            (["验证期", "用户试用", "真实用户", "内测用户", "已试用"], 2),
            (["半成品期", "完整 ui", "完整ui", "可演示", "界面完成"], 2),
            (["起步期", "开发中", "已开始做", "搭建中", "写代码"], 1),
            (["准备期", "已有方案", "已有计划", "路线图"], 1),
            (["习惯期", "已固定", "连续记录"], 1),
            (["改善期", "指标变化", "可测量变化"], 2),
        ]

        for rule in phaseSkipRules {
            if rule.keywords.contains(where: { lower.contains($0.lowercased()) }) {
                skipCount = max(skipCount, rule.skip)
            }
        }

        for (index, stage) in stages.enumerated() {
            let blob = (stage.name + stage.purpose + stage.completionFlag).lowercased()
            if lower.contains(stage.name.lowercased()) || blob.split(separator: " ").contains(where: { lower.contains(String($0)) && $0.count >= 2 }) {
                skipCount = max(skipCount, index + 1)
            }
        }

        skipCount = min(skipCount, max(stages.count - 1, 0))
        let trimmed = Array(stages.dropFirst(skipCount))
        return trimmed.count >= 3 ? trimmed : stages
    }

    static func localResult(
        northStar: String,
        mainLine: String,
        verificationGoal: String,
        currentPosition: String = "",
        territoryName: String = ""
    ) -> Result {
        let corpus = (mainLine + verificationGoal + northStar + territoryName).lowercased()
        let stages: [PlannedStage]

        if corpus.contains("rmp") || corpus.contains("mvp") || corpus.contains("产品") || corpus.contains("app") {
            stages = [
                .init(name: "跑通核心闭环", purpose: "让主线最小流程可用", completionFlag: "核心流程可完整跑通一次"),
                .init(name: "提升AI输出准确率", purpose: "减少关键场景下的错误输出", completionFlag: "核心场景准确率达标并有记录"),
                .init(name: "完成内测版本", purpose: "形成可给真实用户试用的版本", completionFlag: "内测版可交付给目标用户"),
                .init(name: "收集真实用户反馈", purpose: "验证主线是否值得继续", completionFlag: verificationGoal.ifEmpty("10 位真实用户完成体验并反馈")),
            ]
        } else if corpus.contains("英语") || corpus.contains("口语") || corpus.contains("语言") {
            stages = [
                .init(name: "恢复基础表达", purpose: "重建可开口的基础能力", completionFlag: "完成 10 次核心句型练习"),
                .init(name: "提升连贯表达", purpose: "能连续表达 5 分钟以上", completionFlag: "完成 5 分钟连贯表达录音"),
                .init(name: "真实场景验证", purpose: "在真实交流中验证效果", completionFlag: verificationGoal.ifEmpty("完成一次 10 分钟英文表达并被听懂")),
            ]
        } else if corpus.contains("减") || corpus.contains("健身") || corpus.contains("健康") || corpus.contains("运动") {
            stages = [
                .init(name: "建立基线记录", purpose: "摸清当前身体状态", completionFlag: "连续 7 天记录核心指标"),
                .init(name: "稳定最小习惯", purpose: "建立可持续的运动节奏", completionFlag: "连续 3 周完成每周 3 次训练"),
                .init(name: "冲刺验证", purpose: "用结果验证主线有效", completionFlag: verificationGoal.ifEmpty("达成验证目标中的量化标准")),
            ]
        } else {
            stages = [
                .init(name: "澄清现状", purpose: "弄清离验证目标还差什么", completionFlag: "写下当前状态与最大差距"),
                .init(name: "最小验证", purpose: "用最小动作验证方向", completionFlag: "完成第一次可核对的小实验"),
                .init(name: "稳定推进", purpose: "把有效动作固定下来", completionFlag: "形成可重复的阶段成果"),
                .init(name: "验证验收", purpose: "确认主线是否被验证", completionFlag: verificationGoal.ifEmpty("达到验证目标标准")),
            ]
        }

        let filteredStages = stagesFilteredFromCurrentPosition(
            stages,
            currentPosition: currentPosition
        )

        return Result(
            stages: Array(filteredStages.prefix(5)),
            whyReasons: [
                "从当前位置出发，逐步靠近验证目标",
                "每阶段都有可核对的完成标志",
                "避免过细的任务拆解，保留阶段级判断",
            ],
            accuracyPrompt: """
            【准确度确认】
            请选择：
            A. 完全正确，进入当前位置判断
            B. 基本正确，需要微调
            C. 不正确，重新规划
            """,
            needsFollowUp: mainLine.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            followUpQuestion: mainLine.isEmpty ? "请先确认当前主线与验证目标。" : "",
            canProceed: false
        )
    }

    // MARK: - Private

    private static func userInputBlock(
        northStar: String,
        mainLine: String,
        verificationGoal: String,
        currentPosition: String,
        supplement: String,
        territoryName: String
    ) -> String {
        var lines = [
            "【北极星结果】",
            northStar.ifEmpty("（未提供）"),
            "【当前主线】",
            mainLine.ifEmpty("（未提供）"),
            "【验证目标】",
            verificationGoal.ifEmpty("（未提供）"),
            "【当前位置】",
            currentPosition.ifEmpty("尚未判断（规划时须从当前位置出发，不要重复已完成阶段）"),
        ]
        if !territoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("【领地】")
            lines.append(territoryName)
        }
        if !supplement.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("【补充信息】")
            lines.append(supplement)
        }
        lines.append("")
        lines.append("请输出阶段路径规划 JSON。")
        return lines.joined(separator: "\n")
    }

    private static func formattedStageList(_ stages: [PlannedStage]) -> String {
        stages.enumerated().map { index, stage in
            """
            阶段\(index + 1)：
            名称：\(stage.name)
            目的：\(stage.purpose)
            完成标志：\(stage.completionFlag)
            """
        }.joined(separator: "\n")
    }

    private static func normalize(
        _ payload: GenerationPayload,
        northStar: String,
        mainLine: String,
        verificationGoal: String,
        currentPosition: String,
        territoryName: String
    ) -> Result {
        let mappedStages = (payload.stages ?? []).compactMap { raw -> PlannedStage? in
            let name = clean(raw.name ?? "", max: 16)
            let purpose = clean(raw.purpose ?? "", max: 40)
            let flag = clean(raw.completion_flag ?? raw.completionFlag ?? "", max: 48)
            guard !name.isEmpty else { return nil }
            return PlannedStage(
                name: name,
                purpose: purpose.ifEmpty("推进验证目标"),
                completionFlag: flag.ifEmpty("完成本阶段验收")
            )
        }

        let stages: [PlannedStage]
        if mappedStages.count >= 3 {
            stages = stagesFilteredFromCurrentPosition(
                Array(mappedStages.prefix(5)),
                currentPosition: currentPosition
            )
        } else {
            stages = localResult(
                northStar: northStar,
                mainLine: mainLine,
                verificationGoal: verificationGoal,
                currentPosition: currentPosition,
                territoryName: territoryName
            ).stages
        }

        let why = (payload.why_reasons ?? payload.whyReasons ?? [])
            .map { clean($0, max: 80) }
            .filter { !$0.isEmpty }

        let accuracy = clean(payload.accuracy_prompt ?? payload.accuracyPrompt ?? "", max: 200)
        let followUp = clean(payload.follow_up_question ?? payload.followUpQuestion ?? "", max: 160)
        let needsFollowUp = payload.needs_follow_up ?? payload.needsFollowUp ?? false

        return Result(
            stages: stages,
            whyReasons: why.isEmpty
                ? ["阶段顺序由易到难，逐步靠近验证目标", "每阶段都有明确完成标志"]
                : Array(why.prefix(3)),
            accuracyPrompt: accuracy.ifEmpty("""
            【准确度确认】
            请选择：
            A. 完全正确，进入当前位置判断
            B. 基本正确，需要微调
            C. 不正确，重新规划
            """),
            needsFollowUp: needsFollowUp,
            followUpQuestion: followUp,
            canProceed: payload.can_proceed ?? payload.canProceed ?? false
        )
    }

    private static func requestJSON(
        url: URL,
        apiKey: String,
        system: String,
        user: String,
        maxTokens: Int
    ) async -> GenerationPayload? {
        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                .init(role: "system", content: system),
                .init(role: "user", content: user),
            ],
            response_format: ["type": "json_object"],
            max_tokens: maxTokens
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(payload)
        request.timeoutInterval = 20

        guard let (data, response) = try? await APIConfig.aiURLSession.data(for: request),
              let http = response as? HTTPURLResponse,
              (200 ..< 300).contains(http.statusCode),
              let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
              let jsonData = normalizedJSONText(content).data(using: .utf8),
              let decoded = try? JSONDecoder().decode(GenerationPayload.self, from: jsonData)
        else { return nil }

        return decoded
    }

    private static func normalizedJSONText(_ raw: String) -> String {
        var text = raw
            .replacingOccurrences(of: "```json", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}") {
            text = String(text[start ... end])
        }
        return text
    }

    private static func clean(_ text: String, max: Int) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > max else { return trimmed }
        return String(trimmed.prefix(max))
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : self
    }
}
