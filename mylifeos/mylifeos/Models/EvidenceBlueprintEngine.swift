//
//  EvidenceBlueprintEngine.swift
//  mylifeos
//
//  RMP 证据驱动蓝图引擎 V3
//
//  验证目标 → 证据阶段 → 证据关卡 → 最小验证动作
//  蓝图不是 Todo List，而是从当前位置到验证目标所需要获得的证据路径。
//

import Foundation

enum EvidenceBlueprintEngine {
    // MARK: - Public API

    static func generate(from input: EvidenceBlueprintInput) -> EvidenceBlueprint {
        let goal = input.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = "\(goal) \(input.territory) \(input.currentPosition)".lowercased()
        let domain = resolveDomain(corpus: corpus)
        let metrics = parseMetrics(from: goal)

        let stages: [EvidenceStage]
        switch domain {
        case .orders:
            stages = orderEvidenceStages(goal: goal, metrics: metrics)
        case .revenue:
            stages = revenueEvidenceStages(goal: goal, metrics: metrics)
        case .productUsers:
            stages = productUserEvidenceStages(goal: goal, metrics: metrics)
        case .jobOffer:
            stages = jobOfferEvidenceStages(goal: goal)
        case .weightLoss:
            stages = weightLossEvidenceStages(goal: goal, metrics: metrics)
        case .examScore:
            stages = examScoreEvidenceStages(goal: goal, metrics: metrics)
        case .passiveIncome:
            stages = passiveIncomeEvidenceStages(goal: goal)
        case .generic:
            stages = genericEvidenceStages(goal: goal, metrics: metrics)
        }

        return EvidenceBlueprint(verificationGoal: goal, stages: stages)
    }

    static func generateValidated(from input: EvidenceBlueprintInput) -> EvidenceBlueprint? {
        let blueprint = generate(from: input)
        return EvidenceBlueprintValidator.validate(blueprint).isEmpty ? blueprint : nil
    }

    static func buildPlan(from input: BlueprintPlanInput) -> BlueprintPlanPayload {
        let ctx = makeContext(from: input)
        let evidenceInput = EvidenceBlueprintInput(
            verificationGoal: ctx.goal,
            territory: ctx.territory,
            currentPosition: ctx.position,
            mainObstacle: ctx.obstacle,
            dailyTime: ctx.dailyTime,
            dailyMinutes: ctx.dailyMinutes
        )

        let blueprint = generateValidated(from: evidenceInput) ?? generate(from: evidenceInput)
        return toBlueprintPlanPayload(blueprint, context: ctx)
    }

    static func toPersonalizedStages(
        territoryName: String,
        endpoint: String
    ) -> [TerritoryPlanningPersonalizedStage] {
        let input = EvidenceBlueprintInput(
            verificationGoal: endpoint,
            territory: territoryName,
            currentPosition: "",
            mainObstacle: "",
            dailyTime: "每天 15 分钟",
            dailyMinutes: 15
        )
        let blueprint = generate(from: input)
        return blueprint.stages.map { stage in
            TerritoryPlanningPersonalizedStage(
                id: stage.order,
                phaseLabel: "阶段\(stage.order) \(stage.name)",
                cardTitle: "阶段\(stage.order)：\(stage.name)",
                subtitle: "获得证据：\(stage.evidenceGained)",
                goals: stage.gates.map(\.name),
                activities: stage.gates.flatMap(\.actions).enumerated().map { index, action in
                    TerritoryPlanningActivitySuggestion(
                        icon: activityIcon(for: index),
                        text: action.title
                    )
                }
            )
        }
    }

    // MARK: - Domain detection

    static func resolveDomain(corpus: String) -> EvidenceBlueprintDomain {
        if containsAny(corpus, ["付费用户", "个用户", "位用户"]) && !containsAny(corpus, ["订单", "笔订单", "成交"]) {
            return .productUsers
        }
        if containsAny(corpus, ["订单", "成交", "真实订单", "笔订单"]) {
            return .orders
        }
        if containsAny(corpus, ["收入", "副业", "赚钱", "营收", "变现"]) {
            return .revenue
        }
        if containsAny(corpus, ["用户", "mvp", "产品", "app", "内测", "试用", "会员"]) {
            return .productUsers
        }
        if containsAny(corpus, ["offer", "入职", "程序员", "开发", "工程师", "面试", "录用", "教练", "上岸"]) {
            return .jobOffer
        }
        if containsAny(corpus, ["减重", "减脂", "瘦下来", "体重", "公斤", "kg", "斤"])
            || (containsAny(corpus, ["健身", "身材"]) && containsAny(corpus, ["减", "瘦", "脂"])) {
            return .weightLoss
        }
        if containsAny(corpus, ["四级", "六级", "cet", "雅思", "托福", "考研", "考试", "425", "分数", "成绩"]) {
            return .examScore
        }
        if containsAny(corpus, ["被动收入", "覆盖生活费", "财务自由", "覆盖支出", "生活费"]) {
            return .passiveIncome
        }
        return .generic
    }

    /// 将用户目标句转为「状态变化」式关卡名，避免假努力动词导致审查 FAIL。
    static func milestoneGateName(for goal: String) -> String {
        var text = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return "达成可核对的验证目标" }

        for prefix in ["我想把", "我希望", "我想", "我要", "我打算", "我的目标是"] {
            if text.hasPrefix(prefix) {
                text = String(text.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }

        let metrics = parseMetrics(from: goal)
        if let count = metrics.targetCount, let unit = metrics.targetUnit {
            if unit == "笔" { return "获得 \(count) 笔真实订单" }
            if unit == "位", goal.contains("付费") { return "获得 \(count) 位真实付费用户" }
            if unit == "个", goal.contains("付费") || goal.contains("会员") {
                if goal.contains("付费") { return "获得 \(count) 个真实付费用户" }
                return "获得 \(count) 个真实用户"
            }
            if unit == "分" { return "达到 \(count) 分" }
            if unit == "斤" || unit == "kg" { return "达到减重 \(count)\(unit)" }
        }

        let rewrites: [(String, String)] = [
            ("提高", "达到可验收的"),
            ("提升", "达到可验收的"),
            ("学习", "掌握可演示的"),
            ("坚持", "形成可重复的"),
            ("完成", "交付可验收的"),
            ("记录", "获得可核对的"),
            ("整理", "理顺并可验收的"),
            ("规划", "明确可验证的"),
            ("准备", "具备可启动的"),
            ("减少", "降到可接受水平的"),
            ("分析", "得出可验证结论的"),
        ]
        for (verb, replacement) in rewrites {
            if text.contains(verb) {
                let tail = text.replacingOccurrences(of: verb, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                let candidate = tail.isEmpty ? "\(replacement)验证目标" : "\(replacement)\(tail)"
                if !EvidenceBlueprintValidator.containsForbiddenFakeEffort(candidate) {
                    return candidate
                }
            }
        }

        if EvidenceBlueprintValidator.containsForbiddenFakeEffort(text) {
            return "达成可核对的验证目标"
        }
        if !text.hasPrefix("获得") && !text.hasPrefix("达成") && !text.hasPrefix("通过") {
            return "达成：\(text)"
        }
        return text
    }

    static func parseMetrics(from goal: String) -> EvidenceBlueprintMetrics {
        var count: Int?
        var unit: String?
        var days: Int?

        if let match = firstMatch(in: goal, pattern: "(\\d+)\\s*笔") {
            count = Int(match)
            unit = "笔"
        } else if let match = firstMatch(in: goal, pattern: "(\\d+)\\s*个") {
            count = Int(match)
            unit = "个"
        } else if let match = firstMatch(in: goal, pattern: "(\\d+)\\s*位") {
            count = Int(match)
            unit = "位"
        } else if let match = firstMatch(in: goal, pattern: "(\\d+)\\s*kg") {
            count = Int(match)
            unit = "kg"
        } else if let match = firstMatch(in: goal, pattern: "(\\d+)\\s*斤") {
            count = Int(match)
            unit = "斤"
        } else if let match = firstMatch(in: goal, pattern: "(\\d+)\\s*分") {
            count = Int(match)
            unit = "分"
        }

        if let match = firstMatch(in: goal, pattern: "(\\d+)\\s*天") {
            days = Int(match)
        } else if let match = firstMatch(in: goal, pattern: "(\\d+)\\s*个月") {
            days = (Int(match) ?? 0) * 30
        }

        return EvidenceBlueprintMetrics(targetCount: count, targetUnit: unit, timeframeDays: days)
    }

    // MARK: - Evidence stage templates

    private static func orderEvidenceStages(goal: String, metrics: EvidenceBlueprintMetrics) -> [EvidenceStage] {
        let orderCount = metrics.targetCount ?? 3
        return [
            makeStage(
                order: 1,
                id: "direction_validation",
                name: "方向验证",
                evidenceGained: "确认谁会付费、为什么付费",
                stageRisk: "选错方向，在没人愿意付费的场景里做产品",
                nextStageCondition: "明确第一笔订单可能来自谁",
                gates: [
                    makeGate(
                        id: "confirm_buyer",
                        name: "确认付费对象与场景",
                        stateChange: "从不知道谁会买变成知道第一笔订单可能来自谁",
                        actions: [
                            makeAction(
                                id: "ask_buyer_scene",
                                title: "联系 3 位可能付费的人询问痛点",
                                completionStandard: "至少 1 人说出具体付费场景",
                                evidenceGained: "付费对象清晰"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 2,
                id: "trial_validation",
                name: "体验验证",
                evidenceGained: "有人真实用过你的产品/服务",
                stageRisk: "停在内部打磨，不找真实用户完成核心流程",
                nextStageCondition: "至少 1 位体验用户完成核心流程",
                gates: [
                    makeGate(
                        id: "first_trial_user",
                        name: "获得第一位体验用户",
                        stateChange: "从 0 位体验用户变成 1 位体验用户",
                        actions: [
                            makeAction(
                                id: "contact_targets",
                                title: "联系 3 位目标用户邀请体验",
                                completionStandard: "至少 1 人完成体验",
                                evidenceGained: "有人愿意体验"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 3,
                id: "payment_validation",
                name: "付费验证",
                evidenceGained: "有人愿意付费",
                stageRisk: "害怕收费，一直免费试用",
                nextStageCondition: "出现第一笔真实付费",
                gates: [
                    makeGate(
                        id: "first_paying_user",
                        name: "获得第一位付费用户",
                        stateChange: "从 0 位付费用户变成 1 位付费用户",
                        actions: [
                            makeAction(
                                id: "purchase_invite",
                                title: "向 3 位体验用户发出购买邀请",
                                completionStandard: "至少 1 人完成付款",
                                evidenceGained: "有人愿意付费"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 4,
                id: "order_validation",
                name: "订单验证",
                evidenceGained: "产生真实订单",
                stageRisk: "停在首单，不复制获客动作",
                nextStageCondition: "达到验证目标中的订单数量",
                gates: [
                    makeGate(
                        id: "target_orders",
                        name: "获得 \(orderCount) 笔真实订单",
                        stateChange: "从 1 笔订单变成 \(orderCount) 笔真实订单",
                        actions: [
                            makeAction(
                                id: "collect_orders",
                                title: "向 3 位同类用户发出购买邀请",
                                completionStandard: "累计 \(orderCount) 笔真实订单到账",
                                evidenceGained: "产生真实订单"
                            ),
                        ]
                    ),
                ]
            ),
        ]
    }

    private static func revenueEvidenceStages(goal: String, metrics: EvidenceBlueprintMetrics) -> [EvidenceStage] {
        [
            makeStage(
                order: 1,
                id: "direction_validation",
                name: "方向验证",
                evidenceGained: "方向值得做",
                gates: [
                    makeGate(
                        id: "first_interest",
                        name: "获得第一位意向客户",
                        stateChange: "从 0 位意向客户变成 1 位意向客户",
                        actions: [
                            makeAction(
                                id: "pitch_three",
                                title: "向 3 位潜在客户介绍你的方案",
                                completionStandard: "至少 1 人表达明确兴趣",
                                evidenceGained: "方向值得做"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 2,
                id: "payment_validation",
                name: "付费验证",
                evidenceGained: "有人愿意付费",
                gates: [
                    makeGate(
                        id: "first_revenue",
                        name: "获得第一笔收入",
                        stateChange: "从 0 元收入变成第一笔真实收入",
                        actions: [
                            makeAction(
                                id: "close_first_sale",
                                title: "向意向客户发出报价并完成收款",
                                completionStandard: "收到第一笔真实付款",
                                evidenceGained: "有人愿意付费"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 3,
                id: "goal_validation",
                name: "目标验证",
                evidenceGained: "模式成立",
                gates: [
                    makeGate(
                        id: "reach_goal",
                        name: milestoneGateName(for: goal),
                        stateChange: "从第一笔收入变成「\(milestoneGateName(for: goal))」",
                        actions: [
                            makeAction(
                                id: "repeat_revenue",
                                title: "复制已验证动作再完成一次收款",
                                completionStandard: "收入累计达到验证目标",
                                evidenceGained: "模式成立"
                            ),
                        ]
                    ),
                ]
            ),
        ]
    }

    private static func productUserEvidenceStages(goal: String, metrics: EvidenceBlueprintMetrics) -> [EvidenceStage] {
        let userCount = metrics.targetCount ?? 100
        let isPaidGoal = goal.contains("付费") || goal.contains("会员")
        let userUnit = metrics.targetUnit ?? "个"
        if isPaidGoal {
            return [
                makeStage(
                    order: 1,
                    id: "demand_validation",
                    name: "需求验证",
                    evidenceGained: "有人愿意体验",
                    gates: [
                        makeGate(
                            id: "first_trial_user",
                            name: "获得第一位体验用户",
                            stateChange: "从 0 位体验用户变成 1 位体验用户",
                            actions: [
                                makeAction(
                                    id: "invite_trial_users",
                                    title: "邀请 3 位目标用户体验",
                                    completionStandard: "至少 1 人完成体验",
                                    evidenceGained: "有人愿意体验"
                                ),
                            ]
                        ),
                    ]
                ),
                makeStage(
                    order: 2,
                    id: "payment_validation",
                    name: "付费验证",
                    evidenceGained: "有人愿意付费",
                    gates: [
                        makeGate(
                            id: "first_paid_user",
                            name: "获得第一位付费用户",
                            stateChange: "从 0 位付费用户变成 1 位付费用户",
                            actions: [
                                makeAction(
                                    id: "ask_trial_users_to_pay",
                                    title: "向 3 位体验用户发出购买邀请",
                                    completionStandard: "至少 1 人完成付款",
                                    evidenceGained: "有人愿意付费"
                                ),
                            ]
                        ),
                    ]
                ),
                makeStage(
                    order: 3,
                    id: "paid_scale_validation",
                    name: "规模验证",
                    evidenceGained: "付费用户规模成立",
                    gates: [
                        makeGate(
                            id: "target_paid_users",
                            name: "获得 \(userCount) \(userUnit)真实付费用户",
                            stateChange: "从 1 位付费用户变成 \(userCount) \(userUnit)真实付费用户",
                            actions: [
                                makeAction(
                                    id: "invite_more_paid_users",
                                    title: "向 10 位同类用户发出购买邀请",
                                    completionStandard: "累计 \(userCount) \(userUnit)真实付费用户完成付款",
                                    evidenceGained: "付费用户规模成立"
                                ),
                            ]
                        ),
                    ]
                ),
            ]
        }
        return [
            makeStage(
                order: 1,
                id: "demand_validation",
                name: "需求验证",
                evidenceGained: "有人愿意体验",
                gates: [
                    makeGate(
                        id: "first_user",
                        name: "获得第一位体验用户",
                        stateChange: "从 0 用户变成 1 用户",
                        actions: [
                            makeAction(
                                id: "invite_users",
                                title: "邀请 3 位目标用户试用",
                                completionStandard: "至少 1 人完成体验",
                                evidenceGained: "有人愿意体验"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 2,
                id: "retention_validation",
                name: "留存验证",
                evidenceGained: "用户愿意再次使用",
                gates: [
                    makeGate(
                        id: "repeat_user",
                        name: "获得第一位回访用户",
                        stateChange: "从单次体验变成有用户第二次使用",
                        actions: [
                            makeAction(
                                id: "follow_up",
                                title: "向体验用户发送回访邀请",
                                completionStandard: "至少 1 人第二次使用",
                                evidenceGained: "用户愿意再次使用"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 3,
                id: "scale_validation",
                name: "规模验证",
                evidenceGained: "用户规模成立",
                gates: [
                    makeGate(
                        id: "target_users",
                        name: "获得 \(userCount) 个真实用户",
                        stateChange: "从 1 用户变成 \(userCount) 真实用户",
                        actions: [
                            makeAction(
                                id: "growth_push",
                                title: "向 10 位新用户发出体验邀请",
                                completionStandard: "累计 \(userCount) 人完成体验",
                                evidenceGained: "用户规模成立"
                            ),
                        ]
                    ),
                ]
            ),
        ]
    }

    private static func jobOfferEvidenceStages(goal: String) -> [EvidenceStage] {
        [
            makeStage(
                order: 1,
                id: "skill_validation",
                name: "技能验证",
                evidenceGained: "目标岗位核心技能可演示",
                stageRisk: "只看材料不交付作品，能力无法证明",
                nextStageCondition: "能独立完成岗位典型任务",
                gates: [
                    makeGate(
                        id: "core_skill",
                        name: "掌握岗位核心技能栈",
                        stateChange: "从不会做到能完成一道典型题/小任务",
                        actions: [
                            makeAction(
                                id: "skill_drill",
                                title: "完成 1 道岗位典型题或小型实战任务",
                                completionStandard: "能独立做完并自评通过",
                                evidenceGained: "核心技能可演示"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 2,
                id: "portfolio_validation",
                name: "作品验证",
                evidenceGained: "有可展示的成果证明能力",
                stageRisk: "作品追求完美，迟迟不公开给招聘方查看",
                nextStageCondition: "有 1 个可投递的作品链接",
                gates: [
                    makeGate(
                        id: "first_portfolio",
                        name: "完成第一个可展示作品",
                        stateChange: "从仅有输入性练习变成有公开作品证明",
                        actions: [
                            makeAction(
                                id: "ship_portfolio",
                                title: "发布 1 个可公开访问的作品",
                                completionStandard: "作品链接可访问且能讲清思路",
                                evidenceGained: "有可展示作品"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 3,
                id: "interview_validation",
                name: "面试验证",
                evidenceGained: "获得真实面试机会与反馈",
                stageRisk: "只在内部演练，不进入真实招聘市场",
                nextStageCondition: "至少 1 次真实面试或笔试",
                gates: [
                    makeGate(
                        id: "first_interview",
                        name: "获得第一次面试机会",
                        stateChange: "从 0 次面试变成 1 次正式面试",
                        actions: [
                            makeAction(
                                id: "apply_five",
                                title: "投递 5 个目标岗位",
                                completionStandard: "收到至少 1 个面试邀约",
                                evidenceGained: "有公司愿意面试"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 4,
                id: "offer_validation",
                name: "Offer验证",
                evidenceGained: "收到正式 Offer",
                stageRisk: "面试失败后停止投递",
                nextStageCondition: "收到可接受的录用通知",
                gates: [
                    makeGate(
                        id: "receive_offer",
                        name: goal.contains("Offer") || goal.contains("offer") ? milestoneGateName(for: goal) : "获得第一份 Offer",
                        stateChange: "从通过面试变成收到正式 Offer",
                        actions: [
                            makeAction(
                                id: "negotiate_offer",
                                title: "确认录用条件并完成 Offer 接收",
                                completionStandard: "收到书面 Offer 或录用通知",
                                evidenceGained: "收到正式 Offer"
                            ),
                        ]
                    ),
                ]
            ),
        ]
    }

    private static func weightLossEvidenceStages(goal: String, metrics: EvidenceBlueprintMetrics) -> [EvidenceStage] {
        let target = metrics.targetUnit == "斤" ? (metrics.targetCount ?? 8) : (metrics.targetCount ?? 5)
        return [
            makeStage(
                order: 1,
                id: "execution_validation",
                name: "执行验证",
                evidenceGained: "体重开始可测量变化",
                stageRisk: "只看体重，不改变会影响体重的行为",
                nextStageCondition: "体重出现可核对下降",
                gates: [
                    makeGate(
                        id: "first_kg",
                        name: "减掉第一公斤",
                        stateChange: "从初始体重变成体重下降 1 公斤",
                        actions: [
                            makeAction(
                                id: "calorie_control",
                                title: "连续 3 天控制热量",
                                completionStandard: "体重较基线下降 ≥0.5 公斤",
                                evidenceGained: "体重开始可测量变化"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 2,
                id: "rhythm_validation",
                name: "节奏验证",
                evidenceGained: "运动与饮食节奏可重复",
                stageRisk: "饮食失控，周末抵消工作日变化",
                nextStageCondition: "连续 2 周执行率 ≥ 70%",
                gates: [
                    makeGate(
                        id: "stable_habit",
                        name: "固定每周 3 次运动",
                        stateChange: "从偶发运动变成固定每周 3 次",
                        actions: [
                            makeAction(
                                id: "schedule_workout",
                                title: "设定明天固定运动时段并设提醒",
                                completionStandard: "完成 1 次 ≥20 分钟运动",
                                evidenceGained: "运动节奏可重复"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 3,
                id: "loss_validation",
                name: "减重验证",
                evidenceGained: "体重趋势持续下降",
                stageRisk: "遇到平台期就放弃",
                nextStageCondition: "体重连续 2 周下降",
                gates: [
                    makeGate(
                        id: "sustained_loss",
                        name: "累计减重达目标 30%",
                        stateChange: "从单次下降变成持续下降趋势",
                        actions: [
                            makeAction(
                                id: "target_loss_push",
                                title: "执行已有效的饮食运动组合",
                                completionStandard: "连续 14 天体重呈下降趋势",
                                evidenceGained: "体重持续下降"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 4,
                id: "goal_validation",
                name: "目标验证",
                evidenceGained: "达到目标体重",
                stageRisk: "达标后反弹，没有维持机制",
                nextStageCondition: "体重稳定在目标范围 2 周",
                gates: [
                    makeGate(
                        id: "reach_target",
                        name: milestoneGateName(for: goal),
                        stateChange: "从部分减重变成「\(milestoneGateName(for: goal))」",
                        actions: [
                            makeAction(
                                id: "maintain_plan",
                                title: "执行当前有效方案直到达标",
                                completionStandard: "体重达到目标（\(target)\(metrics.targetUnit ?? "斤")）",
                                evidenceGained: "达到目标体重"
                            ),
                        ]
                    ),
                ]
            ),
        ]
    }

    private static func examScoreEvidenceStages(goal: String, metrics: EvidenceBlueprintMetrics) -> [EvidenceStage] {
        let targetScore = metrics.targetCount ?? 425
        return [
            makeStage(
                order: 1,
                id: "baseline_validation",
                name: "基线验证",
                evidenceGained: "知道当前分数差距",
                gates: [
                    makeGate(
                        id: "mock_score",
                        name: "完成一次模考并得出分数",
                        stateChange: "从未知分数变成有明确模考分数",
                        actions: [
                            makeAction(
                                id: "timed_mock",
                                title: "限时完成一套模考试卷",
                                completionStandard: "得出总分并标出薄弱题型",
                                evidenceGained: "知道当前分数差距"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 2,
                id: "weakness_validation",
                name: "弱项验证",
                evidenceGained: "弱项题型得分达标",
                gates: [
                    makeGate(
                        id: "weakness_improved",
                        name: "弱项题型得分达标",
                        stateChange: "从弱项低分变成该题型得分达到及格线",
                        actions: [
                            makeAction(
                                id: "drill_weakness",
                                title: "针对最弱题型完成 15 道专项练习",
                                completionStandard: "该题型正确率高于基线",
                                evidenceGained: "弱项题型得分达标"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 3,
                id: "score_validation",
                name: "分数验证",
                evidenceGained: "达到目标分数",
                gates: [
                    makeGate(
                        id: "reach_score",
                        name: milestoneGateName(for: goal),
                        stateChange: "从模考分数变成达到 \(targetScore) 分",
                        actions: [
                            makeAction(
                                id: "final_mock",
                                title: "完成一次全真模考",
                                completionStandard: "模考分数 ≥ \(targetScore) 分",
                                evidenceGained: "达到目标分数"
                            ),
                        ]
                    ),
                ]
            ),
        ]
    }

    private static func passiveIncomeEvidenceStages(goal: String) -> [EvidenceStage] {
        [
            makeStage(
                order: 1,
                id: "source_validation",
                name: "来源验证",
                evidenceGained: "存在可产生收入的来源",
                gates: [
                    makeGate(
                        id: "first_income",
                        name: "获得第一笔被动或可持续收入",
                        stateChange: "从 0 收入变成第一笔真实入账",
                        actions: [
                            makeAction(
                                id: "launch_source",
                                title: "上线一个可收费的最小产品/服务",
                                completionStandard: "收到第一笔真实付款",
                                evidenceGained: "存在可产生收入的来源"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 2,
                id: "coverage_validation",
                name: "覆盖验证",
                evidenceGained: "收入可覆盖部分生活开支",
                gates: [
                    makeGate(
                        id: "half_coverage",
                        name: "收入覆盖 50% 生活开支",
                        stateChange: "从第一笔收入变成覆盖一半生活开支",
                        actions: [
                            makeAction(
                                id: "scale_source",
                                title: "复制有效动作扩大收入来源",
                                completionStandard: "月收入覆盖 ≥50% 生活开支",
                                evidenceGained: "收入可覆盖部分生活开支"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 3,
                id: "goal_validation",
                name: "目标验证",
                evidenceGained: "被动收入模式成立",
                gates: [
                    makeGate(
                        id: "full_coverage",
                        name: milestoneGateName(for: goal),
                        stateChange: "从部分覆盖变成「\(milestoneGateName(for: goal))」",
                        actions: [
                            makeAction(
                                id: "sustain_income",
                                title: "维持并验证连续 3 个月收入覆盖",
                                completionStandard: "连续 3 个月收入达到验证目标",
                                evidenceGained: "被动收入模式成立"
                            ),
                        ]
                    ),
                ]
            ),
        ]
    }

    private static func genericEvidenceStages(goal: String, metrics: EvidenceBlueprintMetrics) -> [EvidenceStage] {
        [
            makeStage(
                order: 1,
                id: "hypothesis_validation",
                name: "假设验证",
                evidenceGained: "核心假设被初步验证",
                gates: [
                    makeGate(
                        id: "first_proof",
                        name: "获得第一份验证证据",
                        stateChange: "从仅有目标变成有第一份可核对证据",
                        actions: [
                            makeAction(
                                id: "minimal_test",
                                title: "完成一次最小验证实验",
                                completionStandard: "产出 1 条可核对的结果证据",
                                evidenceGained: "核心假设被初步验证"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 2,
                id: "repeat_validation",
                name: "重复验证",
                evidenceGained: "结果可重复出现",
                gates: [
                    makeGate(
                        id: "repeat_proof",
                        name: "获得第二次相同类型证据",
                        stateChange: "从单次证据变成可重复验证",
                        actions: [
                            makeAction(
                                id: "repeat_test",
                                title: "用相同方法再完成一次验证",
                                completionStandard: "获得与第一次同类型的第二条证据",
                                evidenceGained: "结果可重复出现"
                            ),
                        ]
                    ),
                ]
            ),
            makeStage(
                order: 3,
                id: "goal_validation",
                name: "目标验证",
                evidenceGained: "达成验证目标",
                gates: [
                    makeGate(
                        id: "reach_goal",
                        name: milestoneGateName(for: goal),
                        stateChange: "从部分验证变成「\(milestoneGateName(for: goal))」",
                        actions: [
                            makeAction(
                                id: "final_check",
                                title: "对照验证目标完成最终验收",
                                completionStandard: "所有验收标准可核对通过",
                                evidenceGained: "达成验证目标"
                            ),
                        ]
                    ),
                ]
            ),
        ]
    }

    static func successPath(for blueprint: EvidenceBlueprint) -> [String] {
        blueprint.stages.flatMap { stage in
            stage.gates.map(\.name)
        }
    }

    static func resolveCriticalGap(
        blueprint: EvidenceBlueprint,
        currentPosition: String,
        activeStageIndex: Int
    ) -> EvidenceCriticalGap {
        let normalized = currentPosition.lowercased()
        let activeStage = blueprint.stages.indices.contains(activeStageIndex)
            ? blueprint.stages[activeStageIndex]
            : blueprint.stages.first
        let stageName = activeStage?.name ?? "当前验证"
        let priorityLevel = activeStage?.gates.first?.name ?? "推进当前验证关卡"

        if normalized.contains("无付费") || normalized.contains("没有付费") || normalized.contains("未付费") {
            return EvidenceCriticalGap(
                name: "付费验证",
                reason: "已有产品或体验用户，但还没有付费用户，当前最缺的是验证付费意愿",
                priorityLevelName: "获得第一位付费用户"
            )
        }
        if normalized.contains("体验用户") && !normalized.contains("付费") {
            return EvidenceCriticalGap(
                name: "付费验证",
                reason: "已有体验用户，下一步需要验证他们是否愿意付钱",
                priorityLevelName: "获得第一位付费用户"
            )
        }
        if normalized.contains("已上线") || normalized.contains("上线产品") {
            return EvidenceCriticalGap(
                name: "体验验证",
                reason: "产品已上线，但还缺真实用户走完核心流程的证据",
                priorityLevelName: "获得第一位体验用户"
            )
        }
        if normalized.contains("没有作品") || normalized.contains("无作品") {
            return EvidenceCriticalGap(
                name: "作品验证",
                reason: "技能在积累，但还缺可投递的作品证明",
                priorityLevelName: "完成第一个可展示作品"
            )
        }
        if normalized.contains("没面试") || normalized.contains("无面试") {
            return EvidenceCriticalGap(
                name: "面试验证",
                reason: "内部演练已有基础但市场还没有回应，当前最缺投递与面试机会",
                priorityLevelName: "获得第一次面试机会"
            )
        }
        if normalized.contains("没有收入") || normalized.contains("无收入") || normalized.contains("未变现") {
            return EvidenceCriticalGap(
                name: "报价验证",
                reason: "方向可能有，但还缺第一笔真实收入证据",
                priorityLevelName: "获得第一笔副业收入"
            )
        }

        let position = currentPosition.trimmingCharacters(in: .whitespacesAndNewlines)
        let reason = position.isEmpty
            ? "根据验证目标，当前处于「\(stageName)」，需要先拿到下一份证据"
            : "当前：\(position)。因此最重要的是完成「\(stageName)」"
        return EvidenceCriticalGap(
            name: stageName,
            reason: reason,
            priorityLevelName: priorityLevel
        )
    }

    // MARK: - BlueprintPlanPayload conversion

    static func toBlueprintPlanPayload(
        _ blueprint: EvidenceBlueprint,
        context: BlueprintPlanLocalBuilder.UserContext
    ) -> BlueprintPlanPayload {
        let activeStageIndex = resolvedActiveStageIndex(
            position: context.position,
            stages: blueprint.stages
        )
        let criticalGap = resolveCriticalGap(
            blueprint: blueprint,
            currentPosition: context.position,
            activeStageIndex: activeStageIndex
        )
        let pathMilestones = successPath(for: blueprint)

        var stages: [BlueprintPlanPayload.Stage] = []
        var firstAction: BlueprintPlanPayload.KeyAction?
        var firstLevelId = "level-1"
        var firstActionId = "action-1"
        var levelOrder = 0
        var actionOrder = 0

        for (stageIndex, evidenceStage) in blueprint.stages.enumerated() {
            let status = stageStatus(index: stageIndex, activeIndex: activeStageIndex)
            var levels: [BlueprintPlanPayload.Level] = []

            for (gateIndex, gate) in evidenceStage.gates.enumerated() {
                levelOrder += 1
                let levelId = "level-\(levelOrder)"
                var keyActions: [BlueprintPlanPayload.KeyAction] = []

                for (actionIndex, action) in gate.actions.enumerated() {
                    actionOrder += 1
                    let actionId = "action-\(actionOrder)"
                    let isToday = firstAction == nil
                        && status == "active"
                        && gateIndex == 0
                        && actionIndex == 0

                    let keyAction = BlueprintPlanPayload.KeyAction(
                        id: actionId,
                        title: action.title,
                        why: firstActionWhy(
                            gap: criticalGap,
                            gate: gate,
                            action: action
                        ),
                        steps: actionSteps(
                            action: action,
                            obstacle: context.obstacle,
                            minutes: action.estimatedMinutes
                        ),
                        estimatedMinutes: action.estimatedMinutes,
                        doneStandard: "完成标准：\(action.completionStandard)；获得证据：\(action.evidenceGained)",
                        canStartToday: isToday
                    )

                    if firstAction == nil {
                        firstAction = keyAction
                        firstLevelId = levelId
                        firstActionId = actionId
                    }
                    keyActions.append(keyAction)
                }

                levels.append(
                    BlueprintPlanPayload.Level(
                        id: levelId,
                        name: gate.name,
                        goal: "状态变化：\(gate.stateChange)",
                        whyImportant: "完成后获得证据：\(evidenceStage.evidenceGained)",
                        status: levelStatus(stageStatus: status, levelOffset: gateIndex),
                        passStandard: gate.stateChange,
                        estimatedDays: gateIndex == 0 ? 2 : 3,
                        keyActions: keyActions
                    )
                )
            }

            stages.append(
                BlueprintPlanPayload.Stage(
                    id: "stage-\(stageIndex + 1)",
                    name: evidenceStage.name,
                    goal: "获得证据：\(evidenceStage.evidenceGained)",
                    whyImportant: "从当前位置到「\(context.goal)」还缺这份证据",
                    status: status,
                    progress: status == "completed" ? 100 : (status == "active" ? 15 : 0),
                    passStandard: evidenceStage.evidenceGained,
                    levels: levels
                )
            )
        }

        let today = firstAction ?? BlueprintPlanPayload.KeyAction(
            id: "action-1",
            title: "完成一次最小验证实验",
            why: "当前最大缺口是「\(criticalGap.name)」：\(criticalGap.reason)",
            steps: ["明确要验证什么", "花 15 分钟执行", "写下获得了什么证据"],
            estimatedMinutes: min(15, context.dailyMinutes),
            doneStandard: "完成标准：产出 1 条可核对证据；获得证据：核心假设被初步验证",
            canStartToday: true
        )

        let activeStage = blueprint.stages.indices.contains(activeStageIndex)
            ? blueprint.stages[activeStageIndex]
            : blueprint.stages.first

        let todayEvidence = today.doneStandard.components(separatedBy: "获得证据：").last?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "可核对的新证据"

        let verificationPath = BlueprintPlanPayload.VerificationPath(
            successPath: pathMilestones,
            criticalGapName: criticalGap.name,
            criticalGapReason: criticalGap.reason,
            nextVerificationAction: today.title,
            nextVerificationWhy: today.why,
            currentPriorityLevel: criticalGap.priorityLevelName,
            currentStageRisk: activeStage?.stageRisk ?? "",
            nextStageCondition: activeStage?.nextStageCondition ?? ""
        )

        return BlueprintPlanPayload(
            territory: BlueprintPlanPayload.Territory(
                name: context.territory,
                finalGoal: context.goal,
                currentPosition: context.position,
                mainObstacle: context.obstacle,
                dailyTime: context.dailyTime,
                summary: "当前最大缺口：\(criticalGap.name)。\(criticalGap.reason)",
                currentStageName: activeStage?.name ?? "当前验证",
                nextStep: "下一验证动作：\(today.title)"
            ),
            verificationPath: verificationPath,
            stages: stages,
            todayFirstFlag: BlueprintPlanPayload.TodayFirstFlag(
                title: today.title,
                why: today.why,
                afterCompletion: todayEvidence,
                steps: today.steps,
                estimatedMinutes: today.estimatedMinutes,
                doneStandard: today.doneStandard,
                sourceLevelId: firstLevelId,
                sourceActionId: firstActionId
            )
        )
    }

    private static func firstActionWhy(
        gap: EvidenceCriticalGap,
        gate: EvidenceGate,
        action: MinimalVerificationAction
    ) -> String {
        "当前最大缺口是「\(gap.name)」：\(gap.reason)。本步为了获得「\(gate.name)」的证据：\(action.evidenceGained)"
    }

    // MARK: - Helpers

    private static func resolvedActiveStageIndex(position: String, stages: [EvidenceStage]) -> Int {
        let normalized = position.lowercased()
        if let index = stages.firstIndex(where: { stage in
            normalized.contains(stage.name.lowercased())
                || normalized.contains("阶段\(stage.order)")
                || normalized.contains("阶段 \(stage.order)")
        }) {
            return index
        }
        return 0
    }

    private static func stageStatus(index: Int, activeIndex: Int) -> String {
        if index < activeIndex { return "completed" }
        if index == activeIndex { return "active" }
        return "locked"
    }

    private static func levelStatus(stageStatus: String, levelOffset: Int) -> String {
        switch stageStatus {
        case "completed": return "completed"
        case "active": return levelOffset == 0 ? "active" : "locked"
        default: return "locked"
        }
    }

    private static func actionSteps(
        action: MinimalVerificationAction,
        obstacle: String,
        minutes: Int
    ) -> [String] {
        var steps = [
            "明确本步要获得的证据：\(action.evidenceGained)",
            "花 \(minutes) 分钟执行「\(action.title)」",
            "对照完成标准验收：\(action.completionStandard)",
        ]
        if !obstacle.isEmpty {
            steps.append("留意是否被「\(compactTitle(obstacle, maxLength: 16))」阻碍")
        }
        return steps
    }

    private static func summarySentence(
        context: BlueprintPlanLocalBuilder.UserContext,
        activeStage: String,
        criticalGap: EvidenceCriticalGap
    ) -> String {
        "围绕验证目标「\(context.goal)」排好了证据路径。当前最缺：\(criticalGap.name)（\(criticalGap.reason)）。重点关卡：\(criticalGap.priorityLevelName)。"
    }

    private static func makeContext(from input: BlueprintPlanInput) -> BlueprintPlanLocalBuilder.UserContext {
        BlueprintPlanLocalBuilder.makeUserContext(from: input)
    }

    private static func makeStage(
        order: Int,
        id: String,
        name: String,
        evidenceGained: String,
        stageRisk: String? = nil,
        nextStageCondition: String? = nil,
        gates: [EvidenceGate]
    ) -> EvidenceStage {
        EvidenceStage(
            id: id,
            order: order,
            name: name,
            evidenceGained: evidenceGained,
            stageRisk: stageRisk ?? "若本阶段无法获得「\(evidenceGained)」，后续证据链无法启动",
            nextStageCondition: nextStageCondition ?? "已获得：\(evidenceGained)",
            gates: gates
        )
    }

    private static func makeGate(
        id: String,
        name: String,
        stateChange: String,
        actions: [MinimalVerificationAction]
    ) -> EvidenceGate {
        EvidenceGate(id: id, name: name, stateChange: stateChange, actions: actions)
    }

    private static func makeAction(
        id: String,
        title: String,
        completionStandard: String,
        evidenceGained: String,
        estimatedMinutes: Int = 15
    ) -> MinimalVerificationAction {
        MinimalVerificationAction(
            id: id,
            title: title,
            completionStandard: completionStandard,
            evidenceGained: evidenceGained,
            estimatedMinutes: estimatedMinutes
        )
    }

    private static func activityIcon(for index: Int) -> String {
        let icons = [
            "flag.fill",
            "checkmark.seal.fill",
            "person.2.fill",
            "chart.line.uptrend.xyaxis",
            "sparkles",
        ]
        return icons[index % icons.count]
    }

    private static func compactTitle(_ text: String, maxLength: Int) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > maxLength else { return trimmed }
        return String(trimmed.prefix(maxLength - 1)) + "…"
    }

    private static func containsAny(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.localizedCaseInsensitiveContains($0) }
    }

    private static func firstMatch(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(
                in: text,
                range: NSRange(text.startIndex ..< text.endIndex, in: text)
              ),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text)
        else { return nil }
        return String(text[range])
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
