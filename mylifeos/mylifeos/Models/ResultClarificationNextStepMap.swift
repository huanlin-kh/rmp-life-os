//
//  ResultClarificationNextStepMap.swift
//  mylifeos
//
//  多轮结果澄清：仅按 confirmedPath 末节点 / currentNode 精确匹配下一层，禁止全局案例库取候选。
//

import Foundation

enum ResultClarificationNextStepMap {

    struct FollowUpContext: Equatable {
        var currentDomain: String
        var currentNode: String
        var confirmedPath: [String]
        var lastUserChoice: String
        var lastOptions: [String]
        var initialWish: String
        /// 用户本轮刚选中的文案（与 lastUserChoice 通常一致）
        var lastSelection: String

        init(
            currentDomain: String = "",
            currentNode: String = "",
            confirmedPath: [String] = [],
            lastUserChoice: String = "",
            lastOptions: [String] = [],
            initialWish: String = "",
            lastSelection: String = ""
        ) {
            self.currentDomain = currentDomain
            self.currentNode = currentNode
            self.confirmedPath = confirmedPath
            self.lastUserChoice = lastUserChoice
            self.lastOptions = lastOptions
            self.initialWish = initialWish
            self.lastSelection = lastSelection.isEmpty ? lastUserChoice : lastSelection
        }

        var pathCorpus: String {
            (confirmedPath + [currentNode, lastSelection, initialWish]).joined(separator: " ").lowercased()
        }
    }

    static let lifeDirectionPollutionTerms = [
        "明确未来一年最重要的结果", "明确未来一年最重要结果",
        "完成一次90天方向验证", "完成90天方向验证",
        "确定未来90天推进方向", "明确未来3个月行动重心",
        "建立主线判断标准", "完成一次方向试验", "建立人生主线",
        "完成人生蓝图", "完成个人蓝图", "确定一个当前主线",
        "完成一次方向取舍", "明确3个暂时放下的目标",
        "当前主线", "行动重心", "人生方向",
    ]

    private static let structuralNodes: Set<String> = [
        "考试", "情绪", "财富", "事业", "职业", "学习", "健康", "减肥",
        "恋爱", "家庭", "社交", "技能", "产品", "内容创作", "人生方向",
        "旅行体验", "居住环境", "生活方式", "影响力", "创作表达",
    ]

    /// currentNode 精确匹配表（key 为规范化节点名）
    private static let nodeExactMap: [String: [String]] = [
        // 自由职业
        "技能接单": ["设计接单", "编程接单", "写作接单", "翻译接单"],
        "技能接单型自由职业": ["设计接单", "编程接单", "写作接单", "翻译接单"],
        "内容创作": ["短视频创作", "图文创作", "直播创作", "课程创作"],
        "内容创作型自由职业": ["短视频创作", "图文创作", "直播创作", "课程创作"],
        "咨询服务": ["职业咨询", "商业咨询", "心理陪伴咨询", "专业顾问咨询"],
        "咨询服务型自由职业": ["职业咨询", "商业咨询", "心理陪伴咨询", "专业顾问咨询"],
        "远程工作": ["远程全职岗位", "远程兼职岗位", "远程项目制", "远程自由接单"],
        "远程工作型自由职业": ["远程全职岗位", "远程兼职岗位", "远程项目制", "远程自由接单"],
        "自由职业": ["技能接单", "内容创作", "咨询服务", "远程工作"],
        // 创业
        "电商": ["服装电商", "数码电商", "家居电商", "食品电商"],
        "做电商": ["服装电商", "数码电商", "家居电商", "食品电商"],
        "开店": ["线下实体店", "商场店铺", "社区门店", "快闪店"],
        "自媒体": ["短视频自媒体", "图文自媒体", "直播自媒体", "知识自媒体"],
        "做自媒体": ["短视频自媒体", "图文自媒体", "直播自媒体", "知识自媒体"],
        "创业": ["开店", "电商", "自媒体", "咨询服务"],
        // 学英语
        "工作": ["英文面试", "英文邮件", "英文会议", "英文汇报"],
        "考试": ["英语四级", "英语六级", "雅思考试", "托福考试"],
        "出国": ["留学英语", "海外工作英语", "旅行英语", "移民英语"],
        "日常交流": ["日常口语", "旅行口语", "社交口语", "生活英语"],
        "学英语": ["考试", "工作", "出国", "日常交流"],
        "英语口语": ["日常口语", "职场口语", "旅行口语", "考试口语"],
        "英语阅读": ["新闻阅读", "学术阅读", "商务阅读", "原版书阅读"],
        "英语写作": ["邮件写作", "学术写作", "商务写作", "内容写作"],
        // 付费用户
        "100个付费用户": ["90天", "180天", "1年", "自定义时间"],
        "100付费用户": ["90天", "180天", "1年", "自定义时间"],
        // 考公链（保留）
        "国考": ["中央部委岗位", "省级直属岗位", "基层岗位", "不限岗位"],
        "省考": ["广东省考", "深圳市考", "家乡省考", "不限地区"],
        "事业编": ["省内事业编", "市内事业编", "家乡事业编", "不限地区"],
        "选调生": ["定向选调", "非定向选调", "省内选调", "不限地区"],
        "广东省考": ["成功录取", "进入面试", "笔试过线", "进入目标岗位"],
        "深圳市考": ["成功录取", "进入面试", "笔试过线", "进入目标岗位"],
        "深圳": ["成功录取", "进入面试", "笔试过线", "进入目标岗位"],
        "北京": ["成功录取", "进入面试", "笔试过线", "进入目标岗位"],
        "家乡省考": ["成功录取", "进入面试", "笔试过线", "进入目标岗位"],
        "不限地区": ["成功录取", "进入面试", "笔试过线", "进入目标岗位"],
        "考公": ["国考", "省考", "事业编", "选调生"],
        // 考证
        "用于求职": ["获得目标岗位面试", "获得目标岗位Offer", "提高简历竞争力", "进入目标行业"],
        "升职加薪": ["获得晋升机会", "获得加薪结果", "获得职级提升", "获得岗位调整"],
        "转行": ["进入目标行业", "获得转行岗位面试", "获得转行岗位Offer", "完成转行过渡"],
        "持证上岗": ["获得执业资格", "完成持证上岗", "获得行业准入", "获得岗位准入"],
        "考证": ["用于求职", "升职加薪", "转行", "持证上岗"],
        // 情绪 / 表达
        "能表达需求": ["工作关系", "恋爱关系", "家庭关系", "朋友关系"],
        "表达需求": ["工作关系", "恋爱关系", "家庭关系", "朋友关系"],
        "能拒绝别人": ["工作关系", "恋爱关系", "家庭关系", "朋友关系"],
        "建立边界": ["工作关系", "恋爱关系", "家庭关系", "朋友关系"],
        "减少讨好": ["工作关系", "恋爱关系", "家庭关系", "朋友关系"],
        "工作关系": ["能主动表达真实需求", "能表达不满", "能提出请求", "能说出自己的期待"],
        "恋爱关系": ["能主动表达真实需求", "能表达不满", "能提出请求", "能说出自己的期待"],
        "家庭关系": ["能主动表达真实需求", "能表达不满", "能提出请求", "能说出自己的期待"],
        "朋友关系": ["能主动表达真实需求", "能表达不满", "能提出请求", "能说出自己的期待"],
        // 抽象情绪 / 愿景 → 结果细化
        "经济上的底气": ["存款达到目标", "收入达到目标", "无债状态", "应急储备充足"],
        "能力上的底气": ["掌握核心技能", "获得行业认证", "完成代表作品", "能独立交付"],
        "社交上的底气": ["社交关系更稳定", "获得他人认可", "公开表达不怯场", "建立支持网络"],
        "情感上的底气": ["情绪更稳定", "关系更有安全感", "减少讨好", "能表达真实需求"],
        "经济翻身": ["收入明显提升", "存款明显增加", "摆脱债务", "资产规模提升"],
        "职业翻身": ["获得更好岗位", "成功转行", "收入职级双提升", "进入目标行业"],
        "财富成功": ResultClarificationProgressRuleEngine.nextOptions(context: FollowUpContext(
            currentNode: "财富成功", initialWish: "财富成功", lastSelection: "财富成功")) ?? [],
        "事业成功": ResultClarificationProgressRuleEngine.nextOptions(context: FollowUpContext(
            currentNode: "事业成功", initialWish: "事业成功", lastSelection: "事业成功")) ?? [],
        "家庭成功": ResultClarificationProgressRuleEngine.nextOptions(context: FollowUpContext(
            currentNode: "家庭成功", initialWish: "家庭成功", lastSelection: "家庭成功")) ?? [],
        "健康成功": ResultClarificationProgressRuleEngine.nextOptions(context: FollowUpContext(
            currentNode: "健康成功", initialWish: "健康成功", lastSelection: "健康成功")) ?? [],
        "影响力成功": ResultClarificationProgressRuleEngine.nextOptions(context: FollowUpContext(
            currentNode: "影响力成功", initialWish: "影响力成功", lastSelection: "影响力成功")) ?? [],
        "创业成功": ResultClarificationProgressRuleEngine.nextOptions(context: FollowUpContext(
            currentNode: "创业成功", initialWish: "创业成功", lastSelection: "创业成功")) ?? [],
        "公司连续盈利": ["公司连续盈利", "获得稳定收入", "获得第一批客户", "盈亏平衡"],
        "建立个人品牌": ["建立个人品牌", "获得行业认可", "完成代表作品", "获得稳定关注"],
        "用收入证明": ["月收入达到目标", "年收入达到目标", "存款达到目标", "资产达到目标"],
        "用能力证明": ["获得关键认证", "完成代表作品", "获得客户认可", "独立交付达标"],
        "稳定收入让父母放心": ["连续6个月稳定收入", "年收入达到目标", "有稳定工作", "有稳定副业收入"],
        "焦虑明显减少": ["每周焦虑天数减少", "重大决策前不焦虑", "睡眠质量改善", "日常情绪更平稳"],
    ]

    static func isLifeDirectionInput(_ input: String) -> Bool {
        let corpus = input.lowercased()
        let markers = [
            "人生方向", "人生主线", "人生蓝图", "找方向", "不知道做什么",
            "未来规划", "人生规划", "北极星", "主线判断", "方向验证",
            "价值排序", "人生愿景", "人生选择",
        ]
        return markers.contains { corpus.contains($0) }
    }

    static func isTargetConfirmTurn(initialWish: String, letter: String?) -> Bool {
        guard letter == "A" || letter == "B" else { return false }
        return ResultClarificationGoalStructure.detect(userInput: initialWish) == .target
    }

    static func isDetailStandardTurn(initialWish: String, letter: String?) -> Bool {
        guard let letter, letter != "E" else { return false }
        let corpus = initialWish.lowercased()
        if ResultClarificationGoalStructure.isForcedDirectionBranchInput(corpus) { return false }
        if ResultClarificationGoalStructure.detect(userInput: initialWish) == .direction { return false }
        return ResultClarificationGoalStructure.detect(userInput: initialWish) == .detail
    }

    static func targetConvergenceOptions(for initialWish: String) -> [String] {
        let corpus = initialWish.lowercased()
        if corpus.contains("健身教练") {
            return ["成为健身房入职教练", "成为私教接单教练", "成为线上健身教练", "成为兼职健身教练"]
        }
        if corpus.contains("心理咨询师") {
            return ["进入机构执业", "独立执业接单", "进入企业EAP岗位", "兼职心理咨询"]
        }
        if corpus.contains("成为老师") || corpus.contains("当老师") {
            return ["进入公立学校任教", "进入培训机构任教", "获得教师编制", "成为兼职教师"]
        }
        if corpus.contains("成为律师") || corpus.contains("做律师") {
            return ["进入律所执业", "独立律师执业", "进入企业法务", "兼职法律顾问"]
        }
        if corpus.contains("成为医生") {
            return ["进入医院岗位", "完成规培并入职", "进入专科岗位", "进入基层医疗岗位"]
        }
        if corpus.contains("考研") && corpus.contains("上岸") {
            return ["成功录取目标院校", "获得研究生学籍", "完成初复试并录取", "获得调剂录取"]
        }
        if corpus.contains("考公") || corpus.contains("上岸") && corpus.contains("公") {
            return ["国考录取", "省考录取", "事业编录取", "选调生录取"]
        }
        if corpus.contains("开花店") {
            return ["开设独立花店", "开设商场花店", "开展线上花店", "兼职花艺接单"]
        }
        if corpus.contains("开咖啡") || corpus.contains("咖啡店") {
            return ["开设独立咖啡店", "开设商场咖啡店", "开展线上咖啡业务", "兼职咖啡师"]
        }
        if corpus.contains("开网店") {
            return ["开设独立网店", "平台店铺稳定出单", "直播带货网店", "兼职网店经营"]
        }
        let label = goalLabel(from: initialWish)
        return [
            "完成\(label)的可验证结果",
            "进入\(label)对应岗位",
            "以\(label)方向独立接单",
            "以\(label)方向兼职推进",
        ]
    }

    /// 唯一入口：基于状态机上下文生成下一轮候选（ProgressRuleEngine 优先）
    static func nextOptionsForState(_ context: FollowUpContext) -> [String]? {
        if let progress = ResultClarificationProgressRuleEngine.nextOptions(context: context) {
            return validated(progress, context: context)
        }

        if let ladder = ResultClarificationGoalLadder.nextLadderOptions(
            initialWish: context.initialWish,
            selectedPath: context.confirmedPath,
            currentNode: context.currentNode,
            lastSelection: context.lastSelection
        ), ladder.count >= 2 {
            return validated(ladder, context: context)
        }

        let node = resolveLookupNode(context)
        guard !node.isEmpty else { return nil }

        if let exact = nodeExactMap[node] {
            return validated(exact, context: context)
        }

        for (key, options) in nodeExactMap where node.contains(key) || key.contains(node) {
            if key.count >= 2 {
                return validated(options, context: context)
            }
        }

        if let pathBased = pathSuffixOptions(context: context) {
            return validated(pathBased, context: context)
        }

        return nil
    }

    /// 兼容旧调用：有 confirmedPath 时强制走路径节点匹配
    static func nextOptions(
        initialWish: String,
        selected: String,
        parentCategory: String
    ) -> [String]? {
        let ctx = FollowUpContext(
            currentDomain: parentCategory,
            currentNode: selected,
            confirmedPath: [],
            lastUserChoice: selected,
            initialWish: initialWish,
            lastSelection: selected
        )
        return nextOptionsForState(ctx)
    }

    static func nextOptions(
        context: FollowUpContext
    ) -> [String]? {
        nextOptionsForState(context)
    }

    static func detailFollowUpOptions(for selectedStandard: String, initialWish: String) -> [String]? {
        let corpus = selectedStandard.lowercased()
        if corpus.contains("自定义") {
            return ["补充一句自定义达成标准", "缩短达成周期", "延长达成周期", "重新选择标准"]
        }
        if firstNumber(in: corpus) != nil, corpus.contains("专注") && corpus.contains("小时") {
            return ["1个月内\(selectedStandard)", "3个月内\(selectedStandard)", "6个月内\(selectedStandard)", "自定义时间"]
        }
        if corpus.contains("连续7天") || corpus.contains("连续30天") || corpus.contains("工作日") {
            return nil
        }
        if corpus == "90天" || corpus == "180天" || corpus.contains("1年") {
            return nil
        }
        return ["1个月内达成", "3个月内达成", "6个月内达成", "自定义时间"]
    }

    static func isPolluted(_ text: String, initialWish: String) -> Bool {
        guard !isLifeDirectionInput(initialWish) else { return false }
        return lifeDirectionPollutionTerms.contains { text.localizedCaseInsensitiveContains($0) }
    }

    /// 候选项是否与当前路径/领域不一致（状态污染）
    static func violatesDomain(options: [String], context: FollowUpContext) -> Bool {
        guard !isLifeDirectionInput(context.initialWish) else { return false }
        let corpus = options.joined(separator: " ").lowercased()
        let path = context.pathCorpus

        if path.contains("自由职业") || path.contains("技能接单") {
            let englishSkill = ["英语口语", "英语阅读", "英语考试", "英语写作"]
            if englishSkill.contains(where: { corpus.contains($0.lowercased()) }) { return true }
        }

        if path.contains("创业") || context.currentDomain.contains("事业") {
            if lifeDirectionPollutionTerms.contains(where: { corpus.localizedCaseInsensitiveContains($0) }) {
                return true
            }
        }

        if path.contains("学英语") || path.contains("英语") && path.contains("学") {
            if path.contains("工作") {
                let workEnglish = ["英文面试", "英文邮件", "英文会议", "英文汇报"]
                let hasWork = workEnglish.contains(where: { corpus.contains($0.lowercased()) })
                let hasSkillEnglish = ["英语口语", "英语阅读", "英语考试", "英语写作"]
                    .contains(where: { corpus.contains($0.lowercased()) })
                if hasSkillEnglish && !hasWork { return true }
            }
        }

        if path.contains("考公") || path.contains("国考") || path.contains("省考") || path.contains("事业编") || path.contains("选调") {
            let foreign = ["恋爱", "脱单", "结婚", "对象", "健康", "体检", "体重", "减肥", "血压", "血糖", "睡眠"]
            if foreign.contains(where: { corpus.contains($0.lowercased()) }) { return true }
        }

        return false
    }

    static func userChoiceCount(in path: [String]) -> Int {
        path.filter { node in
            let t = node.trimmingCharacters(in: .whitespacesAndNewlines)
            return !t.isEmpty && !t.hasSuffix("总类") && !structuralNodes.contains(t)
        }.count
    }

    static func isStructuralNode(_ node: String) -> Bool {
        structuralNodes.contains(node.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    static func lastMeaningfulNode(in path: [String]) -> String {
        let meaningful = path.filter { node in
            let t = node.trimmingCharacters(in: .whitespacesAndNewlines)
            return !t.isEmpty && !t.hasSuffix("总类") && !structuralNodes.contains(t)
        }
        return meaningful.last ?? ""
    }

    /// 「不知道」类输入：按 currentNode 继续兜底，禁止跳人生方向
    static func uncertaintyMenu(for currentNode: String, confirmedPath: [String], initialWish: String = "") -> [String]? {
        let node = currentNode.lowercased()
        let path = (confirmedPath.joined(separator: " ") + " " + initialWish).lowercased()

        if node.contains("创业") || path.contains("创业") {
            return [
                "我不知道选哪种创业方向",
                "我不知道创业想达到什么结果",
                "我不知道自己适不适合创业",
                "我想重新描述目标",
            ]
        }
        if node.contains("自由职业") || path.contains("自由职业") {
            return [
                "我不知道选哪种自由职业",
                "我不知道自己有什么技能",
                "我不知道自由职业想赚多少钱",
                "我想重新描述目标",
            ]
        }
        if path.contains("学英语") || path.contains("英语") {
            return [
                "我不知道学英语为了什么",
                "我不知道先练口语还是考试",
                "我不知道自己英语差在哪",
                "我想重新描述目标",
            ]
        }
        if path.contains("付费用户") || path.contains("100") {
            return [
                "我不知道多久能达成",
                "我不知道用户从哪来",
                "我不知道产品是否准备好",
                "我想重新描述目标",
            ]
        }
        return [
            "我想补充更多背景",
            "我不知道怎么选",
            "我想换一个方向",
            "我想重新描述目标",
        ]
    }

    // MARK: - Private

    private static func resolveLookupNode(_ context: FollowUpContext) -> String {
        let fromNode = normalizeNodeKey(context.currentNode)
        if !fromNode.isEmpty { return fromNode }
        let fromPath = normalizeNodeKey(lastMeaningfulNode(in: context.confirmedPath))
        if !fromPath.isEmpty { return fromPath }
        return normalizeNodeKey(context.lastSelection)
    }

    private static func pathSuffixOptions(context: FollowUpContext) -> [String]? {
        let wish = context.initialWish.lowercased()
        let sel = context.lastSelection.lowercased()
        let path = context.pathCorpus

        if wish.contains("考公") || path.contains("考公") {
            if sel.contains("省考") && !sel.contains("广东") && !sel.contains("深圳") && !sel.contains("家乡") && !sel.contains("不限") {
                return ["广东省考", "深圳市考", "家乡省考", "不限地区"]
            }
        }
        return nil
    }

    private static func validated(_ options: [String], context: FollowUpContext) -> [String]? {
        let safe = sanitize(options, initialWish: context.initialWish)
        guard safe.count >= 2 else { return nil }
        if violatesDomain(options: safe, context: context) { return nil }
        return safe
    }

    private static func normalizeNodeKey(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasSuffix("总类") {
            s = String(s.dropLast(2))
        }
        return s
    }

    private static func sanitize(_ options: [String], initialWish: String) -> [String] {
        options.filter { !isPolluted($0, initialWish: initialWish) && !ResultClarificationGoalStructure.containsExecutionTerm($0) }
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

    private static func firstNumber(in corpus: String) -> Int? {
        guard let match = corpus.range(of: #"\d+"#, options: .regularExpression) else { return nil }
        return Int(corpus[match])
    }
}
