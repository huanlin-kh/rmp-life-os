//
//  ResultClarificationResultCandidateGenerator.swift
//  mylifeos
//
//  二次诊断后的结果候选生成器：诊断器发现「不够清楚」，本模块提供「往哪清楚」。
//  只生成更接近结果句的候选，禁止执行步骤 / 验证目标 / 行动方案。
//

import Foundation

enum ResultClarificationResultCandidateGenerator {

    struct CandidatePlan: Equatable {
        let gapLabel: String
        let questionLead: String
        let options: [String]
        let nextAction: String
        let patternId: String
    }

    /// 「以上都不是」后的缺口递进兜底菜单
    static let gapFallbackOptions: [String] = [
        "我自己输入想要的结果",
        "换一组候选",
        "回到上一步",
        "暂时使用当前结果",
    ]

    // MARK: - Public

    /// 根据合成后的 currentNode 生成下一层结果候选（alternateSet>0 时换一组）
    static func generate(
        currentNode: String,
        context: ResultClarificationNextStepMap.FollowUpContext,
        alternateSet: Int = 0
    ) -> CandidatePlan? {
        let node = currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !node.isEmpty else { return nil }

        let lower = node.lowercased()
        let set = max(0, alternateSet)

        if lower.contains("达到目标体重") || lower.contains("目标体重") {
            return CandidatePlan(
                gapLabel: "体重标准不清",
                questionLead: "你想把体重目标细化到哪个标准？",
                options: ["减重5斤", "减重10斤", "体脂下降", "形成稳定运动/饮食习惯"],
                nextAction: "澄清体重结果标准",
                patternId: "weak_weight_result_direct"
            )
        }

        if let plan = matchAbstractOutcomeShell(node: node, lower: lower) {
            return plan
        }

        if let plan = matchLongTermDream(node: node, lower: lower) {
            return plan
        }

        if let plan = matchWeakWeightResult(node: node, lower: lower, alternateSet: set) {
            return plan
        }

        if let plan = matchInitialWishDrillDown(node: node, context: context, alternateSet: set) {
            return plan
        }

        if let plan = matchMoneyDirectionBranch(node: node, lower: lower, alternateSet: set) {
            return plan
        }

        if let library = ResultClarificationPrimaryDomainLibrary.plan(
            userInput: context.initialWish,
            currentNode: node,
            alternateSet: set
        ), shouldUsePrimaryDomainLibrary(for: node, library: library, context: context) {
            return CandidatePlan(
                gapLabel: library.gapLabel,
                questionLead: library.questionLead,
                options: library.options,
                nextAction: library.nextAction,
                patternId: library.patternId
            )
        }

        if let plan = matchIncomeType(node: node, lower: lower, context: context, alternateSet: set) {
            return plan
        }
        if let plan = matchExamScore(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchEnglishJob(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchCareerSuccess(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchProveSelf(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchFreelanceDirection(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchBrandResult(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchIdentityOutcome(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchInfluenceResult(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchPurposeOutcome(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchWeakSpecificGoalDirection(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchWeakWealthResult(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchWeakRecognition(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchWeakCapability(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchWeakOpportunity(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchBeautyAppearance(node: node, lower: lower, alternateSet: set) {
            return plan
        }
        if let plan = matchPendingIncomeResult(node: node, lower: lower, alternateSet: set) {
            return plan
        }

        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: node) { return nil }
        return nil
    }

    /// 创业路径：结果句已确认但实现渠道未定时，继续追问通过什么方式达成（非执行步骤）。
    static func startupChannelBreakdownPlan(
        resultSentence: String,
        initialWish: String,
        confirmedPath: [String]
    ) -> CandidatePlan? {
        let result = resultSentence.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !result.isEmpty else { return nil }

        let wishLower = initialWish.lowercased()
        let pathLower = confirmedPath.joined(separator: " ").lowercased()
        let resultLower = result.lowercased()
        let corpus = "\(wishLower) \(pathLower)"

        guard corpus.contains("创业") || wishLower.contains("开公司") || wishLower.contains("开店")
        else { return nil }

        let startupResultMarkers = ["营收", "收入", "客户", "用户", "订单", "产品上线", "复购"]
        guard startupResultMarkers.contains(where: { resultLower.contains($0) }) else { return nil }

        let channelMarkers = ["电商", "自媒体", "咨询", "实体", "直播", "短视频", "跨境"]
        if channelMarkers.contains(where: { resultLower.contains($0) || pathLower.contains($0) }) {
            return nil
        }
        if resultLower.contains("通过") { return nil }

        let channels = ["电商", "自媒体", "咨询服务", "实体店"]
        let options = sanitizeOptions(channels.map { "通过\($0)实现\(result)" })
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "实现渠道不清",
            questionLead: "为了达成「\(result)」，你更可能通过哪种方式实现？",
            options: options,
            nextAction: "澄清实现渠道",
            patternId: "startup_channel_breakdown"
        )
    }

    static func sanitizeOptions(_ options: [String]) -> [String] {
        let v1Locked = ResultClarificationResultLibraryV1.sanitizeOptions(options)
        if !v1Locked.isEmpty {
            return v1Locked
        }
        let forbidden = ResultClarificationGoalStructure.executionForbiddenTerms
        let locallySafe = options.filter { option in
            let trimmed = option.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return false }
            guard !isMetaConfirmationCandidate(trimmed) else { return false }
            return !forbidden.contains(where: { trimmed.localizedCaseInsensitiveContains($0) })
                && !ResultClarificationConvergence.executionStopTerms.contains(where: {
                    trimmed.localizedCaseInsensitiveContains($0)
                })
        }
        return ResultClarificationContentAudit.normalizedCandidates(locallySafe).map(\.text)
    }

    private static func isMetaConfirmationCandidate(_ text: String) -> Bool {
        let lower = text.lowercased()
        if lower.contains("方向确认结果") { return true }
        if lower.contains("目标结果是否") { return true }
        if lower.contains("确认目标") && lower.contains("结果") { return true }
        if lower.contains("确认") && lower.contains("结果") {
            let allowed = ["确认恋爱关系", "确认关系", "确认录用", "确认offer"]
            return !allowed.contains { lower.contains($0.lowercased()) }
        }
        return false
    }

    // MARK: - Pattern matchers

    private static func matchAbstractOutcomeShell(
        node: String,
        lower: String
    ) -> CandidatePlan? {
        let shellMarkers = [
            "社会认可",
            "个人突破结果",
            "重要挑战",
            "一年目标",
            "长期结果",
            "同行认可",
            "行业认可",
            "专业成就",
            "事业成就",
            "人生体验",
        ]
        guard shellMarkers.contains(where: { lower.contains($0) }) else { return nil }

        let options = sanitizeOptions([
            "完成一个具体作品或项目",
            "获得一个明确职业或身份结果",
            "达成一个具体收入或事业结果",
            "实现一种可观察的生活状态",
        ])
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "抽象结果对象不清",
            questionLead: "你说的「\(node)」具体指什么现实结果？",
            options: options,
            nextAction: "等待用户说明具体结果对象",
            patternId: "abstract_outcome_shell_open_clarification"
        )
    }

    private static func matchLongTermDream(
        node: String,
        lower: String
    ) -> CandidatePlan? {
        let isDreamShell = lower.contains("长期梦想")
            || lower.contains("实现梦想")
            || lower == "梦想"
            || lower == "实现长期梦想"
        guard isDreamShell else { return nil }

        let options = sanitizeOptions([
            "完成一个具体作品或项目",
            "进入理想职业或身份",
            "实现一种想要的生活状态",
            "完成一件重要挑战",
        ])
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "梦想对象不清",
            questionLead: "对你来说，「\(node)」具体是什么梦想？",
            options: options,
            nextAction: "等待用户说明具体梦想",
            patternId: "long_term_dream_open_clarification"
        )
    }

    private static func matchMoneyDirectionBranch(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        let primary: [String]
        let alternate: [String]
        let lead: String
        let pattern: String

        if lower.contains("主业提收") {
            primary = ["获得涨薪结果", "获得晋升加薪", "跳槽后薪资提升", "月收入达到目标"]
            alternate = ["工资提高到目标数", "获得更高薪岗位", "拿到加薪确认", "主业收入稳定提升"]
            lead = "如果先走主业提收，你更想看到哪种结果？"
            pattern = "money_direction_main_job"
        } else if lower.contains("低风险副业") {
            primary = ["获得第一笔副业收入", "连续3个月副业收入", "副业月收入达到目标", "完成一次副业收入验证"]
            alternate = ["获得第一位副业客户", "副业收入覆盖固定开销", "获得稳定副业收入", "完成低风险收入验证"]
            lead = "如果先走低风险副业，你更想看到哪种结果？"
            pattern = "money_direction_side_income"
        } else if lower.contains("技能变现") {
            primary = ["获得第一笔技能服务收入", "获得第一个付费客户", "完成一次技能变现", "形成可收费服务结果"]
            alternate = ["获得3个付费客户", "技能服务月收入达到目标", "获得一次付费交付", "完成技能收入验证"]
            lead = "如果先走技能变现，你更想看到哪种结果？"
            pattern = "money_direction_skill_income"
        } else if lower.contains("小生意") || lower.contains("产品") {
            primary = ["获得第一位付费用户", "获得第一笔产品收入", "获得10个订单", "完成最小可收费产品"]
            alternate = ["月营收达到目标", "获得10位客户", "获得稳定订单", "产品上线并有人付费"]
            lead = "如果先走小生意或产品，你更想看到哪种结果？"
            pattern = "money_direction_product_income"
        } else {
            return nil
        }

        let options = alternateSet == 0 ? primary : alternate
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "赚钱路径结果不清",
            questionLead: lead,
            options: options,
            nextAction: "澄清赚钱路径上的结果",
            patternId: pattern
        )
    }

    private static func matchIncomeType(
        node: String,
        lower: String,
        context: ResultClarificationNextStepMap.FollowUpContext,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard (lower.contains("获得收入") || (lower.contains("通过") && lower.contains("收入")))
            && !ResultClarificationCurrentNodeSynthesizer.isSpecificIncomeType(node)
        else { return nil }

        let method = incomeMethodLabel(from: node, context: context)
        let primary = ["副业收入", "全职收入", "知识付费收入", "带货/广告收入"]
        let alternate = ["第一笔收入", "稳定副业收入", "可持续收入", "可验证的副业收入"]
        let options = alternateSet == 0 ? primary : alternate
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "收入类型不清",
            questionLead: "你更想通过\(method)获得哪种收入？",
            options: options,
            nextAction: "澄清收入类型",
            patternId: "income_type"
        )
    }

    private static func matchExamScore(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        if lower.contains("四级") || lower.contains("cet4") || lower.contains("cet-4") {
            if node.range(of: #"425|500|550|600"#, options: .regularExpression) != nil { return nil }
            let options = sanitizeOptions(["425+", "500+", "550+", "600+"])
            guard options.count >= 2 else { return nil }
            return CandidatePlan(
                gapLabel: "四级分数档",
                questionLead: "你想把英语四级细化到哪个分数档？",
                options: options,
                nextAction: "澄清四级分数档",
                patternId: "cet4_score"
            )
        }
        if lower.contains("六级") || lower.contains("cet6") || lower.contains("cet-6") {
            if node.range(of: #"425|500|550|600"#, options: .regularExpression) != nil { return nil }
            let options = sanitizeOptions(["425+", "500+", "550+", "600+"])
            guard options.count >= 2 else { return nil }
            return CandidatePlan(
                gapLabel: "六级分数档",
                questionLead: "你想把英语六级细化到哪个分数档？",
                options: options,
                nextAction: "澄清六级分数档",
                patternId: "cet6_score"
            )
        }
        if lower.contains("雅思") {
            if lower.range(of: #"雅思\s*[4567](?:\.\d)?"#, options: .regularExpression) != nil { return nil }
            let primary = ["雅思6分", "雅思6.5分", "雅思7分", "雅思7.5分"]
            let alternate = ["雅思5.5分", "雅思6分", "雅思6.5分", "雅思7分"]
            let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
            guard options.count >= 2 else { return nil }
            return CandidatePlan(
                gapLabel: "雅思目标分",
                questionLead: "你想把雅思目标细化到哪个分数？",
                options: options,
                nextAction: "澄清雅思目标分",
                patternId: "ielts_score"
            )
        }
        if lower.contains("托福") {
            if lower.range(of: #"托福\s*\d{2,3}"#, options: .regularExpression) != nil { return nil }
            let options = sanitizeOptions(["托福80分", "托福90分", "托福100分", "托福110分"])
            guard options.count >= 2 else { return nil }
            return CandidatePlan(
                gapLabel: "托福目标分",
                questionLead: "你想把托福目标细化到哪个分数？",
                options: options,
                nextAction: "澄清托福目标分",
                patternId: "toefl_score"
            )
        }
        return nil
    }

    private static func matchEnglishJob(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("英语") && lower.contains("工作")
        else { return nil }
        if lower.contains("offer") || lower.contains("面试") || lower.contains("远程") {
            return nil
        }

        let primary = [
            "获得外企面试机会",
            "获得英文岗位Offer",
            "获得海外远程工作机会",
            "获得英文客户沟通机会",
        ]
        let alternate = [
            "获得英语相关工作机会",
            "获得外企工作机会",
            "获得跨境岗位机会",
            "获得英文环境实习机会",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "工作机会类型不清",
            questionLead: "你更想通过英语获得哪种工作机会？",
            options: options,
            nextAction: "澄清英语工作机会类型",
            patternId: "english_job"
        )
    }

    private static func matchCareerSuccess(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("事业") && (lower.contains("成功") || lower.contains("事业结果")),
              !lower.contains("稳定收入"), !lower.contains("产品"), !lower.contains("客户"), !lower.contains("晋升")
        else { return nil }

        let primary = ["获得稳定收入", "做成一个产品/项目", "获得客户", "获得职业晋升"]
        let alternate = ["获得第一份事业收入", "获得稳定客户", "获得行业认可", "获得可验证的事业成果"]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "事业结果类型不清",
            questionLead: "你说的事业成功更接近哪种结果？",
            options: options,
            nextAction: "澄清事业结果类型",
            patternId: "career_success"
        )
    }

    private static func matchProveSelf(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("证明自己") || lower.contains("证明")
        else { return nil }
        if lower.contains("收入") || lower.contains("作品") || lower.contains("能力") { return nil }

        let primary = ["获得收入结果", "获得事业结果", "获得作品结果", "获得能力结果"]
        let alternate = ["获得可验证成果", "获得外界认可", "获得代表性作品", "获得可展示能力"]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "证明方向不清",
            questionLead: "你想通过什么类型的结果来证明自己？",
            options: options,
            nextAction: "澄清证明结果类型",
            patternId: "prove_self"
        )
    }

    private static func matchFreelanceDirection(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        let isFreelance = lower.contains("自由职业") || lower.contains("接单")
        guard isFreelance else { return nil }
        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: node) { return nil }
        if lower.contains("第一笔") || lower.contains("低门槛") || lower.contains("可持续") {
            return nil
        }

        let primary = [
            "获得第一笔自由职业收入",
            "获得稳定副业收入",
            "成为可接单自由职业者",
            "获得稳定自由职业客户",
        ]
        let alternate = [
            "获得第一份自由职业客户",
            "建立可重复接单能力",
            "获得稳定副业接单收入",
            "获得可验证的自由职业成果",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "自由职业结果不清",
            questionLead: "关于自由职业，你更想先达到哪种结果？",
            options: options,
            nextAction: "澄清自由职业结果",
            patternId: "freelance_direction"
        )
    }

    private static func matchBrandResult(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("品牌") || lower.contains("影响力")
        else { return nil }
        if lower.contains("个人品牌") || lower.contains("打造") { return nil }

        let primary = ["打造个人品牌", "获得行业认可", "建立专业口碑", "扩大影响力"]
        let alternate = ["获得代表性作品曝光", "获得稳定受众", "获得专业背书", "获得可验证影响力"]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "品牌结果不清",
            questionLead: "你说的品牌/影响力更接近哪一种？",
            options: options,
            nextAction: "澄清品牌结果",
            patternId: "brand_result"
        )
    }

    private static func matchIdentityOutcome(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("成为") else { return nil }
        if isFalseIdentityShell(lower) { return nil }
        if lower.contains("工作") || lower.contains("offer") || lower.contains("客户") || lower.contains("接单") {
            return nil
        }

        let primary = [
            "获得第一份工作",
            "获得第一份客户",
            "完成代表作品",
            "获得行业认可",
        ]
        let alternate = [
            "获得可入职资格",
            "获得第一份付费客户",
            "获得可展示成果",
            "获得职业认证",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "身份结果不清",
            questionLead: "成为之后，你更想先获得哪种可验证结果？",
            options: options,
            nextAction: "澄清身份结果",
            patternId: "identity_outcome"
        )
    }

    private static func matchPurposeOutcome(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        let primary: [String]
        let alternate: [String]
        let label: String

        if lower.contains("学习计划") {
            primary = ["掌握一项可应用技能", "通过目标考试", "获得目标证书", "完成可展示的学习成果"]
            alternate = ["获得工作所需能力", "达到课程结业标准", "获得升学所需资格", "完成一项代表作品"]
            label = "学习目的不清"
        } else if lower.contains("复盘") {
            primary = ["找到问题的关键原因", "明确下一步改进方向", "形成可复用经验", "提升同类问题的判断质量"]
            alternate = ["识别重复出现的问题", "获得一次明确决策结论", "沉淀可复用的方法", "减少同类错误再次发生"]
            label = "复盘目的不清"
        } else if lower.contains("内容定位") {
            primary = ["打造清晰个人品牌", "获得稳定目标受众", "为产品或业务引流", "获得内容副业收入"]
            alternate = ["建立专业内容形象", "获得第一批稳定关注者", "获得客户咨询机会", "获得内容变现结果"]
            label = "内容定位目的不清"
        } else if lower.contains("验证目标") {
            primary = ["获得明确的目标校准结论", "得到可衡量的目标表述", "得到可继续推进的目标判断", "得到真实需求匹配结论"]
            alternate = ["得到清晰目标表述", "得到可衡量目标表述", "得到现实可达判断", "获得目标校准结论"]
            label = "验证目的不清"
        } else if lower.contains("开") && (lower.contains("店") || lower.contains("门店")) {
            primary = ["实现门店盈利", "获得稳定客流", "获得第一批付费顾客", "建立可持续运营的门店"]
            alternate = ["获得稳定门店收入", "形成稳定复购客群", "让门店实现收支平衡", "建立可持续经营结果"]
            label = "开店结果不清"
        } else {
            return nil
        }

        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }
        return CandidatePlan(
            gapLabel: label,
            questionLead: "完成「\(node)」后，你真正想获得哪一种结果？",
            options: options,
            nextAction: "澄清目的",
            patternId: "purpose_outcome"
        )
    }

    private static func matchInfluenceResult(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("影响力") && !lower.contains("扩大")
        else { return nil }

        let primary = ["获得稳定受众", "获得行业认可", "获得代表性作品", "获得可验证影响力"]
        let alternate = ["获得第一批关注者", "获得内容传播效果", "获得专业背书", "获得公开认可"]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "影响力结果不清",
            questionLead: "你说的影响力更接近哪种可验证结果？",
            options: options,
            nextAction: "澄清影响力结果",
            patternId: "influence_result"
        )
    }

    private static func matchWeakSpecificGoalDirection(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("待澄清") && lower.contains("具体目标")
        else { return nil }

        let primary = [
            "实现一个收入目标",
            "实现一个事业目标",
            "实现一个作品/项目目标",
            "实现一个能力提升目标",
        ]
        let alternate = [
            "实现一个可验证收入目标",
            "实现一个可落地事业目标",
            "实现一个可展示作品目标",
            "实现一个可应用能力目标",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "具体目标类型不清",
            questionLead: "你想实现哪类具体目标？",
            options: options,
            nextAction: "澄清具体目标类型",
            patternId: "weak_specific_goal"
        )
    }

    private static func matchWeakWealthResult(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("财富结果") || lower == "获得收入" || lower.contains("待澄清的财富")
        else { return nil }

        let primary = [
            "获得稳定收入",
            "获得副业收入",
            "获得足以覆盖生活费的被动收入",
            "积累可见资产/存款",
        ]
        let alternate = [
            "获得第一笔收入",
            "获得可持续副业收入",
            "获得稳定现金流",
            "获得可验证的资产增长",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "财富结果类型不清",
            questionLead: "你说的财富结果更接近哪一种？",
            options: options,
            nextAction: "澄清财富结果类型",
            patternId: "weak_wealth_result"
        )
    }

    private static func matchWeakRecognition(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("认可") && !lower.contains("通过")
        else { return nil }

        let primary = [
            "通过作品获得认可",
            "通过收入结果证明自己",
            "通过能力结果证明自己",
            "通过事业结果证明自己",
        ]
        let alternate = [
            "通过代表作品获得认可",
            "通过稳定收入获得认可",
            "通过可验证能力获得认可",
            "通过事业成果获得认可",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "认可结果不清",
            questionLead: "你想通过什么类型的结果获得认可？",
            options: options,
            nextAction: "澄清认可结果类型",
            patternId: "weak_recognition"
        )
    }

    private static func matchWeakCapability(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("获得能力") || (lower.contains("能力") && lower.contains("待澄清"))
        else { return nil }

        let primary = [
            "掌握一项可变现能力",
            "能独立完成一个项目",
            "能获得工作/接单机会",
            "能稳定完成关键行动",
        ]
        let alternate = [
            "掌握一项可展示技能",
            "能交付一个完整项目",
            "获得第一份接单机会",
            "能持续完成核心任务",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "能力结果不清",
            questionLead: "你说的能力结果更接近哪一种？",
            options: options,
            nextAction: "澄清能力结果类型",
            patternId: "weak_capability"
        )
    }

    private static func matchWeakOpportunity(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("获得机会") || (lower.contains("机会") && !lower.contains("工作机会"))
        else { return nil }

        let primary = [
            "获得工作机会",
            "获得合作机会",
            "获得客户机会",
            "获得展示作品的机会",
        ]
        let alternate = [
            "获得面试机会",
            "获得项目合作机会",
            "获得第一批客户机会",
            "获得公开展示机会",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "机会类型不清",
            questionLead: "你说的机会更接近哪一种？",
            options: options,
            nextAction: "澄清机会类型",
            patternId: "weak_opportunity"
        )
    }

    private static func matchWeakWeightResult(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        let weightMarkers = [
            "达到目标体重", "减到目标体重", "目标体重", "减肥", "减重", "减脂",
            "坚持不下来", "体型", "体重",
        ]
        guard weightMarkers.contains(where: { lower.contains($0.lowercased()) }) else { return nil }
        if lower.contains("kg") || lower.contains("公斤") || lower.contains("斤"),
           lower.range(of: #"\d+"#, options: .regularExpression) != nil {
            return nil
        }

        let primary = [
            "减重5斤",
            "减重10斤",
            "体脂下降",
            "形成稳定运动/饮食习惯",
        ]
        let alternate = [
            "减到60公斤",
            "减重10公斤",
            "腰围减少5厘米",
            "连续30天完成运动记录",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "体重/健康结果指标不清",
            questionLead: "你更想先达成哪种结果？",
            options: options,
            nextAction: "澄清体重/健康结果指标",
            patternId: "weak_weight_result"
        )
    }

    private static func matchBeautyAppearance(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("变美") || lower.contains("变好看") || lower.contains("形象")
            || lower.contains("容貌") || lower.contains("外貌") || lower.contains("医美")
            || lower.contains("吸脂") || lower.contains("抽脂") || lower.contains("塑形")
        else { return nil }
        if lower.contains("kg") || lower.contains("公斤") || lower.contains("斤") { return nil }

        let primary = [
            "降低体脂围度",
            "改善皮肤状态",
            "提升穿搭形象",
            "综合形象提升",
        ]
        let alternate = [
            "减到目标体重",
            "改善肤质与气色",
            "建立稳定穿搭风格",
            "提升气质与仪态",
        ]
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "形象结果类型不清",
            questionLead: "你希望变美主要体现在哪种可验证结果上？",
            options: options,
            nextAction: "澄清形象结果类型",
            patternId: "beauty_appearance"
        )
    }

    private static func matchPendingIncomeResult(
        node: String,
        lower: String,
        alternateSet: Int
    ) -> CandidatePlan? {
        guard lower.contains("待澄清") && lower.contains("收入")
            || lower == "获得收入" || lower.contains("获得稳定收入") && !lower.contains("副业")
            || lower.contains("获得副业收入") && !lower.contains("通过")
        else { return nil }
        if ResultClarificationCurrentNodeSynthesizer.isSpecificIncomeType(node) { return nil }

        let primary: [String]
        let alternate: [String]
        if lower.contains("副业") {
            primary = [
                "获得第一笔副业收入",
                "连续3个月副业收入",
                "副业月收入达到目标",
                "副业收入覆盖固定开销",
            ]
            alternate = [
                "获得第一位副业客户",
                "获得稳定副业收入",
                "完成一次副业收入验证",
                "副业收入达到可持续标准",
            ]
        } else {
            primary = [
                "获得稳定月收入",
                "获得第一笔收入",
                "月收入增加3000元",
                "收入覆盖固定开销",
            ]
            alternate = [
                "获得可持续副业收入",
                "获得第一笔自由职业收入",
                "获得稳定现金流",
                "获得可验证的资产增长",
            ]
        }
        let options = sanitizeOptions(alternateSet == 0 ? primary : alternate)
        guard options.count >= 2 else { return nil }

        return CandidatePlan(
            gapLabel: "收入结果不清",
            questionLead: "你更想获得哪种可验证的收入结果？",
            options: options,
            nextAction: "澄清收入结果",
            patternId: "pending_income_result"
        )
    }

    // MARK: - Helpers

    /// 用户选了人生方向类抽象候选，但 initialWish 有明确领域信号时，回到该领域继续细化。
    private static func matchInitialWishDrillDown(
        node: String,
        context: ResultClarificationNextStepMap.FollowUpContext,
        alternateSet: Int
    ) -> CandidatePlan? {
        let abstractChoices = ResultClarificationPrimaryDomainLibrary.domains
            .first(where: { $0.id == "life_direction" })?
            .candidates ?? []
        guard abstractChoices.contains(node) else { return nil }

        let wish = context.initialWish.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !wish.isEmpty else { return nil }
        let wishLower = wish.lowercased()

        if let plan = matchWeakWeightResult(node: wish, lower: wishLower, alternateSet: alternateSet) {
            return plan
        }
        if let plan = matchWeakWealthResult(node: wish, lower: wishLower, alternateSet: alternateSet) {
            return plan
        }
        if let plan = matchCareerSuccess(node: wish, lower: wishLower, alternateSet: alternateSet) {
            return plan
        }
        return nil
    }

    private static func shouldUsePrimaryDomainLibrary(
        for node: String,
        library: ResultClarificationPrimaryDomainLibrary.CandidatePlan,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> Bool {
        if ResultClarificationPrimaryDomainLibrary.isForbiddenNonResult(node) { return true }
        switch library.interceptor {
        case .vision, .method: return true
        case .domain:
            if GoalClarificationStopGate.passesResultSentenceGate(currentNode: node) { return false }
            if library.domain.id == "life_direction",
               ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: context.initialWish).id != "life_direction" {
                return false
            }
            if ResultClarificationGlobalRules.containsGenericLifeDirectionOptions(library.options),
               ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: context.initialWish).id != "life_direction" {
                return false
            }
            if library.domain.candidates.contains(node) { return false }
            if library.options.contains(node) { return false }
            if ResultClarificationGlobalRules.optionsRepeatPrior(library.options, prior: context.lastOptions) {
                return false
            }
            return library.options.count >= 2
        }
    }

    private static func isFalseIdentityShell(_ lower: String) -> Bool {
        let shells = [
            "考研上岸", "考公上岸", "成为考研", "成为考公",
            "攒够结婚", "结婚的钱", "不再分期", "分期买东西",
        ]
        if shells.contains(where: { lower.contains($0) }) { return true }
        if lower.contains("上岸"), lower.contains("考研") || lower.contains("考公") {
            return true
        }
        return false
    }

    private static func incomeMethodLabel(
        from node: String,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> String {
        if node.contains("自媒体") { return "自媒体" }
        if node.contains("英语") { return "英语" }
        if node.contains("编程") { return "编程" }
        if let method = ResultClarificationProgressRuleEngine.methodAnchorKey(from: context.initialWish) {
            return method
                .replacingOccurrences(of: "做", with: "")
                .replacingOccurrences(of: "学", with: "")
        }
        return "它"
    }
}
