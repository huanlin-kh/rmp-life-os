//
//  TerritoryPlanningStageAIService.swift
//  mylifeos
//
//  新建领地：根据用户选定的终点，拆成 4 个证据阶段。
//

import Foundation

enum TerritoryPlanningStageAIService {
    enum StageAIError: LocalizedError {
        case missingInput
        case missingAPIKey
        case emptyResponse

        var errorDescription: String? {
            switch self {
            case .missingInput:
                return "请先确认路径，再生成路线阶段。"
            case .missingAPIKey:
                return "未配置南坡万中转站 API Key。"
            case .emptyResponse:
                return "AI 没有返回可用阶段。"
            }
        }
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
        struct Stage: Decodable {
            let name: String?
            let subtitle: String?
            let goals: [String]?
            let activities: [String]?
        }

        let stages: [Stage]?
    }

    private static let activityIcons = [
        "sparkles",
        "person.2.fill",
        "doc.text.magnifyingglass",
        "hammer.fill",
        "calendar",
        "checklist",
        "chart.line.uptrend.xyaxis",
        "flag.checkered",
        "checkmark.seal.fill",
        "paintbrush.fill",
        "gearshape.2.fill",
        "magnifyingglass",
    ]

    static func localGoalStages(
        territoryName: String,
        endpoint: String,
        specificGoal: String = ""
    ) -> [TerritoryPlanningPersonalizedStage] {
        let endpointLabel = displayLabel(endpoint, fallback: "终点")
        let verificationGoal = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? endpoint
            : specificGoal
        let evidenceStages = EvidenceBlueprintEngine.toPersonalizedStages(
            territoryName: territoryName,
            endpoint: verificationGoal
        )
        return ensureFourEvidenceStages(evidenceStages, endpointLabel: endpointLabel)
    }

    private static func legacyLocalGoalStages(
        territoryName: String,
        endpoint: String,
        specificGoal: String = ""
    ) -> [TerritoryPlanningPersonalizedStage] {
        let endpointLabel = displayLabel(endpoint, fallback: "终点")
        let goalLabel = displayLabel(specificGoal, fallback: endpointLabel)
        let context = "\(territoryName) \(specificGoal) \(endpoint)".lowercased()
        let domain = resolvedDomain(context: context)
        let planning = isPlanningGoal(specificGoal)

        let rawStages: [RawStage]
        switch domain {
        case .wealth:
            rawStages = planning
                ? wealthPlanningStages(goalLabel: goalLabel, endpointLabel: endpointLabel)
                : wealthExecutionStages(goalLabel: goalLabel, endpointLabel: endpointLabel)
        case .product:
            rawStages = productStages(goalLabel: goalLabel, endpointLabel: endpointLabel, planning: planning)
        case .health:
            rawStages = healthStages(goalLabel: goalLabel, endpointLabel: endpointLabel)
        case .study:
            rawStages = studyStages(goalLabel: goalLabel, endpointLabel: endpointLabel)
        case .career:
            rawStages = careerStages(goalLabel: goalLabel, endpointLabel: endpointLabel)
        case .generic:
            rawStages = genericStages(goalLabel: goalLabel, endpointLabel: endpointLabel, planning: planning)
        }

        return normalizeStages(rawStages)
    }

    private static func ensureFourEvidenceStages(
        _ stages: [TerritoryPlanningPersonalizedStage],
        endpointLabel: String
    ) -> [TerritoryPlanningPersonalizedStage] {
        var result = Array(stages.prefix(4))
        while result.count < 4 {
            let id = result.count + 1
            let name = "目标验证"
            result.append(
                TerritoryPlanningPersonalizedStage(
                    id: id,
                    phaseLabel: "阶段\(id) \(name)",
                    cardTitle: "阶段\(id)：\(name)",
                    subtitle: "获得证据：达成\(endpointLabel)",
                    goals: [
                        "达成\(endpointLabel)",
                        "获得终点证据",
                        "状态从部分验证变成目标成立",
                    ],
                    activities: [
                        TerritoryPlanningActivitySuggestion(icon: activityIcons[(id * 3) % activityIcons.count], text: "发出最后一次验证请求"),
                        TerritoryPlanningActivitySuggestion(icon: activityIcons[(id * 3 + 1) % activityIcons.count], text: "取得终点证据"),
                        TerritoryPlanningActivitySuggestion(icon: activityIcons[(id * 3 + 2) % activityIcons.count], text: "核对证据是否成立"),
                    ]
                )
            )
        }
        return result
    }

    static func generateStagesFast(
        territoryName: String,
        endpoint: String,
        specificGoal: String = "",
        planningContext: String = "",
        timeoutNanoseconds: UInt64 = 8_000_000_000
    ) async -> [TerritoryPlanningPersonalizedStage] {
        let fallback = localGoalStages(
            territoryName: territoryName,
            endpoint: endpoint,
            specificGoal: specificGoal
        )
        guard APIConfig.resolvedAPIKey(for: .blueprint)?.isEmpty == false else {
            return fallback
        }

        return await withTaskGroup(of: [TerritoryPlanningPersonalizedStage]?.self) { group in
            group.addTask {
                try? await generateStages(
                    territoryName: territoryName,
                    endpoint: endpoint,
                    specificGoal: specificGoal,
                    planningContext: planningContext
                )
            }
            group.addTask {
                try? await Task.sleep(nanoseconds: timeoutNanoseconds)
                return nil
            }

            while let result = await group.next() {
                if let stages = result, stages.count >= 4 {
                    group.cancelAll()
                    return stages
                }
                group.cancelAll()
                return fallback
            }

            return fallback
        }
    }

    static func generateStages(
        territoryName: String,
        endpoint: String,
        specificGoal: String = "",
        planningContext: String = ""
    ) async throws -> [TerritoryPlanningPersonalizedStage] {
        let territory = territoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finish = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        let goal = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !finish.isEmpty else { throw StageAIError.missingInput }
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            throw StageAIError.missingAPIKey
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            throw URLError(.badURL)
        }

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                .init(
                    role: "system",
                    content: stageGenerationSystemPrompt
                ),
                .init(
                    role: "user",
                    content: """
                    \(planningContext.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : "前序规划信息：\n\(planningContext)\n\n")
                    领地：\(territory.isEmpty ? "未命名领地" : territory)
                    具体目标：\(goal.isEmpty ? "（未设定）" : goal)
                    终点（完成证明）：\(finish)

                    请按具体目标 + 终点拆成正好 4 个证据阶段。goals 必须是状态变化关卡，activities 必须是可获得证据的最小动作。
                    """
                )
            ],
            response_format: ["type": "json_object"],
            max_tokens: 1100
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 25

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch {
            throw APIConfig.AIHTTPError.transport(underlying: error, provider: .openAI)
        }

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

        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = chat.choices.first?.message.content,
              let jsonData = normalizedJSONText(content).data(using: .utf8),
              let decoded = try? JSONDecoder().decode(StagePayload.self, from: jsonData)
        else {
            throw StageAIError.emptyResponse
        }

        let stages = (decoded.stages ?? [])
            .map(mapStage)
            .filter { !$0.name.isEmpty }
            .filter { !isGenericStageGoal($0, specificGoal: goal, endpoint: finish) }
        guard stages.count >= 4 else { throw StageAIError.emptyResponse }
        return normalizeStages(Array(stages.prefix(4)))
    }

    private static let stageGenerationSystemPrompt = PathStagePlanningAIService.rolePrompt + """

    ---
    # JSON 映射（供系统解析）
    将 stages 映射为：
    {"stages":[{"name":"证据阶段名","subtitle":"获得证据：这一阶段完成后获得什么","goals":["状态变化关卡","…","…"],"activities":["15分钟内可开始的验证动作","获得证据的动作","下一份证据动作"]}]}
    输出 3-5 个阶段。

    禁止输出：学习、准备、研究、整理、规划、优化、分析、提升、提高、继续努力、继续坚持。
    阶段不是时间顺序；关卡不是任务；动作必须换回新证据。
    """

    private enum PlanningDomain {
        case wealth
        case product
        case health
        case study
        case career
        case generic
    }

    private static func resolvedDomain(context: String) -> PlanningDomain {
        if containsAny(context, keywords: ["产品", "mvp", "上架", "应用", "用户", "app", "开发", "上线", "rmp"]) {
            return .product
        }
        if containsAny(context, keywords: ["财富", "财务", "自由", "收入", "赚钱", "资产", "投资", "现金流", "副业", "储蓄", "万", "钱"]) {
            return .wealth
        }
        if containsAny(context, keywords: ["健康", "身材", "减脂", "体重", "运动", "睡眠", "饮食"]) {
            return .health
        }
        if containsAny(context, keywords: ["学习", "考试", "考研", "成绩", "四级", "六级", "英语", "托福", "雅思"]) {
            return .study
        }
        if containsAny(context, keywords: ["职业", "事业", "工作", "岗位", "升职", "跳槽", "面试", "创业"]) {
            return .career
        }
        return .generic
    }

    private static func isPlanningGoal(_ specificGoal: String) -> Bool {
        let text = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !text.isEmpty else { return false }
        return containsAny(text, keywords: ["拆成", "拆解", "梳理", "盘点", "方案", "计划", "明确", "路线图", "路径", "规划"])
    }

    private static func displayLabel(_ raw: String, fallback: String, max: Int = 18) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return fallback }
        if trimmed.count <= max { return trimmed }
        return String(trimmed.prefix(max)).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
    }

    private static func wealthPlanningStages(goalLabel: String, endpointLabel: String) -> [RawStage] {
        [
            RawStage(
                name: "财务摸底",
                subtitle: "摸清收支与资产底数",
                goals: ["记录 30 天收支流水", "列出资产与负债清单", "算出月固定支出总额"],
                activities: ["收支记账", "资产盘点", "支出分类"]
            ),
            RawStage(
                name: "目标拆解",
                subtitle: "把\(goalLabel)落成可核对里程碑",
                goals: ["写出 3 个 90 天里程碑", "每项标定金额与日期", "圈定 2 条增收路径"],
                activities: ["里程碑拆解", "路径对比", "优先级排序"]
            ),
            RawStage(
                name: "路径试跑",
                subtitle: "用最小动作验证增收路径",
                goals: ["选定一条路径开跑", "完成首次小额验证", "记录投入与反馈"],
                activities: ["渠道沟通", "试卖试跑", "结果复盘"]
            ),
            RawStage(
                name: "计划成稿",
                subtitle: "产出可执行的\(endpointLabel)",
                goals: ["整理书面行动计划", "确认首周 3 个行动", "设定里程碑验收标准"],
                activities: ["计划成稿", "行动排期", "标准确认"]
            ),
        ]
    }

    private static func wealthExecutionStages(goalLabel: String, endpointLabel: String) -> [RawStage] {
        [
            RawStage(
                name: "现状盘点",
                subtitle: "算清离\(endpointLabel)还差多少",
                goals: ["记录当前收入与支出", "算出目标金额差额", "列出可用资源与技能"],
                activities: ["收支记录", "差额计算", "资源整理"]
            ),
            RawStage(
                name: "增收验证",
                subtitle: "验证一条能靠近\(goalLabel)的路径",
                goals: ["完成一次试卖或接单", "拿到真实付款或意向", "复盘有效动作"],
                activities: ["客户沟通", "副业试跑", "收益复盘"]
            ),
            RawStage(
                name: "稳定放大",
                subtitle: "把有效收入动作固定下来",
                goals: ["固定每周推进节奏", "扩大有效收入来源", "提升成交或单价"],
                activities: ["流程沉淀", "销售优化", "数据跟踪"]
            ),
            RawStage(
                name: "冲刺验收",
                subtitle: "补齐差距并完成\(endpointLabel)",
                goals: ["集中补齐最后差额", "核对终点达成标准", "沉淀长期维持机制"],
                activities: ["冲刺执行", "目标验收", "复盘迭代"]
            ),
        ]
    }

    private static func productStages(goalLabel: String, endpointLabel: String, planning: Bool) -> [RawStage] {
        if planning {
            return [
                RawStage(name: "方向澄清", subtitle: "弄清\(goalLabel)要验证什么", goals: ["明确目标用户", "梳理核心需求", "完成竞品调研"], activities: ["用户访谈", "市场调研", "需求整理"]),
                RawStage(name: "方案拆解", subtitle: "把目标拆成可开发里程碑", goals: ["输出功能清单", "划定 MVP 范围", "排定开发优先级"], activities: ["功能拆解", "原型草图", "排期规划"]),
                RawStage(name: "最小试跑", subtitle: "用最小版本收集反馈", goals: ["完成可演示版本", "邀请 3 人试用", "记录关键反馈"], activities: ["快速开发", "内测邀请", "反馈收集"]),
                RawStage(name: "计划验收", subtitle: "产出\(endpointLabel)", goals: ["整理书面方案或路线图", "确认首周开发任务", "设定验收标准"], activities: ["文档成稿", "任务排期", "标准确认"]),
            ]
        }
        return [
            RawStage(name: "调研准备", subtitle: "摸清方向为\(goalLabel)打基础", goals: ["明确目标用户", "梳理核心需求", "完成竞品调研"], activities: ["用户访谈", "市场调研", "需求整理"]),
            RawStage(name: "想法验证", subtitle: "验证可行产品方向", goals: ["验证用户需求", "输出产品原型", "获得早期反馈"], activities: ["用户调研", "竞品分析", "原型设计"]),
            RawStage(name: "产品打造", subtitle: "把方向做成可用产品", goals: ["搭建核心功能", "完成内测版本", "修复关键问题"], activities: ["功能开发", "技术实现", "内测迭代"]),
            RawStage(name: "打磨验收", subtitle: "推进到\(endpointLabel)", goals: ["打磨核心体验", "完善上架物料", "准备增长策略"], activities: ["体验优化", "口碑积累", "发布准备"]),
        ]
    }

    private static func healthStages(goalLabel: String, endpointLabel: String) -> [RawStage] {
        [
            RawStage(name: "基线记录", subtitle: "摸清体重睡眠饮食现状", goals: ["记录连续 7 天数据", "确认核心健康指标", "找出最影响状态的习惯"], activities: ["健康记录", "睡眠观察", "饮食回顾"]),
            RawStage(name: "习惯建立", subtitle: "建立最小可坚持动作", goals: ["固定一个运动时段", "完成每周 3 次训练", "减少一个高风险习惯"], activities: ["轻量运动", "习惯打卡", "饮水补给"]),
            RawStage(name: "能力提升", subtitle: "向\(goalLabel)推进", goals: ["增加训练强度", "稳定蛋白摄入", "形成恢复节奏"], activities: ["力量训练", "饮食优化", "恢复管理"]),
            RawStage(name: "维持验收", subtitle: "完成\(endpointLabel)", goals: ["完成月度复盘", "建立波动应对方案", "维持核心指标达标"], activities: ["指标追踪", "节奏调整", "长期维持"]),
        ]
    }

    private static func studyStages(goalLabel: String, endpointLabel: String) -> [RawStage] {
        [
            RawStage(name: "目标拆解", subtitle: "把\(goalLabel)拆成科目差距", goals: ["确认目标分数", "找出薄弱题型", "列出复习优先级"], activities: ["试卷分析", "分数拆解", "计划整理"]),
            RawStage(name: "基础补漏", subtitle: "补齐最影响提分的知识点", goals: ["完成错题归因", "补完核心概念", "建立每日练习量"], activities: ["概念复习", "错题订正", "定时练习"]),
            RawStage(name: "题型突破", subtitle: "针对高频题型提分", goals: ["掌握核心题型", "完成限时训练", "总结解题模板"], activities: ["题型归类", "限时训练", "模板沉淀"]),
            RawStage(name: "模考冲刺", subtitle: "用整卷训练达成\(endpointLabel)", goals: ["完成模拟考试", "复盘失分点", "形成考前节奏"], activities: ["整卷模拟", "成绩复盘", "冲刺安排"]),
        ]
    }

    private static func careerStages(goalLabel: String, endpointLabel: String) -> [RawStage] {
        [
            RawStage(name: "定位澄清", subtitle: "确认\(goalLabel)方向", goals: ["明确目标岗位", "盘点当前能力", "找出能力差距"], activities: ["岗位分析", "能力盘点", "方向选择"]),
            RawStage(name: "能力补强", subtitle: "补齐目标机会核心能力", goals: ["完成作品或案例", "补齐关键技能", "获得一次外部反馈"], activities: ["技能训练", "作品整理", "反馈沟通"]),
            RawStage(name: "机会验证", subtitle: "用投递面试验证竞争力", goals: ["完成定向投递", "进行模拟面试", "复盘机会转化率"], activities: ["机会投递", "面试演练", "转化复盘"]),
            RawStage(name: "跃迁验收", subtitle: "达成\(endpointLabel)", goals: ["拿到目标机会", "完成入场计划", "建立成长节奏"], activities: ["机会承接", "入场计划", "持续成长"]),
        ]
    }

    private static func genericStages(goalLabel: String, endpointLabel: String, planning: Bool) -> [RawStage] {
        if planning {
            return [
                RawStage(name: "现状澄清", subtitle: "弄清与\(endpointLabel)的差距", goals: ["写下当前状态", "找出最大差距", "列出已有资源"], activities: ["现状记录", "差距盘点", "资源整理"]),
                RawStage(name: "方案拆解", subtitle: "把\(goalLabel)拆成里程碑", goals: ["写出 3 个阶段里程碑", "每项标定完成标准", "排定优先级"], activities: ["里程碑拆解", "标准定义", "优先级排序"]),
                RawStage(name: "小步验证", subtitle: "用最小行动验证路线", goals: ["完成一次小实验", "拿到外部反馈", "保留有效做法"], activities: ["小步试验", "反馈收集", "结果复盘"]),
                RawStage(name: "计划成稿", subtitle: "产出\(endpointLabel)", goals: ["整理书面计划", "确认首周行动", "设定验收标准"], activities: ["计划成稿", "行动排期", "标准确认"]),
            ]
        }
        return [
            RawStage(name: "现状澄清", subtitle: "弄清离\(endpointLabel)差多少", goals: ["写下当前状态", "找出最大差距", "确认第一步行动"], activities: ["现状记录", "差距盘点", "资源整理"]),
            RawStage(name: "路径验证", subtitle: "用最小行动验证路线", goals: ["选择一条推进路径", "完成第一次小实验", "记录反馈结果"], activities: ["小步试验", "外部反馈", "结果复盘"]),
            RawStage(name: "稳定推进", subtitle: "向\(goalLabel)持续推进", goals: ["固定每周节奏", "补齐关键能力", "完成阶段成果"], activities: ["能力训练", "节奏推进", "成果沉淀"]),
            RawStage(name: "成果验收", subtitle: "完成\(endpointLabel)", goals: ["完成最终交付", "验证达成标准", "建立后续机制"], activities: ["终点验收", "标准确认", "持续维护"]),
        ]
    }

    private static func isGenericStageGoal(_ stage: RawStage, specificGoal: String, endpoint: String) -> Bool {
        let name = stage.name.lowercased()
        let subtitle = stage.subtitle.lowercased()
        let goalsText = stage.goals.joined(separator: " ").lowercased()
        let stalePhrases = ["写下现有收入", "算出目标差额", "选出增收入口", "现金流盘点阶段", "财务自由稳态阶段"]
        if stalePhrases.contains(where: { goalsText.contains($0) || name.contains($0) }) { return true }

        let goal = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let finish = endpoint.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !goal.isEmpty, name == goal || subtitle == goal { return true }
        if !finish.isEmpty, name == finish { return true }
        return false
    }

    private struct RawStage {
        let name: String
        let subtitle: String
        let goals: [String]
        let activities: [String]
    }

    private static func mapStage(_ raw: StagePayload.Stage) -> RawStage {
        RawStage(
            name: cleanText(raw.name ?? "", maxLength: 12),
            subtitle: cleanText(raw.subtitle ?? "", maxLength: 28),
            goals: (raw.goals ?? []).map { cleanText($0, maxLength: 20) }.filter { !$0.isEmpty },
            activities: (raw.activities ?? []).map { cleanText($0, maxLength: 14) }.filter { !$0.isEmpty }
        )
    }

    private static func normalizeStages(_ items: [RawStage]) -> [TerritoryPlanningPersonalizedStage] {
        items.enumerated().map { index, item in
            let id = index + 1
            let name = item.name.ifEmpty("阶段\(id)")
            let subtitle = item.subtitle.ifEmpty("朝终点再进一步")
            let goals = paddedGoals(item.goals)
            let activities = paddedActivities(item.activities, stageIndex: index)
            return TerritoryPlanningPersonalizedStage(
                id: id,
                phaseLabel: "阶段\(id) \(name)",
                cardTitle: "阶段\(id)：\(name)",
                subtitle: subtitle,
                goals: goals,
                activities: activities
            )
        }
    }

    private static func paddedGoals(_ goals: [String]) -> [String] {
        var result = Array(goals.prefix(3))
        while result.count < 3 {
            result.append(result.count == 0 ? "弄清这一步要做什么" : "完成一个小成果")
        }
        return result
    }

    private static func paddedActivities(
        _ activities: [String],
        stageIndex: Int
    ) -> [TerritoryPlanningActivitySuggestion] {
        let texts = Array(activities.prefix(3))
        return (0 ..< 3).map { offset in
            let text = texts.indices.contains(offset)
                ? texts[offset]
                : (offset == 0 ? "小步推进" : "记录进展")
            let icon = activityIcons[(stageIndex * 3 + offset) % activityIcons.count]
            return TerritoryPlanningActivitySuggestion(icon: icon, text: text)
        }
    }

    private static func normalizedJSONText(_ raw: String) -> String {
        var text = raw
            .replacingOccurrences(of: "```json", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start <= end {
            text = String(text[start ... end])
        }
        return text
    }

    private static func cleanText(_ raw: String, maxLength: Int) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefixes = ["阶段", "第", "目标：", "活动："]
        for prefix in prefixes where text.hasPrefix(prefix) {
            text.removeFirst(prefix.count)
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if text.count > maxLength {
            text = String(text.prefix(maxLength)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    private static func containsAny(_ text: String, keywords: [String]) -> Bool {
        keywords.contains { text.localizedCaseInsensitiveContains($0) }
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }
}
