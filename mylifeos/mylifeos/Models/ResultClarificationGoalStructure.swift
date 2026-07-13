//
//  ResultClarificationGoalStructure.swift
//  mylifeos
//
//  方向型 / 目标型 / 细节型 + 方向分流节点 / 组成确认节点。
//

import Foundation

enum ResultClarificationGoalStructure {

    enum Kind: String, Codable, Equatable {
        case direction = "direction"
        case target = "target"
        case detail = "detail"
    }

    enum InteractionNode: String, Codable, Equatable {
        case directionBranch = "direction_branch"
        case componentNode = "component_node"
    }

    /// 嵌入结果澄清 AI 系统提示词（rolePrompt 核心段）
    static let systemPromptSection = """
    RMP结果澄清AI —— 目标结构识别规则

    核心原则
    结果澄清AI首先判断用户输入属于：
    A. direction_goal — 用户还没确定走哪条路
    B. target_goal — 用户已说出明确终点
    C. detail_goal — 用户已给出可量化/可验收的具体结果

    在进入目标确认模式之前，必须先做【方向节点检测】：
    - direction_branch（方向分流节点）：候选项互斥，用户只能选一条路线
      示例：考公上岸 → 国考/省考/事业编/选调；考证 → 不同证书类型；创业 → 开店/电商/自媒体
      输出：A/B/C/D 方向选择 + E 以上都不是
    - component_node（组成确认节点）：候选项均需完成，非互斥
      示例：成为健身教练 → 资格/能力/经验/客户；考研上岸 → 初试/复试/录取
      输出：✓ 组成部分 + A是 B调整

    禁止把 direction_branch 当成 component_node。
    禁止把 component_node 当成 direction_branch。

    ⸻
    方向分流模式（direction_branch）
    定义：互斥路线，用户最终只会选其中一条。
    输出：当你说【XXX】时，你更接近：A … B … C … D … E 以上都不是

    ⸻
    组成确认模式（component_node）
    定义：目标结构，缺少任一组成部分都可能无法达成。
    输出：我理解你的目标是：XXX。通常包含：✓… 请确认 A是 B调整

    ⸻
    细节型（detail_goal）
    输出：达成标准确认（连续7天/30天/工作日/自定义）

    ⸻
    禁止规则（属于验证目标/蓝图/行动模块，不属于结果澄清）：
    服务定位、客户来源、交付流程、学习计划、清单、打卡、复盘、话术、
    具体步骤、设置闹钟、制定计划、沟通模板、执行路径 等。
    """

    static let executionForbiddenTerms: [String] = [
        "服务定位", "客户来源", "交付流程", "学习计划", "预算安排", "时间安排",
        "话术", "清单", "打卡", "复盘", "每天做什么", "具体步骤", "行动方案",
        "模考计划", "复习计划", "背诵计划", "训练计划", "饮食计划", "沟通话术",
        "回应话术", "选品", "上架", "出摊地点", "获客", "设置闹钟", "制定计划",
        "沟通模板", "执行路径", "找资料", "准备材料", "写简历", "约时间",
    ]

    static func detect(userInput: String) -> Kind {
        let text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = text.lowercased()

        if isDetailGoal(corpus) { return .detail }
        if isTargetGoal(text: text, corpus: corpus) { return .target }
        if isDirectionGoal(corpus) { return .direction }

        if ResultClarificationSpecificGoalEngine.detect(userInput: text)?.isSpecificGoal == true {
            if corpus.contains("上线") || corpus.contains("报告") { return .target }
            return .detail
        }
        if ResultClarificationClassifier.isConcreteResult(text) {
            if corpus.contains("上线") || corpus.contains("app") { return .detail }
            return .detail
        }
        return .direction
    }

    static func apply(to classification: inout ResultClarificationClassifier.Classification) {
        let corpus = classification.originalInput.lowercased()

        if let deposit = savingsDepositLabel(from: corpus) {
            classification.goalStructureType = Kind.target.rawValue
            classification.interactionNodeType = InteractionNode.componentNode.rawValue
            classification.candidateResults = [
                deposit,
                "建立应急储备金",
                "达成储蓄里程碑",
                "实现可验证的财务缓冲",
            ]
            classification.recommendedResult = deposit
            classification.needsClarification = true
            classification.canProceed = false
            classification.recommendationReason = "组成确认：存款目标需确认可验证金额，禁止仅追问时间周期。"
            if classification.primaryCategory.isEmpty || classification.primaryCategory == "人生方向" {
                classification.primaryCategory = "财富"
            }
            return
        }

        if classification.matchedCaseReason.contains("SPECIFIC_GOAL"),
           savingsDepositLabel(from: corpus) != nil {
            return
        }

        let kind = detect(userInput: classification.originalInput)
        classification.goalStructureType = kind.rawValue

        switch kind {
        case .target:
            let label = goalLabel(from: classification.originalInput)
            let components = targetComponents(
                userInput: classification.originalInput,
                category: classification.primaryCategory,
                fallback: classification.candidateResults
            )
            if isDirectionBranch(candidates: components, userInput: classification.originalInput) {
                classification.interactionNodeType = InteractionNode.directionBranch.rawValue
                classification.goalStructureType = Kind.direction.rawValue
                classification.candidateResults = components
                classification.recommendedResult = label
                classification.needsClarification = true
                classification.canProceed = false
                classification.recommendationReason = "方向分流：互斥路线供用户选择一项，禁止进入组成确认。"
                classification.clarificationQuestion = "请选择你更接近哪一种路线。"
            } else {
                classification.interactionNodeType = InteractionNode.componentNode.rawValue
                classification.candidateResults = components
                classification.recommendedResult = label
                classification.needsClarification = true
                classification.canProceed = false
                classification.recommendationReason = "组成确认：展示目标结构并请用户确认，禁止把组成部分当作互斥方向。"
                classification.clarificationQuestion = "请确认这是否就是你的目标。"
            }
        case .detail:
            classification.interactionNodeType = ""
            let label = goalLabel(from: classification.originalInput)
            let standards = detailStandards(for: classification.originalInput, fallback: classification.candidateResults)
            classification.candidateResults = standards
            classification.recommendedResult = label
            classification.needsClarification = !ResultClarificationClassifier.isConcreteResult(classification.originalInput)
            classification.canProceed = ResultClarificationClassifier.isConcreteResult(classification.originalInput)
            classification.recommendationReason = "细节型：确认达成标准，禁止输出执行方法。"
        case .direction:
            let candidates = directionBranchCandidates(
                userInput: classification.originalInput,
                category: classification.primaryCategory,
                fallback: classification.candidateResults
            )
            if isDirectionBranch(candidates: candidates, userInput: classification.originalInput) {
                classification.interactionNodeType = InteractionNode.directionBranch.rawValue
                if candidates.count >= 2 {
                    classification.candidateResults = candidates
                }
            } else {
                classification.interactionNodeType = ""
            }
            classification.recommendationReason = classification.recommendationReason.isEmpty
                ? "方向型：提供互斥方向供用户选择。"
                : classification.recommendationReason
        }
    }

    static func buildReply(classification: ResultClarificationClassifier.Classification) -> String? {
        if classification.interactionNodeType == InteractionNode.directionBranch.rawValue {
            return buildDirectionBranchReply(classification: classification)
        }
        let kind = Kind(rawValue: classification.goalStructureType) ?? detect(userInput: classification.originalInput)
        switch kind {
        case .target:
            guard classification.interactionNodeType == InteractionNode.componentNode.rawValue else { return nil }
            return buildTargetConfirmReply(classification: classification)
        case .detail:
            return buildDetailStandardReply(classification: classification)
        case .direction:
            return nil
        }
    }

    /// 组成确认后的聚焦候选项（来自目标结构，不查案例库决策）
    static func componentItems(for userInput: String) -> [String] {
        let effective = ResultClarificationClassifier.extractEffectiveUserInput(userInput)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let input = effective.isEmpty ? userInput : effective
        let classification = ResultClarificationClassifier.classify(userInput: input)
        return targetComponents(
            userInput: input,
            category: classification.primaryCategory,
            fallback: classification.candidateResults
        )
    }

    // MARK: - Direction branch detection

    static func isDirectionBranch(candidates: [String], userInput: String) -> Bool {
        let opts = candidates
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }
        guard opts.count >= 2 else { return false }

        let corpus = userInput.lowercased()

        if isForcedComponentInput(corpus) { return false }

        if isForcedDirectionBranchInput(corpus) { return true }

        if isComponentPipeline(opts) { return false }

        if matchesMutualExclusiveRoutes(opts) { return true }

        if opts.allSatisfy({ $0.contains("录取") }) {
            let prefixes = Set(opts.map { $0.replacingOccurrences(of: "录取", with: "").trimmingCharacters(in: .whitespaces) })
            if prefixes.count >= 2 { return true }
        }

        return false
    }

    static func isForcedDirectionBranchInput(_ corpus: String) -> Bool {
        if corpus.contains("具体是") { return false }
        let bareAdmission = ["录取", "我要录取", "我想录取", "想要录取"]
        if bareAdmission.contains(where: { corpus == $0 || corpus.hasSuffix($0) }) { return true }
        let markers = [
            "考公上岸", "考公", "考编上岸", "考证", "拿证",
            "我想创业", "我要创业", "我想做副业", "我想赚钱", "我想做自由职业",
        ]
        if markers.contains(where: { corpus.contains($0) }) {
            if corpus.contains("考研") && corpus.contains("上岸") { return false }
            if corpus.contains("成为") { return false }
            if corpus.contains("开咖啡店") || corpus.contains("开咖啡") || corpus.contains("开花店") { return false }
            return true
        }
        if corpus.contains("录取") && !corpus.contains("考研") && !corpus.contains("考公") {
            return true
        }
        return false
    }

    private static func isForcedComponentInput(_ corpus: String) -> Bool {
        let markers = [
            "成为健身教练", "健身教练", "考研上岸", "开咖啡店", "开咖啡", "开花店", "开网店",
            "开线下店", "开线下", "线下店",
            "验证目标ai", "完成验证目标",
            "成为程序员", "成为教师", "成为老师", "成为律师", "成为医生", "成为设计师",
            "成为心理咨询师", "知识博主", "咨询顾问", "私人教练", "独立开发者", "短视频博主",
            "外贸soho", "做老板", "创业成功", "自由摄影师", "自由撰稿人", "做跨境电商",
        ]
        if markers.contains(where: { corpus.contains($0) }) { return true }
        if corpus.contains("想当") || corpus.contains("想做") || corpus.contains("成为") {
            let roles = [
                "老师", "律师", "医生", "程序员", "产品经理", "设计师", "教练", "主播",
                "护士", "厨师", "翻译", "顾问", "博主",
            ]
            if roles.contains(where: { corpus.contains($0) }) { return true }
        }
        return false
    }

    private static func isComponentPipeline(_ opts: [String]) -> Bool {
        let lowered = opts
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }
        if lowered.count >= 2, lowered.allSatisfy({ $0.contains("录取") }) {
            let prefixes = Set(lowered.map { $0.replacingOccurrences(of: "录取", with: "").trimmingCharacters(in: .whitespaces) })
            if prefixes.count >= 2 { return false }
        }

        let pipelineStages = [
            "报名成功", "报名", "通过考试", "拿到证书", "用于求职",
            "初试过线", "初试", "专业课", "专业课达标", "复试通过", "复试", "成功录取", "录取",
            "资格", "训练", "带课", "带练", "客户资源", "岗位或客户",
            "开店准备", "产品体系", "稳定客流", "门店盈利", "店铺类型",
        ]
        let hits = opts.filter { opt in
            pipelineStages.contains { stage in opt.contains(stage) || stage.contains(opt) }
        }
        return hits.count >= 3
    }

    private static func matchesMutualExclusiveRoutes(_ opts: [String]) -> Bool {
        let routeGroups: [[String]] = [
            ["国考", "省考", "事业编", "选调"],
            ["教师资格", "教资", "cpa", "法考", "心理", "会计", "法律职业", "其他证书"],
            ["开店", "电商", "自媒体", "咨询", "内容", "服务", "线下", "线上"],
            ["上班", "自由职业", "创业", "投资", "副业", "接单"],
            ["考研上岸", "考公上岸", "考编", "事业编上岸"],
            ["教资拿证", "cpa拿证", "法考取证", "计算机二级"],
        ]
        for group in routeGroups {
            var matched = 0
            for route in group where opts.contains(where: { $0.contains(route) }) {
                matched += 1
            }
            if matched >= 2 { return true }
        }
        let passTypes = opts.filter { $0.contains("通过") && !$0.contains("通过考试") }
        if passTypes.count >= 2 {
            let stems = Set(passTypes.map { $0.replacingOccurrences(of: "通过", with: "") })
            if stems.count >= 2 { return true }
        }
        return false
    }

    private static func directionBranchCandidates(
        userInput: String,
        category: String,
        fallback: [String]
    ) -> [String] {
        let corpus = userInput.lowercased()
        if ResultClarificationClassifier.isVagueAbstractGoal(corpus) {
            return ResultClarificationClassifier.vagueAbstractDirectionCandidates(for: corpus)
        }
        if corpus.contains("证") && !corpus.contains("教资") && !corpus.contains("法考")
            && !corpus.contains("cpa") && !corpus.contains("热门") {
            return ["职业资格证", "技能证书", "语言证书", "行业证书"]
        }
        if corpus.contains("热门") && corpus.contains("证") {
            return ["教师资格证", "法考证书", "CPA证书", "语言类证书"]
        }
        if corpus.contains("考证") || corpus.contains("考个证") || corpus.contains("考证书") {
            return ["职业资格证", "技能证书", "语言证书", "行业证书"]
        }
        if corpus.contains("出国") {
            return ["留学申请", "海外工作签", "语言考试", "移民规划"]
        }
        if corpus.contains("改善关系") || corpus.contains("修复关系") {
            return ["改善沟通", "建立边界", "修复信任", "调整相处方式"]
        }
        if corpus.contains("提升学历") {
            return ["考研", "自考", "成考", "留学"]
        }
        if corpus.contains("创业") {
            return ["开店", "电商", "自媒体", "咨询服务"]
        }
        let preset = ResultClarificationCaseLibrary.focusedCandidates(
            primaryCategory: category,
            userInput: userInput,
            limit: 4
        ).filter { !containsExecutionTerm($0) }
        if preset.count >= 2 { return Array(preset.prefix(4)) }
        let cleaned = fallback.filter { !containsExecutionTerm($0) }
        if cleaned.count >= 2 { return Array(cleaned.prefix(4)) }
        return []
    }

    // MARK: - Detection

    private static func isDetailGoal(_ corpus: String) -> Bool {
        if savingsDepositLabel(from: corpus) != nil { return false }

        let targetFirst = [
            "成为", "考上", "考取", "上岸", "结婚", "出版", "获得", "买", "完成", "录取",
        ]
        if targetFirst.contains(where: { corpus.contains($0) }) { return false }

        let detailSignals = [
            "每天", "每周", "每月", "连续", "小时", "分钟", "点前", "点后",
            "万", "元", "kg", "斤", "%", "用户", "粉丝", "留存", "付费",
        ]
        if detailSignals.contains(where: { corpus.contains($0) }) { return true }
        return corpus.range(of: #"\d+"#, options: .regularExpression) != nil
    }

    private static func isTargetGoal(text: String, corpus: String) -> Bool {
        if savingsDepositLabel(from: corpus) != nil { return true }

        let directionDo = ["自由职业", "副业", "电商", "提升自己", "变优秀", "找方向", "赚钱", "挣钱"]
        if directionDo.contains(where: { corpus.contains($0) }) && !corpus.contains("成为") {
            return false
        }
        if corpus.contains("考证") || (corpus.contains("拿证") && !corpus.contains("教资") && !corpus.contains("cpa")) {
            return false
        }
        if corpus.contains("创业") && !corpus.contains("成为") {
            if corpus.contains("具体是") && (corpus.contains("开") || corpus.contains("店")) {
                return true
            }
            return false
        }

        let targetMarkers = [
            "成为", "考上", "考取", "进入", "获得", "买", "出版", "创建", "结婚",
            "移民", "留学", "上岸", "录取", "脱单", "找对象", "开花店", "开咖啡店",
            "开网店", "开线下店", "线下店", "直播带货", "当律师", "当老师", "当医生", "做律师", "做老师",
            "完成", "值得", "信任", "少吵架", "分期", "说到做到", "有底气", "有方向感",
            "上线", "报告", "吵架", "创业成功", "短视频博主", "咨询顾问", "跨境电商",
            "自由摄影师", "自由撰稿人", "做跨境",
        ]
        if targetMarkers.contains(where: { corpus.contains($0) }) { return true }
        if corpus.contains("开店") || corpus.contains("开一个小店") || corpus.contains("线下店") { return true }
        if corpus.contains("减肥") && (corpus.contains("斤") || corpus.contains("kg")) { return true }
        return false
    }

    private static func isDirectionGoal(_ corpus: String) -> Bool {
        if corpus.contains("创业成功") || corpus.contains("财富自由") || corpus.contains("财务自由") {
            return false
        }
        let markers = [
            "赚钱", "挣钱", "发财", "副业", "创业", "自由职业", "提升自己", "提升自我",
            "找方向", "不知道做什么", "不知道干什么", "换工作", "学技能", "变优秀",
            "自由", "选择权", "未来规划", "发展", "成长", "提高英语", "学英语",
            "做自由职业", "抽象", "成功", "优秀", "翻身", "考证", "拿证",
        ]
        return markers.contains(where: { corpus.contains($0) })
    }

    // MARK: - Reply builders

    private static func buildDirectionBranchReply(
        classification: ResultClarificationClassifier.Classification
    ) -> String {
        let label = goalLabel(from: classification.originalInput)
        let options = classification.candidateResults.prefix(4)
        let letters = ["A", "B", "C", "D"]
        let lines = options.enumerated().map { idx, opt in
            "\(letters[idx]) \(opt)"
        }.joined(separator: "\n")
        return """
        当你说【\(label)】时，你更接近：
        \(lines.isEmpty ? "A 补充一个方向\nB 换一个方向\nC 自定义描述\nD 重新描述目标" : lines)
        E 以上都不是
        """
    }

    private static func buildTargetConfirmReply(
        classification: ResultClarificationClassifier.Classification
    ) -> String {
        let label = goalLabel(from: classification.originalInput)
        let components = classification.candidateResults.prefix(4)
        let bullets = components.map { "✓ \($0)" }.joined(separator: "\n")
        return """
        我理解你的目标是：\(label)。
        这个目标通常包含：
        \(bullets.isEmpty ? "✓ 可验证的结果组成部分" : bullets)

        请确认：
        A 是，这就是我的目标
        B 不是，我想调整
        """
    }

    private static func buildDetailStandardReply(
        classification: ResultClarificationClassifier.Classification
    ) -> String {
        let label = goalLabel(from: classification.originalInput)
        let options = classification.candidateResults.prefix(4)
        let letters = ["A", "B", "C", "D"]
        let lines = options.enumerated().map { idx, opt in
            "\(letters[idx]) \(opt)"
        }.joined(separator: "\n")
        return """
        我理解你的目标是：\(label)。
        请确认达成标准：
        \(lines.isEmpty ? "A 连续7天达成\nB 连续30天达成\nC 工作日达成\nD 自定义标准" : lines)
        """
    }

    private static func goalLabel(from input: String) -> String {
        var s = input.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望", "目标是", "计划"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s.isEmpty ? input : s
    }

    private static func targetComponents(
        userInput: String,
        category: String,
        fallback: [String]
    ) -> [String] {
        let corpus = userInput.lowercased()
        if corpus.contains("完成") && (corpus.contains("ai") || corpus.contains("模块") || corpus.contains("定位")) {
            return defaultTargetComponents(for: userInput)
        }

        let mapped = mapTargetComponents(userInput: userInput)
        if !mapped.isEmpty { return mapped }

        let preset = ResultClarificationCaseLibrary.focusedCandidates(
            primaryCategory: category,
            userInput: userInput,
            limit: 4
        ).filter { !containsExecutionTerm($0) }
        if preset.count >= 2 {
            return Array(preset.prefix(4))
        }
        let cleaned = fallback.filter { !containsExecutionTerm($0) }
        if cleaned.count >= 2 { return Array(cleaned.prefix(4)) }
        return defaultTargetComponents(for: userInput)
    }

    private static func mapTargetComponents(userInput: String) -> [String] {
        let corpus = userInput.lowercased()
        if corpus.contains("要不要结婚") {
            return ["结婚准备", "关系稳定性", "经济条件", "个人意愿"]
        }
        if corpus.contains("程序员") {
            return [
                "掌握核心编程语言与框架",
                "完成可展示项目作品",
                "获得面试或录用机会",
                "稳定胜任目标岗位",
            ]
        }
        if corpus.contains("老师") || corpus.contains("教师") {
            return [
                "通过教资笔试与面试",
                "完成试讲或教学实践",
                "获得教师岗位或编制机会",
                "稳定胜任教学岗位",
            ]
        }
        if corpus.contains("律师") {
            return ["通过法考", "完成实习", "获得执业资格", "稳定执业或入职"]
        }
        if corpus.contains("医生") {
            return ["完成规培", "通过执业考试", "获得临床岗位", "稳定胜任医疗岗位"]
        }
        if corpus.contains("知识博主") || corpus.contains("短视频博主") {
            return [
                "明确内容定位与受众",
                "建立稳定内容输出",
                "获得粉丝或流量增长",
                "实现内容变现或影响力",
            ]
        }
        if corpus.contains("咨询顾问") {
            return ["明确咨询领域", "积累成功案例", "获得稳定客户", "建立可验证口碑"]
        }
        if corpus.contains("私人教练") || corpus.contains("健身教练") {
            return [
                "获得相关资格或认证",
                "具备训练指导能力",
                "获得实际带练经验",
                "获得稳定客户",
            ]
        }
        if corpus.contains("独立开发者") {
            return ["完成可用产品", "获得首批用户", "产生第一笔收入", "形成可持续产品模式"]
        }
        if corpus.contains("考研") && corpus.contains("上岸") {
            return ["初试过线", "专业课达标", "复试通过", "成功录取"]
        }
        if corpus.contains("985") || corpus.contains("211") {
            return ["考研考上", "考公考上", "考试考上", "目标考试考上"]
        }
        if corpus.contains("攒") && corpus.contains("结婚") {
            return ["订婚", "领证", "举办婚礼", "建立家庭"]
        }
        if corpus.contains("分期") && (corpus.contains("不再") || corpus.contains("不买")) {
            return ["分期次数减少", "延迟消费", "全款消费", "月支出控制"]
        }
        if corpus.contains("优秀") && corpus.contains("成为") {
            return ["收入更高", "事业有成果", "能力可证明", "生活更稳定"]
        }
        if corpus.contains("厉害") && corpus.contains("成为") {
            return ["收入更高", "事业有成果", "能力可证明", "生活更稳定"]
        }
        if corpus.contains("有价值") && corpus.contains("成为") {
            return ["财富收入", "作品价值", "社会贡献", "当前主线"]
        }
        if corpus.contains("方向感") && corpus.contains("成为") {
            return ["当前主线", "职业方向", "生活方向", "关系方向"]
        }
        if corpus.contains("心理") && corpus.contains("咨询师") {
            return [
                "完成系统培训",
                "通过资质认证",
                "完成督导实践",
                "获得执业许可",
            ]
        }
        if corpus.contains("开咖啡") || corpus.contains("咖啡店") {
            return ["完成选址", "筹备资金", "获得稳定客流", "实现门店盈利"]
        }
        if corpus.contains("开线下店") || corpus.contains("线下店") {
            return ["明确店铺类型", "完成开店准备", "获得稳定客流", "实现门店盈利"]
        }
        if corpus.contains("验证目标") && corpus.contains("ai") {
            return ["核心功能完成", "准确率达标", "可交付验证", "用户可验证"]
        }
        if corpus.contains("内容定位") || corpus.contains("个人ip定位") {
            return ["建立个人IP定位", "明确内容方向", "获得稳定受众", "实现内容变现"]
        }
        if corpus.contains("家庭") && corpus.contains("少吵架") {
            return ["减少争吵", "增加沟通", "增加陪伴", "获得理解"]
        }
        if corpus.contains("数据分析") && corpus.contains("报告") {
            return ["明确分析主题", "完成数据收集", "形成分析结论", "输出可用报告"]
        }
        return []
    }

    private static func defaultTargetComponents(for userInput: String) -> [String] {
        var label = goalLabel(from: userInput)
        while label.hasPrefix("完成") {
            label = String(label.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if label.isEmpty { label = goalLabel(from: userInput) }
        return [
            "完成\(label)所需的核心能力",
            "获得\(label)所需的关键资源",
            "积累\(label)所需的实际经验",
            "达到\(label)的可验证结果",
        ]
    }

    private static func detailStandards(for userInput: String, fallback: [String]) -> [String] {
        let corpus = userInput.lowercased()
        if corpus.contains("专注") && corpus.contains("小时") {
            if let h = firstNumber(in: corpus) {
                return [
                    "连续7天每天专注\(h)小时",
                    "连续30天每天专注\(h)小时",
                    "工作日每天专注\(h)小时",
                    "每周累计\(h * 5)小时专注",
                ]
            }
        }
        if corpus.contains("存") && corpus.contains("万") {
            if let deposit = savingsDepositLabel(from: corpus) {
                return ["6个月内\(deposit)", "12个月内\(deposit)", "24个月内\(deposit)", "自定义时间\(deposit)"]
            }
            return ["6个月内达成", "12个月内达成", "24个月内达成", "自定义时间达成"]
        }
        if corpus.contains("减") && (corpus.contains("kg") || corpus.contains("斤")) {
            return ["8周内达成", "12周内达成", "16周内达成", "自定义周期达成"]
        }
        if corpus.contains("复盘") || corpus.contains("回顾") {
            return ["连续7天方向回顾", "连续30天方向回顾", "连续90天方向回顾", "自定义周期回顾"]
        }
        let cleaned = fallback.filter { !containsExecutionTerm($0) }
        if cleaned.count >= 2 { return Array(cleaned.prefix(4)) }
        return [
            "连续7天达成",
            "连续30天达成",
            "工作日达成",
            "自定义标准",
        ]
    }

    private static func firstNumber(in corpus: String) -> Int? {
        guard let match = corpus.range(of: #"\d+"#, options: .regularExpression) else { return nil }
        return Int(corpus[match])
    }

    static func containsExecutionTerm(_ text: String) -> Bool {
        let lower = text.lowercased()
        return executionForbiddenTerms.contains { lower.contains($0.lowercased()) }
    }

    private static func savingsDepositLabel(from corpus: String) -> String? {
        guard corpus.contains("存") || corpus.contains("存款") else { return nil }
        guard let match = corpus.range(of: #"(\d+)\s*万"#, options: .regularExpression) else { return nil }
        let amount = String(corpus[match]).replacingOccurrences(of: "万", with: "").trimmingCharacters(in: .whitespaces)
        guard let value = Int(amount), value > 0 else { return nil }
        return "存款\(value)万元"
    }
}
