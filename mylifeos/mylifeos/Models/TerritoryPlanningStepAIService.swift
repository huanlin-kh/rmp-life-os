//
//  TerritoryPlanningStepAIService.swift
//  mylifeos
//
//  七步规划联合 AI：各步基于前序上下文生成建议（3 具体目标 / 4 路径 / 7 障碍）
//

import Foundation

enum TerritoryPlanningStepAIService {
    struct ObstacleRecommendation: Equatable {
        let recommendedId: String
        let title: String
        let reason: String
    }

    struct ActionResourcesRecommendation: Equatable {
        let dailyTimeOptionId: String
        let weeklyDaysOptionId: String
        let budgetOptionId: String
        let helpOptionId: String
        let assetsOptionId: String
        let assetsNote: String
        let deadlineNote: String
        let summary: String
    }

    /// 目标确认教练结构化结果（保守 / 标准 / 激进 + 推荐选择）
    struct GoalConfirmationResult: Equatable {
        let aiUnderstanding: String
        let currentProblems: [String]
        let conservativeGoal: String
        let standardGoal: String
        let aggressiveGoal: String
        let recommendedChoice: String
        let recommendedReason: String
        let finalConfirmedGoal: String
        let needsFollowUp: Bool
        let followUpQuestion: String

        var goalCandidates: [String] {
            [conservativeGoal, standardGoal, aggressiveGoal]
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }

        var primaryRecommendation: String {
            let final = finalConfirmedGoal.trimmingCharacters(in: .whitespacesAndNewlines)
            if !final.isEmpty { return final }
            let choice = recommendedChoice.lowercased()
            if choice.contains("conservative") || choice.contains("保守") {
                return conservativeGoal
            }
            if choice.contains("aggressive") || choice.contains("激进") {
                return aggressiveGoal
            }
            return standardGoal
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

    // MARK: Step 3 · 具体目标确认官

    private static let goalConfirmationCoachSystem = """
    你是 RMP Life OS 具体目标确认官。
    你的任务：根据用户已经确认的结果，帮助用户找到未来 90 天最值得优先验证的具体目标。

    核心原则：结果 ≠ 具体目标。
    例如：结果「靠 RMP 获得收入」→ 具体目标「完成 RMP MVP」；
    结果「身体健康」→ 具体目标「连续运动 90 天」；
    结果「找到对象」→ 具体目标「认识 20 位异性」。

    不要制定计划。不要讨论人生意义。不要讨论终点。不要讨论长期规划。不要生成蓝图。
    只确定未来 90 天最值得验证的具体目标。

    生成 3 个候选具体目标，并根据：资源匹配度、启动成本、验证速度、成功概率、长期价值进行内部评分。
    只推荐 1 个，给出 2 个备选。

    每个候选必须是可验证的具体目标：含动作动词或明确数字，8-28 字为宜。
    禁止抽象词（财富自由、变优秀、成功）或套模板（把 X 拆成 90 天可验证目标）。

    只返回 JSON，不要 markdown。字段：
    {
      "needs_follow_up": false,
      "follow_up_question": "",
      "ai_understanding": "一句话总结用户真正想实现的结果",
      "recommended_goal": "【推荐具体目标】一句话",
      "why_reasons": ["推荐理由1", "推荐理由2"],
      "alternative_goals": ["备选目标1", "备选目标2"],
      "conservative_goal": "候选1（偏稳妥）",
      "standard_goal": "候选2（推荐，与 recommended_goal 一致）",
      "aggressive_goal": "候选3（偏进取）",
      "recommended_choice": "standard",
      "recommended_reason": "综合评分最高的推荐理由",
      "final_confirmed_goal": "与 recommended_goal 一致",
      "next_step_hint": "接下来判断当前位置，基于已有证据定位你离验证目标还有多远。"
    }

    needs_follow_up=true 时：follow_up_question 必填，目标字段可留空。
    needs_follow_up=false 时：recommended_goal、why_reasons（最多3条）、alternative_goals（2条）、三个候选与 final_confirmed_goal 必填。
    """

    static func confirmGoal(
        territoryName: String,
        userInput: String,
        planningContext: String = "",
        conversationHistory: [ExpeditionChatMessage] = []
    ) async -> GoalConfirmationResult {
        let territory = territoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        let input = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else {
            return localGoalConfirmation(vagueWish: input, territory: territory)
        }

        var userBlob = ""
        if !planningContext.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            userBlob += "前序信息：\n\(planningContext)\n\n"
        }
        userBlob += """
        领地：\(territory.isEmpty ? "未命名领地" : territory)
        用户描述：\(input)
        """
        if !conversationHistory.isEmpty {
            let transcript = conversationHistory
                .map { "\($0.role == "user" ? "用户" : "教练")：\($0.content)" }
                .joined(separator: "\n")
            userBlob += "\n\n对话记录：\n\(transcript)"
        }

        if let payload: GoalConfirmationPayload = await requestJSON(
            system: goalConfirmationCoachSystem,
            user: userBlob,
            maxTokens: 900
        ) {
            let parsed = normalizeGoalConfirmation(payload, vagueWish: input, territory: territory)
            if parsed.needsFollowUp || parsed.goalCandidates.count >= 2 {
                return parsed
            }
        }
        return localGoalConfirmation(vagueWish: input, territory: territory)
    }

    static func suggestSpecificGoals(
        planningContext: String,
        territoryName: String,
        vagueWish: String
    ) async -> [String] {
        let result = await confirmGoal(
            territoryName: territoryName,
            userInput: vagueWish,
            planningContext: planningContext
        )
        guard !result.needsFollowUp else {
            return localSpecificGoalCandidates(vagueWish: vagueWish, territory: territoryName)
        }
        let goals = result.goalCandidates.filter { !isGenericMetaGoal($0, vagueWish: vagueWish) }
        if goals.count >= 3 {
            return Array(goals.prefix(3))
        }
        return padSpecificGoalCandidates(goals, vagueWish: vagueWish, territory: territoryName, targetCount: 3)
    }

    /// 验证目标设计师完整结果（供 UI 展示 AI 首推与理由）
    static func suggestGoalConfirmation(
        planningContext: String,
        territoryName: String,
        vagueWish: String,
        northStar: String = "",
        supplement: String = "",
        resultCategory: String = ""
    ) async -> GoalConfirmationResult {
        let mainLine = vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if !mainLine.isEmpty {
            let verification = await VerificationGoalAIService.generate(
                northStar: northStar,
                mainLine: mainLine,
                supplement: supplement,
                territoryName: territoryName,
                resultCategory: resultCategory
            )
            return goalConfirmation(from: verification, mainLine: mainLine, northStar: northStar)
        }
        return await confirmGoal(
            territoryName: territoryName,
            userInput: vagueWish,
            planningContext: planningContext
        )
    }

    private static func goalConfirmation(
        from verification: VerificationGoalAIService.Result,
        mainLine: String,
        northStar: String
    ) -> GoalConfirmationResult {
        let understanding = [
            northStar.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : "北极星：\(northStar)",
            "当前主线：\(mainLine)",
        ]
        .compactMap { $0 }
        .joined(separator: "；")

        return GoalConfirmationResult(
            aiUnderstanding: understanding,
            currentProblems: [],
            conservativeGoal: verification.conservativeGoal,
            standardGoal: verification.standardGoal,
            aggressiveGoal: verification.aggressiveGoal,
            recommendedChoice: "standard",
            recommendedReason: verification.whyReasons.prefix(3).joined(separator: "；"),
            finalConfirmedGoal: verification.recommendedGoal,
            needsFollowUp: verification.needsFollowUp,
            followUpQuestion: verification.followUpQuestion.ifEmpty(verification.accuracyPrompt)
        )
    }

    static func localGoalConfirmation(vagueWish: String, territory: String = "") -> GoalConfirmationResult {
        let wish = vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
        let vague = isVagueWish(wish)
        let candidates = localSpecificGoalCandidates(vagueWish: wish, territory: territory)
        let conservative = candidates.indices.contains(0) ? candidates[0] : ""
        let standard = candidates.indices.contains(1) ? candidates[1] : conservative
        let aggressive = candidates.indices.contains(2) ? candidates[2] : standard

        let understanding = wish.isEmpty
            ? "尚未说明想实现什么。"
            : "你想在「\(territory.isEmpty ? "当前领地" : territory)」方向上实现：\(wish)。"

        let problems: [String] = vague
            ? ["不可验证", "缺少截止时间", "没有明确的结果标准"]
            : []

        let finalGoal = vague
            ? ""
            : "我要在 90 天内实现\(standard)，达到可核对验收标准。"

        return GoalConfirmationResult(
            aiUnderstanding: understanding,
            currentProblems: problems,
            conservativeGoal: conservative,
            standardGoal: standard,
            aggressiveGoal: aggressive,
            recommendedChoice: "standard",
            recommendedReason: "挑战适中，适合作为第一个可执行目标",
            finalConfirmedGoal: finalGoal,
            needsFollowUp: vague,
            followUpQuestion: vague
                ? "你希望在什么时间点，用什么标准来验收？例如：90 天内减重 5kg，或 6 月底前收到第一笔副业收入。"
                : ""
        )
    }

    private static func isVagueWish(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        if trimmed.count <= 6 { return true }

        let vaguePatterns = [
            "想赚钱", "赚钱", "变优秀", "想成功", "成功", "减肥", "想减肥",
            "自媒体", "做自媒体", "开发app", "开发 app", "想做", "想提升",
            "财富自由", "财务自由", "变健康", "找对象", "创业",
        ]
        if vaguePatterns.contains(where: { trimmed.localizedCaseInsensitiveContains($0) }) {
            let hasDeadline = trimmed.rangeOfCharacter(from: .decimalDigits) != nil
                || trimmed.contains("天") || trimmed.contains("月") || trimmed.contains("年")
            let hasMetric = ["kg", "斤", "万", "元", "人", "次", "完成", "达到", "获得", "做出"].contains {
                trimmed.localizedCaseInsensitiveContains($0)
            }
            return !(hasDeadline && hasMetric)
        }
        return false
    }

    private static func normalizeGoalConfirmation(
        _ payload: GoalConfirmationPayload,
        vagueWish: String,
        territory: String
    ) -> GoalConfirmationResult {
        let needsFollowUp = payload.needs_follow_up ?? payload.needsFollowUp ?? false
        let followUp = clean(payload.follow_up_question ?? payload.followUpQuestion ?? "", max: 160)

        var conservative = clean(payload.conservative_goal ?? payload.conservativeGoal ?? "", max: 48)
        var standard = clean(payload.standard_goal ?? payload.standardGoal ?? "", max: 48)
        var aggressive = clean(payload.aggressive_goal ?? payload.aggressiveGoal ?? "", max: 48)
        let recommended = clean(payload.recommended_goal ?? payload.recommendedGoal ?? "", max: 48)

        let alternatives = (payload.alternative_goals ?? payload.alternativeGoals ?? [])
            .map { clean($0, max: 48) }
            .filter { !$0.isEmpty }
        if !recommended.isEmpty { standard = recommended }
        if conservative.isEmpty, let first = alternatives.first { conservative = first }
        if aggressive.isEmpty, alternatives.count > 1 { aggressive = alternatives[1] }

        for goal in [conservative, standard, aggressive] {
            if isGenericMetaGoal(goal, vagueWish: vagueWish) {
                conservative = ""
                standard = ""
                aggressive = ""
                break
            }
        }

        if conservative.isEmpty || standard.isEmpty || aggressive.isEmpty {
            let local = localGoalConfirmation(vagueWish: vagueWish, territory: territory)
            if conservative.isEmpty { conservative = local.conservativeGoal }
            if standard.isEmpty { standard = local.standardGoal }
            if aggressive.isEmpty { aggressive = local.aggressiveGoal }
        }

        let understanding = clean(payload.ai_understanding ?? payload.aiUnderstanding ?? "", max: 120)
        let problems = (payload.current_problems ?? payload.currentProblems ?? [])
            .map { clean($0, max: 32) }
            .filter { !$0.isEmpty }

        let choice = clean(payload.recommended_choice ?? payload.recommendedChoice ?? "standard", max: 16)
        let whyReasons = (payload.why_reasons ?? payload.whyReasons ?? [])
            .map { clean($0, max: 80) }
            .filter { !$0.isEmpty }
        let reason = clean(payload.recommended_reason ?? payload.recommendedReason ?? "", max: 120)
            .ifEmpty(whyReasons.prefix(3).joined(separator: "；"))
        let finalGoal = clean(payload.final_confirmed_goal ?? payload.finalConfirmedGoal ?? recommended, max: 120)

        return GoalConfirmationResult(
            aiUnderstanding: understanding.ifEmpty(localGoalConfirmation(vagueWish: vagueWish, territory: territory).aiUnderstanding),
            currentProblems: problems,
            conservativeGoal: conservative,
            standardGoal: standard,
            aggressiveGoal: aggressive,
            recommendedChoice: choice,
            recommendedReason: reason.ifEmpty("挑战适中，适合作为第一个可执行目标"),
            finalConfirmedGoal: finalGoal,
            needsFollowUp: needsFollowUp,
            followUpQuestion: followUp
        )
    }

    /// 第 4 步路径页 · 本地路径候选
    static func localPathCandidates(specificGoal: String, territory: String = "") -> [String] {
        let goal = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = (goal + territory).lowercased()
        if text.contains("产品") || text.contains("rmp") || text.contains("mvp") {
            return [
                "30 天内做出可演示原型，先跑通核心流程",
                "90 天内完成最小闭环并收集 5 位内测反馈",
                "6 个月内迭代到 50 名真实用户可日常使用",
            ]
        }
        if text.contains("减") || text.contains("健身") || text.contains("运动") {
            return [
                "稳妥路径：每周 3 次低强度运动，先建立习惯",
                "进阶路径：每周 4 次训练 + 饮食记录",
                "验证路径：30 天打卡挑战，用数据验证坚持度",
            ]
        }
        return [
            "稳妥路径：30-90 天内完成最小可验收版本",
            "进阶路径：产出可量化、可展示的阶段成果",
            "验证路径：用 3-5 个真实反馈验证方向",
            "长期路径：为更大结果打下第一个里程碑",
        ]
    }

    /// 免费版网格与 AI 推荐共用的本地候选（AI 失败时回退）
    static func localSpecificGoalCandidates(vagueWish: String, territory: String = "") -> [String] {
        let text = (vagueWish + territory).lowercased()
        if text.contains("产品") || text.contains("rmp") || text.contains("赚钱") || text.contains("副业") {
            return [
                "30 天内做出可演示的产品原型",
                "90 天内完成 RMP 最小闭环",
                "6 个月内获得 50 名真实用户注册体验",
            ]
        }
        if text.contains("减") || text.contains("健身") || text.contains("体重") || text.contains("身材") {
            return [
                "90 天内建立每周 3 次运动习惯",
                "90 天内减重 5kg",
                "180 天内减重 10kg 并完成体态对比",
            ]
        }
        if text.contains("英语") || text.contains("语言") || text.contains("口语") {
            return [
                "60 天内完成 50 小时英语训练",
                "90 天内完成 100 小时训练并完成 10 分钟英文表达",
                "6 个月内通过口语模拟考核达到目标分数",
            ]
        }
        if text.contains("考研") || text.contains("考公") || text.contains("上岸")
            || text.contains("高考") || text.contains("专升本") || text.contains("考试") {
            return [
                "全真模拟考试达到目标院校复试线",
                "正式考试达到目标院校录取线并上岸",
                "正式考试总分超过目标院校录取线 15 分",
            ]
        }
        if text.contains("财富") || text.contains("自由") || text.contains("财务")
            || text.contains("收入") || text.contains("理财") || text.contains("储蓄")
            || text.contains("资产") || text.contains("被动") || text.contains("生活费") {
            return [
                "90 天内存够 1 个月生活费现金储备",
                "180 天内存够 3 个月生活费现金储备",
                "12 个月内获得第一笔持续副业收入",
            ]
        }
        if text.contains("创业") || text.contains("事业") || text.contains("商业") {
            return [
                "30 天内验证一个可落地的商业假设",
                "90 天内获得 10 位潜在用户真实反馈",
                "6 个月内跑通最小盈利闭环",
            ]
        }
        if text.contains("对象") || text.contains("恋爱") || text.contains("脱单") || text.contains("感情") {
            return [
                "60 天内完成 6 次真实社交约会",
                "90 天内完成 12 次真实社交约会",
                "6 个月内明确 3 条择偶标准并完成复盘",
            ]
        }
        if text.contains("学习") || text.contains("技能") || text.contains("考证") {
            return [
                "60 天内完成一门核心课程的前半部分",
                "90 天内完成核心课程并通过模拟考核",
                "6 个月内产出 3 个可展示练习作品",
            ]
        }
        let base = vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !base.isEmpty else { return ["", "", ""] }
        return territoryAwareGenericCandidates(vagueWish: base, territory: territory)
    }

    private static func padSpecificGoalCandidates(
        _ goals: [String],
        vagueWish: String,
        territory: String,
        targetCount: Int = 3
    ) -> [String] {
        var result = Array(goals.prefix(targetCount))
        let local = localSpecificGoalCandidates(vagueWish: vagueWish, territory: territory)
        var seen = Set(result)
        for candidate in local where result.count < targetCount {
            let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !seen.contains(trimmed) else { continue }
            result.append(trimmed)
            seen.insert(trimmed)
        }
        return result
    }

    private static func isGenericMetaGoal(_ text: String, vagueWish: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }

        let metaPatterns = [
            "拆成 90 天可验证目标",
            "最小可验收版本",
            "每周固定节奏",
            "用真实反馈验证",
            "可验证目标",
        ]
        if metaPatterns.contains(where: { trimmed.contains($0) }) { return true }

        let base = vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if !base.isEmpty, trimmed == base { return true }

        let abstractWishes = ["财富自由", "变优秀", "创业成功", "变健康", "成功", "财务自由"]
        if abstractWishes.contains(trimmed) { return true }

        return false
    }

    private static func territoryAwareGenericCandidates(vagueWish: String, territory: String) -> [String] {
        let territoryText = territory.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if territoryText.contains("财富") || territoryText.contains("事业") || territoryText.contains("商业") {
            return [
                "90 天内存够 1 个月生活费现金储备",
                "180 天内存够 3 个月生活费现金储备",
                "12 个月内获得第一笔持续副业收入",
            ]
        }
        if territoryText.contains("健康") || territoryText.contains("身体") {
            return [
                "90 天内建立每周 3 次运动习惯",
                "90 天内减重 5kg",
                "180 天内减重 10kg 并完成体态对比",
            ]
        }
        if territoryText.contains("关系") || territoryText.contains("社交") {
            return [
                "60 天内完成 6 次真实社交约会",
                "90 天内完成 12 次真实社交约会",
                "6 个月内明确 3 条择偶标准并完成复盘",
            ]
        }
        if territoryText.contains("学习") || territoryText.contains("认知") {
            return [
                "60 天内完成一门核心课程的前半部分",
                "90 天内完成核心课程并通过模拟考核",
                "6 个月内产出 3 个可展示练习作品",
            ]
        }
        return [
            "30 天内明确第一个可验收里程碑",
            "90 天内产出 1 个可展示的阶段成果",
            "6 个月内收集 3 位真实反馈验证方向",
        ]
    }

    // MARK: Step 6 · 障碍推荐

    static func recommendObstacle(
        planningContext: String,
        candidateOptions: [TerritoryPlanningObstacleSuggestion]
    ) async -> ObstacleRecommendation {
        let catalog = candidateOptions.map { "\($0.id)=\($0.title)：\($0.subtitle)" }.joined(separator: "\n")
        let system = """
        你是 RMP Life OS 的障碍识别助手。
        \(TerritoryPlanningContextBuilder.sevenStepModelGuide)
        障碍 = 从当前位置走到终点，中间最挡路的具体东西。
        不是情绪（「我很焦虑」），要收成可执行阻塞（「焦虑导致每天无法稳定完成 1 小时开发」）。
        recommended_id 必须来自候选 id 列表。
        只返回 JSON：
        {"recommended_id":"...","title":"...","reason":"..."}
        """
        let user = """
        \(planningContext)

        候选障碍（id=标题：说明）：
        \(catalog)

        选出从「当前位置」到「终点」之间最挡路的一项，并说明理由（1-2 句）。
        """

        if let payload: ObstaclePayload = await requestJSON(system: system, user: user) {
            let id = clean(payload.recommended_id ?? payload.recommendedId ?? "", max: 40)
            let title = clean(payload.title ?? "", max: 24)
            let reason = clean(payload.reason ?? "", max: 120)
            if candidateOptions.contains(where: { $0.id == id }), !reason.isEmpty {
                return ObstacleRecommendation(
                    recommendedId: id,
                    title: title.ifEmpty(candidateOptions.first(where: { $0.id == id })?.title ?? ""),
                    reason: reason
                )
            }
        }
        return localObstacleRecommendation(context: planningContext, candidates: candidateOptions)
    }

    static func explainObstacleChoice(
        planningContext: String,
        candidateOptions: [TerritoryPlanningObstacleSuggestion]
    ) async -> String {
        let catalog = candidateOptions.map { "· \($0.title)：\($0.subtitle)" }.joined(separator: "\n")
        let system = """
        你是 RMP Life OS 规划助手。用 3-5 句帮用户理解：从当前位置到终点，哪类障碍最挡路、怎么选。
        不要心理咨询腔，不要空话。可以举例说明「情绪 vs 真实障碍」的区别。
        只返回纯文本，不要 JSON。
        """
        let user = """
        \(planningContext)

        可选障碍：
        \(catalog)
        """

        if let text = await requestText(system: system, user: user, maxTokens: 280) {
            return text
        }
        return """
        从当前位置到终点，选「最挡路的那一块」，不是选「最让你难受的感受」。
        例如：终点是 10 位用户试用，当前在半成品期——「功能还没开发完」或「没有内测流程」往往比「我很焦虑」更有用。
        焦虑若真的挡路，请写成：焦虑导致每天无法稳定完成 1 小时开发。
        """
    }

    // MARK: Step 7 · 落地资源推荐

    static func recommendActionResources(planningContext: String) async -> ActionResourcesRecommendation {
        let system = """
        你是 RMP Life OS 的资源评估助手。
        \(TerritoryPlanningContextBuilder.sevenStepModelGuide)
        第 7 步判断蓝图能不能落地。根据前 6 步信息，推荐真实可投入的资源档位。
        选项 id 必须来自下列枚举（不匹配时用 custom 并在 note 里写清楚）：
        - daily: under30 | 30to60 | 1to2 | 2plus
        - weekly: 2to3 | 4to5 | 6to7
        - budget: none | limited | dedicated
        - help: solo | occasional | partner
        - assets: from_scratch | partial | rich_ui | custom
        assets_note 可写工具/素材细节（如 Cursor/Codex、已有 UI 稿）。
        deadline_note 无明确节点可留空。
        只返回 JSON：
        {"daily_time_option_id":"1to2","weekly_days_option_id":"4to5","budget_option_id":"limited","help_option_id":"solo","assets_option_id":"rich_ui","assets_note":"...","deadline_note":"...","summary":"..."}
        """
        let user = """
        \(planningContext)

        请推荐落地资源档位，summary 用 1 句话概括（如：每天 2 小时、预算有限、已有 UI、靠 AI 编程辅助）。
        """

        if let payload: ResourcesPayload = await requestJSON(system: system, user: user) {
            return normalizeResources(payload)
        }
        return localActionResources(context: planningContext)
    }

    // MARK: Networking

    private struct GoalConfirmationPayload: Decodable {
        let needs_follow_up: Bool?
        let needsFollowUp: Bool?
        let follow_up_question: String?
        let followUpQuestion: String?
        let ai_understanding: String?
        let aiUnderstanding: String?
        let recommended_goal: String?
        let recommendedGoal: String?
        let why_reasons: [String]?
        let whyReasons: [String]?
        let alternative_goals: [String]?
        let alternativeGoals: [String]?
        let current_problems: [String]?
        let currentProblems: [String]?
        let conservative_goal: String?
        let conservativeGoal: String?
        let standard_goal: String?
        let standardGoal: String?
        let aggressive_goal: String?
        let aggressiveGoal: String?
        let recommended_choice: String?
        let recommendedChoice: String?
        let recommended_reason: String?
        let recommendedReason: String?
        let final_confirmed_goal: String?
        let finalConfirmedGoal: String?
    }

    private struct GoalsPayload: Decodable {
        let goals: [String]?
    }

    private struct ObstaclePayload: Decodable {
        let recommended_id: String?
        let recommendedId: String?
        let title: String?
        let reason: String?
    }

    private struct ResourcesPayload: Decodable {
        let daily_time_option_id: String?
        let dailyTimeOptionId: String?
        let weekly_days_option_id: String?
        let weeklyDaysOptionId: String?
        let budget_option_id: String?
        let budgetOptionId: String?
        let help_option_id: String?
        let helpOptionId: String?
        let assets_option_id: String?
        let assetsOptionId: String?
        let assets_note: String?
        let assetsNote: String?
        let deadline_note: String?
        let deadlineNote: String?
        let summary: String?
    }

    private static func requestJSON<T: Decodable>(
        system: String,
        user: String,
        maxTokens: Int = 640
    ) async -> T? {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else { return nil }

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
        request.timeoutInterval = 18

        guard let (data, response) = try? await APIConfig.aiURLSession.data(for: request),
              let http = response as? HTTPURLResponse,
              (200 ..< 300).contains(http.statusCode),
              let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
              let jsonData = normalizedJSONText(content).data(using: .utf8),
              let decoded = try? JSONDecoder().decode(T.self, from: jsonData)
        else { return nil }

        return decoded
    }

    private static func requestText(system: String, user: String, maxTokens: Int) async -> String? {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else { return nil }

        struct TextPayload: Encodable {
            struct Message: Encodable { let role: String; let content: String }
            let model: String
            let temperature: Double
            let messages: [Message]
            let max_tokens: Int
        }

        let payload = TextPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.4,
            messages: [
                .init(role: "system", content: system),
                .init(role: "user", content: user),
            ],
            max_tokens: maxTokens
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(payload)
        request.timeoutInterval = 18

        guard let (data, response) = try? await APIConfig.aiURLSession.data(for: request),
              let http = response as? HTTPURLResponse,
              (200 ..< 300).contains(http.statusCode),
              let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content
        else { return nil }

        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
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

    // MARK: Local fallbacks

    private static func localObstacleRecommendation(
        context: String,
        candidates: [TerritoryPlanningObstacleSuggestion]
    ) -> ObstacleRecommendation {
        let text = context.lowercased()
        let preferredId: String
        if text.contains("试用") || text.contains("用户") || text.contains("内测") {
            preferredId = candidates.contains(where: { $0.id == "incomplete_features" })
                ? "incomplete_features"
                : (candidates.first?.id ?? "inconsistent_progress")
        } else if text.contains("半成品") || text.contains("ui") {
            preferredId = candidates.contains(where: { $0.id == "no_beta_process" })
                ? "no_beta_process"
                : (candidates.first?.id ?? "inconsistent_progress")
        } else {
            preferredId = candidates.first(where: { $0.id == "inconsistent_progress" })?.id
                ?? candidates.first?.id
                ?? "inconsistent_progress"
        }
        let match = candidates.first(where: { $0.id == preferredId }) ?? candidates.first
        return ObstacleRecommendation(
            recommendedId: match?.id ?? preferredId,
            title: match?.title ?? "每天推进不稳定",
            reason: "从当前位置到终点，这一步最可能卡住整体进度。\(match?.subtitle ?? "")"
        )
    }

    private static func localActionResources(context: String) -> ActionResourcesRecommendation {
        let text = context.lowercased()
        let daily = text.contains("全职") || text.contains("6-7") ? "2plus" : "1to2"
        let assets: String
        let note: String
        if text.contains("ui") || text.contains("设计") {
            assets = "rich_ui"
            note = "已有 UI 资产；开发可借助 Cursor/Codex"
        } else if text.contains("cursor") || text.contains("codex") {
            assets = "custom"
            note = "技术推进依赖 Cursor/Codex 等 AI 编程工具"
        } else {
            assets = "partial"
            note = ""
        }
        return ActionResourcesRecommendation(
            dailyTimeOptionId: daily,
            weeklyDaysOptionId: "4to5",
            budgetOptionId: "limited",
            helpOptionId: "solo",
            assetsOptionId: assets,
            assetsNote: note,
            deadlineNote: "",
            summary: "每天约 1-2 小时、预算有限、按现有积累小步落地"
        )
    }

    private static func normalizeResources(_ payload: ResourcesPayload) -> ActionResourcesRecommendation {
        ActionResourcesRecommendation(
            dailyTimeOptionId: validDaily(payload.daily_time_option_id ?? payload.dailyTimeOptionId),
            weeklyDaysOptionId: validWeekly(payload.weekly_days_option_id ?? payload.weeklyDaysOptionId),
            budgetOptionId: validBudget(payload.budget_option_id ?? payload.budgetOptionId),
            helpOptionId: validHelp(payload.help_option_id ?? payload.helpOptionId),
            assetsOptionId: validAssets(payload.assets_option_id ?? payload.assetsOptionId),
            assetsNote: clean(payload.assets_note ?? payload.assetsNote ?? "", max: 80),
            deadlineNote: clean(payload.deadline_note ?? payload.deadlineNote ?? "", max: 40),
            summary: clean(payload.summary ?? "", max: 100)
                .ifEmpty("按前序信息推荐的落地资源档位")
        )
    }

    private static func validDaily(_ raw: String?) -> String {
        let id = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return ["under30", "30to60", "1to2", "2plus"].contains(id) ? id : "1to2"
    }

    private static func validWeekly(_ raw: String?) -> String {
        let id = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return ["2to3", "4to5", "6to7"].contains(id) ? id : "4to5"
    }

    private static func validBudget(_ raw: String?) -> String {
        let id = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return ["none", "limited", "dedicated"].contains(id) ? id : "limited"
    }

    private static func validHelp(_ raw: String?) -> String {
        let id = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return ["solo", "occasional", "partner"].contains(id) ? id : "solo"
    }

    private static func validAssets(_ raw: String?) -> String {
        let id = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return ["from_scratch", "partial", "rich_ui", "custom"].contains(id) ? id : "partial"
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
