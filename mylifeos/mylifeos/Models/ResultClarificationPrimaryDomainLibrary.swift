//
//  ResultClarificationPrimaryDomainLibrary.swift
//  mylifeos
//
//  20 个一级领域 × 10 个结果候选 = 200 个核心结果骨架。
//  领域识别 → 结果候选库匹配 → 用户确认 → 验证目标（禁止领域识别后直接收敛）。
//

import Foundation

enum ResultClarificationPrimaryDomainLibrary {

    // MARK: - Types

    enum InterceptorKind: Equatable {
        case vision
        case method(label: String, domain: Domain)
        case domain(Domain)
    }

    enum IntentLayer: String, Equatable {
        case vision = "VISION"
        case method = "METHOD"
        case result = "RESULT"
    }

    struct Domain: Equatable {
        let id: String
        let displayName: String
        let legacyEngineCategory: String
        let keywords: [String]
        let candidates: [String]
    }

    struct CandidatePlan: Equatable {
        let domain: Domain
        let interceptor: InterceptorKind
        let intentLayer: IntentLayer
        let gapLabel: String
        let questionLead: String
        let options: [String]
        let nextAction: String
        let patternId: String
    }

    // MARK: - Domains (200 core results)

    static let domains: [Domain] = [
        Domain(
            id: "wealth_income",
            displayName: "财富收入",
            legacyEngineCategory: "财富",
            keywords: [
                "赚钱", "发财", "有钱", "收入", "工资", "月薪", "存款", "攒钱", "副业收入", "现金流", "负债", "储蓄", "投资", "暴富",
                "别墅", "豪宅", "房子", "房产", "买房", "住宅", "轿车", "车子", "豪车", "汽车", "跑车", "资产",
            ],
            candidates: [
                "获得副业收入", "增加月收入", "获得第一桶金", "获得稳定现金流", "获得被动收入",
                "攒够100万资产", "还清负债", "存款达到10万元", "月收入达到1万元", "获得第一笔投资收益",
            ]
        ),
        Domain(
            id: "startup_career",
            displayName: "创业事业",
            legacyEngineCategory: "事业",
            keywords: ["创业", "事业", "业务", "公司", "产品上线", "客户", "营收", "品牌", "团队", "规模", "开店", "线下店", "咖啡店"],
            candidates: [
                "获得第一位用户", "获得第一位付费用户", "获得第一笔收入", "获得10位客户", "获得100位用户",
                "产品上线发布", "月营收达到1万元", "获得10个复购订单", "获得第一个合作合同", "获得稳定订单",
            ]
        ),
        Domain(
            id: "exam_certification",
            displayName: "考试认证",
            legacyEngineCategory: "考试",
            keywords: ["英语六级", "英语四级", "六级", "四级", "cet6", "cet-6", "cet4", "cet-4", "雅思", "托福", "证书", "考证", "考试", "通过", "425", "550"],
            candidates: [
                "通过英语六级", "达到425分", "达到550分", "获得六级证书", "达到求职分数要求",
                "通过英语四级", "获得考试证书", "考试成绩达到目标分", "通过目标考试", "完成考试认证",
            ]
        ),
        Domain(
            id: "learning_growth",
            displayName: "学习成长",
            legacyEngineCategory: "学习",
            keywords: ["学习", "读书", "成长", "提升能力", "掌握技能", "知识体系", "成绩", "升学"],
            candidates: [
                "通过英语四级", "获得证书", "完成课程结业", "考试成绩提高20分", "获得竞赛奖项",
                "进入理想学校", "完成作品集", "完成论文初稿", "获得导师认可", "获得结课证书",
            ]
        ),
        Domain(
            id: "job_hunting",
            displayName: "求职就业",
            legacyEngineCategory: "职业",
            keywords: ["求职", "面试", "offer", "跳槽", "转行", "晋升", "实习", "找工作", "就业", "涨薪"],
            candidates: [
                "获得Offer", "进入理想公司", "找到满意工作", "薪资提高20%", "获得晋升",
                "获得实习机会", "获得面试机会", "完成转岗录用", "获得远程岗位", "获得正式录用",
            ]
        ),
        Domain(
            id: "health_management",
            displayName: "健康管理",
            legacyEngineCategory: "健康",
            keywords: ["健康", "减肥", "减重", "增肌", "体能", "睡眠", "饮食", "运动", "亚健康", "精力"],
            candidates: [
                "减重10斤", "增肌3公斤", "体脂率下降5%", "睡眠达到7小时", "血脂恢复正常",
                "血糖恢复正常", "静息心率下降", "腰围减少5厘米", "完成体检复查", "精力状态稳定",
            ]
        ),
        Domain(
            id: "appearance",
            displayName: "形象提升",
            legacyEngineCategory: "健康",
            keywords: [
                "变美", "变好看", "形象", "穿搭", "护肤", "皮肤", "发型", "气质",
                "颜值", "体态", "外貌", "减脂", "塑形", "妆容", "医美", "吸脂",
                "抽脂", "瘦身", "轮廓",
            ],
            candidates: [
                "减脂塑形", "改善皮肤", "完成穿搭改造", "改善发型形象", "改善体态",
                "获得满意证件照", "完成护肤改善", "完成妆容改造", "完成衣橱更新", "形成个人风格",
            ]
        ),
        Domain(
            id: "dating",
            displayName: "恋爱脱单",
            legacyEngineCategory: "恋爱",
            keywords: ["脱单", "恋爱", "找对象", "伴侣", "相亲", "约会", "单身", "异性"],
            candidates: [
                "脱单", "找到伴侣", "建立稳定关系", "获得第一次约会", "确认恋爱关系",
                "进入长期关系", "完成10次有效相亲", "获得3次约会邀约", "修复亲密关系", "明确关系承诺",
            ]
        ),
        Domain(
            id: "marriage_family",
            displayName: "婚姻家庭",
            legacyEngineCategory: "家庭",
            keywords: ["结婚", "婚姻", "家庭", "夫妻", "亲子", "孩子", "父母", "婆媳"],
            candidates: [
                "结婚", "领取结婚证", "完成婚礼筹备", "减少家庭冲突", "改善亲子关系",
                "迎接孩子出生", "家庭月预算稳定", "完成父母照顾安排", "完成家庭沟通约定", "完成居住安排",
            ]
        ),
        Domain(
            id: "social",
            displayName: "社交人际",
            legacyEngineCategory: "社交",
            keywords: ["社交", "人脉", "朋友", "沟通", "关系", "归属", "影响力", "人际"],
            candidates: [
                "结识5位新朋友", "建立高质量人脉", "获得归属感", "修复关系", "认识志同道合朋友",
                "改善人际关系", "获得3次社交邀约", "完成一次公开表达", "加入稳定圈子", "减少社交冲突",
            ]
        ),
        Domain(
            id: "emotion_psychology",
            displayName: "情绪心理",
            legacyEngineCategory: "情绪",
            keywords: ["焦虑", "内耗", "自信", "抑郁", "幸福", "安全感", "情绪", "低谷", "压力", "平静"],
            candidates: [
                "焦虑频率下降", "减少内耗", "自信感稳定", "改善抑郁状态", "情绪稳定7天",
                "安全感稳定", "走出低谷", "压力评分下降", "恢复日常作息", "恢复正常社交",
            ]
        ),
        Domain(
            id: "discipline",
            displayName: "自律执行",
            legacyEngineCategory: "学习",
            keywords: ["自律", "拖延", "执行力", "专注", "早起", "坚持", "完成率", "行动"],
            candidates: [
                "减少拖延", "连续早起14天", "任务完成率达到80%", "连续专注7天", "连续打卡21天",
                "按时完成重要任务", "准时睡觉14天", "连续复盘14天", "完成30天挑战", "日程履约率达到80%",
            ]
        ),
        Domain(
            id: "time_management",
            displayName: "时间管理",
            legacyEngineCategory: "学习",
            keywords: ["时间", "效率", "日程", "复盘", "节奏", "平衡", "浪费", "规划"],
            candidates: [
                "时间利用率达到70%", "减少时间浪费", "按时完成重要任务", "日程履约率达到80%", "完成每周复盘",
                "工作准时下班3天", "生活节奏稳定", "每天空出2小时", "完成待办清零", "减少无效刷屏",
            ]
        ),
        Domain(
            id: "content_creation",
            displayName: "内容创作",
            legacyEngineCategory: "内容创作",
            keywords: ["创作", "写作", "视频", "作品", "ip", "爆款", "发布", "粉丝"],
            candidates: [
                "发布10个作品", "获得100粉丝", "获得1000粉丝", "获得第一笔内容收入", "获得1条爆款内容",
                "获得广告合作", "获得100次收藏", "获得1000次播放", "获得10条真实反馈", "完成作品合集",
            ]
        ),
        Domain(
            id: "self_media",
            displayName: "自媒体",
            legacyEngineCategory: "内容创作",
            keywords: ["自媒体", "短视频", "直播", "公众号", "起号", "播放量", "私域", "变现"],
            candidates: [
                "获得首批粉丝", "获得第一笔账号收入", "获得1000次播放", "获得1条爆款内容", "获得广告合作",
                "获得100个私域用户", "完成10场直播", "获得10个付费订单", "获得100条互动", "账号粉丝达到1000",
            ]
        ),
        Domain(
            id: "hobby",
            displayName: "兴趣爱好",
            legacyEngineCategory: "学习",
            keywords: ["兴趣", "爱好", "热爱", "比赛", "作品", "圈层"],
            candidates: [
                "完成兴趣作品", "获得比赛成绩", "完成一次公开展示", "加入兴趣圈层", "获得成就感",
                "完成等级认证", "完成一次演出", "完成一次参赛", "获得同好反馈", "完成作品发布",
            ]
        ),
        Domain(
            id: "life_direction",
            displayName: "人生方向",
            legacyEngineCategory: "人生方向",
            keywords: ["迷茫", "没方向", "不知道做什么", "不知道干什么", "人生方向", "意义", "价值观", "转型"],
            candidates: [
                "确定职业结果主线", "确定收入结果主线", "确定进修结果主线", "确定健康结果主线", "确定关系结果主线",
                "确定居住结果主线", "确定事业结果主线", "确定作品结果主线", "确定情绪状态主线", "确定家庭结果主线",
            ]
        ),
        Domain(
            id: "wealth_freedom",
            displayName: "财富自由",
            legacyEngineCategory: "财富",
            keywords: ["财务自由", "财富自由", "时间自由", "退休", "被动收入", "资产系统", "地域自由"],
            candidates: [
                "获得收入", "增加收入", "月被动收入达到1万元", "资产达到100万元", "增加收入",
                "存款覆盖12个月开销", "获得多元收入", "提前退休资金达标", "投资收益覆盖房租", "现金流覆盖生活费",
            ]
        ),
        Domain(
            id: "spirituality",
            displayName: "灵性信仰",
            legacyEngineCategory: "情绪",
            keywords: ["修行", "冥想", "信仰", "灵性", "觉察", "慈悲", "心灵", "精神成长"],
            candidates: [
                "获得内心平静", "信仰状态稳定", "觉察频率增加", "情绪反应减少", "完成冥想30天",
                "内在状态稳定", "精神状态稳定", "完成一次静修", "冲突反应减少", "睡前平静感稳定",
            ]
        ),
        Domain(
            id: "living_environment",
            displayName: "环境生活",
            legacyEngineCategory: "家庭",
            keywords: ["居住", "搬家", "房间", "整理", "城市", "生活品质", "环境", "杂乱", "舒适"],
            candidates: [
                "改善居住环境", "房间整洁达标", "搬到理想城市", "减少杂乱", "完成舒适空间布置",
                "完成工作区整理", "生活品质稳定", "完成搬家", "居住噪音减少", "收纳空间达标",
            ]
        ),
        Domain(
            id: "dream_achievement",
            displayName: "梦想成就",
            legacyEngineCategory: "人生方向",
            keywords: ["梦想", "成就", "突破", "挑战", "愿景", "影响力", "认可", "作品"],
            candidates: [
                "完成代表作品", "完成一次高难度挑战", "获得媒体报道", "获得同行认可", "获得第一批支持者",
                "完成一次公开展示", "完成重要挑战", "完成作品发布", "获得真实用户反馈", "获得合作邀约",
            ]
        ),
    ]

    static let domainCount = 21
    static let candidatesPerDomain = 10

    /// 愿景拦截：禁止收敛，必须进结果候选库
    static let visionMarkers: [String] = [
        "成功", "改变命运", "自由", "优秀", "幸福", "证明自己", "被认可", "有价值",
        "翻身", "逆袭", "掌控人生", "有底气", "出人头地", "人生赢家", "发财",
    ]

    /// 手段拦截：禁止收敛，追问「希望通过 X 获得什么结果」
    static let methodAnchors: [(label: String, keywords: [String], domainId: String)] = [
        ("创业", ["创业", "开公司", "开店"], "startup_career"),
        ("考研", ["考研", "考研"], "learning_growth"),
        ("学习编程", ["学编程", "编程", "写代码"], "learning_growth"),
        ("写作", ["写作", "写书", "写小说"], "content_creation"),
        ("做自媒体", ["做自媒体", "自媒体", "短视频", "直播", "公众号"], "self_media"),
        ("做副业", ["做副业", "副业"], "wealth_income"),
        ("做电商", ["做电商", "电商", "跨境电商"], "startup_career"),
        ("做内容创作", ["做内容创作", "内容创作"], "content_creation"),
        ("投资", ["投资", "理财"], "wealth_income"),
        ("做项目", ["做项目"], "startup_career"),
        ("换行业", ["换行业", "转行"], "job_hunting"),
        ("提升能力", ["提升能力", "提升", "学习技能", "技能"], "learning_growth"),
        ("进大厂", ["进大厂"], "job_hunting"),
        ("搞钱", ["搞钱"], "wealth_income"),
        ("健身", ["健身", "锻炼"], "health_management"),
        ("学英语", ["学英语", "英语"], "exam_certification"),
        ("考证", ["考证", "考个证", "拿证"], "exam_certification"),
        ("考公", ["考公", "考编", "上岸"], "job_hunting"),
        ("读书", ["读书", "阅读"], "learning_growth"),
    ]

    /// 收敛前禁止作为最终结果
    static let forbiddenNonResults: [String] = [
        "创业", "学习", "赚钱方向", "找到方向", "找到赚钱方向", "找到人生方向",
        "成功", "改变命运", "提升自己", "变优秀", "变美", "变好看",
        "自由", "幸福", "被认可", "做自媒体", "学编程", "考研", "健身", "考证",
        "学英语", "读书", "考公", "自由职业", "移民", "内容定位", "稳定更新",
        "找到赚钱方向", "找到适合自己的赚钱方向", "获得收入", "增加收入", "减肥",
        "做副业", "做电商", "做内容创作", "做项目", "换行业", "转行",
        "提升能力", "学习技能", "进大厂", "搞钱",
    ]

    /// 愿景类首轮：跨领域结果展示
    static let visionShowcaseCandidates: [String] = [
        "获得副业收入", "获得理想工作", "获得10条真实认可反馈", "完成代表作品",
    ]

    static let candidateForbiddenFragments: [String] = [
        "创业", "做自媒体", "学习", "健身", "体系", "能力", "方向", "自由", "提升",
        "成功", "优秀", "成长", "发展", "意义", "里程碑", "行业认可", "事业成果",
    ]

    // MARK: - Public API

    static func domain(byId id: String) -> Domain? {
        domains.first { $0.id == id }
    }

    static func detectInterceptor(userInput: String) -> InterceptorKind {
        let corpus = stripped(userInput).lowercased()
        guard !corpus.isEmpty else {
            return .domain(domains.first { $0.id == "life_direction" }!)
        }

        if isVisionExpression(corpus) {
            return .vision
        }

        if let method = detectMethod(corpus) {
            return .method(label: method.label, domain: method.domain)
        }

        return .domain(resolveDomain(userInput: userInput))
    }

    static func classifyIntent(_ userInput: String) -> IntentLayer {
        let text = stripped(userInput)
        let corpus = text.lowercased()
        guard !corpus.isEmpty else { return .vision }

        if isForbiddenNonResult(text) {
            switch detectInterceptor(userInput: text) {
            case .method:
                return .method
            case .vision:
                return .vision
            case .domain:
                if isVisionExpression(corpus) || corpus.contains("方向") {
                    return .vision
                }
                return .method
            }
        }

        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: text) {
            return .result
        }

        if ResultClarificationResultLibraryV1.isStandardResult(text) {
            return .result
        }

        switch detectInterceptor(userInput: text) {
        case .vision:
            return .vision
        case .method:
            return .method
        case .domain:
            return .vision
        }
    }

    static func resolveDomain(userInput: String) -> Domain {
        let corpus = stripped(userInput).lowercased()
        guard !corpus.isEmpty else {
            return domains.first { $0.id == "life_direction" }!
        }

        if corpus.contains("变美") || corpus.contains("变好看") || corpus.contains("颜值")
            || corpus.contains("医美") || corpus.contains("吸脂") || corpus.contains("抽脂") {
            return domains.first { $0.id == "appearance" }!
        }
        if containsExamCertificationSignal(corpus) || corpus.contains("过线") {
            return domains.first { $0.id == "exam_certification" }!
        }
        if corpus.contains("脱单") || corpus.contains("找对象") || corpus.contains("伴侣")
            || corpus.contains("复合") || corpus.contains("长期关系") || corpus.contains("有人爱我") {
            return domains.first { $0.id == "dating" }!
        }
        if corpus.contains("赚钱") || corpus.contains("搞钱") || corpus.contains("经济独立")
            || corpus.contains("生活费不用愁") || corpus.contains("不缺钱") || corpus.contains("月入")
            || corpus.contains("年入") || corpus.contains("存") && corpus.contains("万")
            || containsWealthAssetObjectSignal(corpus) {
            return domains.first { $0.id == "wealth_income" }!
        }
        if corpus.contains("合作伙伴") || (corpus.contains("认识") && corpus.contains("人")) {
            return domains.first { $0.id == "social" }!
        }

        var best: (domain: Domain, score: Int)?
        for domain in domains {
            let score = domain.keywords.reduce(0) { partial, keyword in
                corpus.contains(keyword.lowercased()) ? partial + keyword.count : partial
            }
            if score > 0, score > (best?.score ?? 0) {
                best = (domain, score)
            }
        }

        if let best { return best.domain }

        if corpus.contains("暴富") || corpus.contains("发财") {
            return domains.first { $0.id == "wealth_income" }!
        }
        if corpus.contains("钱") || corpus.contains("赚") || containsWealthAssetObjectSignal(corpus) {
            return domains.first { $0.id == "wealth_income" }!
        }
        if corpus.contains("美") || corpus.contains("好看") {
            return domains.first { $0.id == "appearance" }!
        }

        return domains.first { $0.id == "life_direction" }!
    }

    static func legacyEngineCategory(for userInput: String) -> String {
        resolveDomain(userInput: userInput).legacyEngineCategory
    }

    static func candidates(for domain: Domain, alternateSet: Int = 0) -> [String] {
        if let intent = v1IntentDomain(for: domain) {
            return ResultClarificationResultLibraryV1.candidateTexts(for: intent, alternateSet: alternateSet)
        }
        let set = max(0, alternateSet)
        let pool = domain.candidates
        guard pool.count >= 4 else { return pool }
        if set == 0 { return Array(pool.prefix(4)) }
        let offset = (set * 4) % pool.count
        let rotated = Array(pool[offset...]) + Array(pool[..<offset])
        return Array(rotated.prefix(4))
    }

    static func plan(
        userInput: String,
        currentNode: String = "",
        alternateSet: Int = 0
    ) -> CandidatePlan? {
        let node = currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        let source = node.isEmpty ? userInput : node
        if shouldDeferToClassifier(source) { return nil }

        if let v1 = ResultClarificationResultLibraryV1.plan(
            userInput: userInput,
            alternateSet: alternateSet
        ) {
            return wrapV1Plan(v1, userInput: userInput, source: source)
        }

        return nil
    }

    private static func wrapV1Plan(
        _ v1: ResultClarificationResultLibraryV1.CandidatePlan,
        userInput: String,
        source: String
    ) -> CandidatePlan? {
        let legacyId = ResultClarificationResultLibraryV1.legacyDomainId(for: v1.domain)
        guard let domain = domain(byId: legacyId) ?? domains.first(where: { $0.id == legacyId }) else {
            return nil
        }
        let options = sanitizeOptions(
            ResultClarificationResultLibraryV1.sanitizeOptions(v1.options, lockedDomain: v1.domain)
        )
        guard options.count >= 1 else { return nil }

        let corpus = stripped(source).lowercased()
        let interceptor: InterceptorKind
        let intentLayer: IntentLayer
        if ResultClarificationResultLibraryV1.isStandardResult(source) {
            return nil
        } else if isVisionExpression(corpus) {
            interceptor = .vision
            intentLayer = .vision
        } else if detectMethod(corpus) != nil {
            interceptor = .method(label: detectMethod(corpus)!.label, domain: domain)
            intentLayer = .method
        } else {
            interceptor = .domain(domain)
            intentLayer = .vision
        }

        return CandidatePlan(
            domain: domain,
            interceptor: interceptor,
            intentLayer: intentLayer,
            gapLabel: "V2 表达覆盖 → 标准结果候选",
            questionLead: v1.questionLead,
            options: options,
            nextAction: "V2 表达覆盖 → V1 结果库",
            patternId: v1.patternId
        )
    }

    private static func v1IntentDomain(for domain: Domain) -> ResultClarificationResultLibraryV1.IntentDomain? {
        switch domain.id {
        case "wealth_income", "wealth_freedom":
            return .wealthIncome
        case "job_hunting", "exam_certification":
            return .jobHunting
        case "startup_career", "self_media", "content_creation":
            return .startupCareer
        case "health_management":
            return .healthManagement
        case "appearance":
            return .appearance
        case "dating", "marriage_family", "social":
            return .relationship
        case "discipline", "time_management":
            return .discipline
        case "life_direction", "dream_achievement", "emotion_psychology", "learning_growth",
             "hobby", "spirituality", "living_environment":
            return .lifeDirection
        default:
            return nil
        }
    }

    static func firstRoundPlan(userInput: String, alternateSet: Int = 0) -> CandidatePlan? {
        plan(userInput: userInput, alternateSet: alternateSet)
    }

    private static func domainQuestionLead(
        for domain: Domain,
        userInput: String
    ) -> String {
        let label = stripped(userInput)
        switch domain.id {
        case "appearance":
            return "你想变美，主要想先具体改善哪一类结果？"
        case "wealth_income", "wealth_freedom":
            return "你说的赚钱/财富目标，具体更想先得到哪种结果？"
        case "job_hunting":
            return "你说的求职目标，具体更想先拿到哪种结果？"
        case "health_management":
            return "你说的健康目标，具体更想先改善哪项结果？"
        case "dating":
            return "你说的关系目标，具体更想先达成哪种结果？"
        case "learning_exam":
            return "你说的学习/考试目标，具体更想先达成哪种结果？"
        case "content_business":
            return "你说的内容/事业目标，具体更想先做成哪种结果？"
        case "life_direction":
            return label.isEmpty
                ? "这个长期方向，具体更想先落到哪种可验证结果？"
                : "「\(label)」这个方向，具体更想先落到哪种可验证结果？"
        default:
            return label.isEmpty
                ? "这个目标，具体更想先落到哪种结果？"
                : "「\(label)」具体更想先落到哪种结果？"
        }
    }

    static func isResultLayer(_ text: String) -> Bool {
        ResultClarificationResultLibraryV1.isStandardResult(text)
    }

    static func isForbiddenNonResult(_ text: String) -> Bool {
        let corpus = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !corpus.isEmpty else { return false }
        for marker in forbiddenNonResults {
            if matchesForbiddenMarker(marker, in: corpus) { return true }
        }
        if methodAnchors.contains(where: { anchor in
            anchor.keywords.contains(where: { matchesForbiddenMarker($0, in: corpus) })
        }) {
            let hasResultVerb = ["获得", "通过", "完成", "达到", "发布", "确认", "进入"].contains { corpus.contains($0) }
            let hasMetric = corpus.range(of: #"\d+"#, options: .regularExpression) != nil
                || ["万", "元", "个", "位", "场", "次", "分", "天"].contains { corpus.contains($0) }
            return !(hasResultVerb || hasMetric)
        }
        if visionMarkers.contains(where: { matchesForbiddenMarker($0, in: corpus) }) {
            return !corpus.contains("获得") && !corpus.contains("通过") && !corpus.contains("减")
        }
        if corpus.contains("找到") && corpus.contains("方向") {
            return !corpus.contains("获得") && !corpus.contains("通过")
        }
        return false
    }

    static func isAllowedResultCandidate(_ text: String) -> Bool {
        candidateRejectionReason(text) == nil
    }

    static func candidateRejectionReason(_ text: String) -> String? {
        let candidate = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !candidate.isEmpty else { return "空候选" }
        if ResultClarificationResultLibraryV1.isStandardResult(candidate) {
            return nil
        }
        return "不在 V1 标准结果库（20 个固定结果）"
    }

    private static func matchesForbiddenMarker(_ marker: String, in corpus: String) -> Bool {
        if corpus == marker.lowercased() { return true }
        let ambiguous = ["创业", "学习", "写作", "考研", "成功", "自由", "优秀", "幸福"]
        if ambiguous.contains(marker) { return corpus == marker.lowercased() }
        return corpus.contains(marker.lowercased())
    }

    static func sanitizeOptions(_ options: [String]) -> [String] {
        ResultClarificationResultCandidateGenerator.sanitizeOptions(options)
    }

    static var allCandidates: [String] {
        ResultClarificationResultLibraryV1.allResults.map(\.text)
    }

    static var promptSection: String {
        ResultClarificationResultLibraryV1.promptSection
    }

    // MARK: - Private

    private static let moneyDirectionOptions = [
        "主业提收方向",
        "低风险副业方向",
        "技能变现方向",
        "小生意/产品方向",
    ]

    private static func shouldDeferToClassifier(_ text: String) -> Bool {
        let corpus = stripped(text).lowercased()
        let classifierOwnedSignals = [
            "优秀学生", "优秀毕业生", "优秀干部", "三好学生",
            "拿奖", "奖学金", "国奖", "奖项",
            "产品", "付费用户", "长期使用", "留存", "ai不拉跨", "页面可信", "闭环跑通",
            "经济独立", "生活费不用愁", "存够安全感", "赚第一桶金",
            "商业闭环", "复购", "私域成交", "转介绍", "做项目",
            "换工作", "工作舒服", "领导认可", "简历", "工作稳定", "核心岗位", "年薪",
            "学会英语", "会写代码", "独立开发", "会做ui", "会用ai开发", "表达清楚", "提高写作", "提升表达",
            "身体好", "不痛苦", "精神稳定", "睡得安稳",
            "有人爱我", "有人陪", "不孤独", "结婚", "复合", "长期关系",
            "妈妈放心", "父母放心", "和妈妈沟通", "家里开销",
            "内容有人看", "账号做起来", "靠内容赚钱", "写出代表作", "文章阅读", "知识付费收入", "代表作",
            "支付流程跑通", "复购用户", "ai准确率",
            "血脂正常", "肠胃稳定", "毕业论文", "figma原型",
            "减少内耗", "不刷短剧",
        ]
        return classifierOwnedSignals.contains { corpus.localizedCaseInsensitiveContains($0) }
    }

    private static func amountPreservingWealthCandidates(
        for text: String,
        domain: Domain
    ) -> [String]? {
        guard domain.id == "wealth_income" || domain.id == "wealth_freedom" else { return nil }
        guard let amount = firstMoneyAmount(in: text) else { return nil }
        return [
            "累计赚到\(amount)",
            "攒够\(amount)资产",
            "存款达到\(amount)",
            "获得\(amount)现金流",
        ]
    }

    private static func firstMoneyAmount(in text: String) -> String? {
        let normalized = stripped(text)
        guard !normalized.isEmpty else { return nil }
        let patterns = [
            #"\d+(?:\.\d+)?\s*(?:亿|千万|百万|万|元)"#,
            #"\d+(?:\.\d+)?\s*(?:w|W)"#,
        ]
        for pattern in patterns {
            if let range = normalized.range(of: pattern, options: .regularExpression) {
                return String(normalized[range]).replacingOccurrences(of: " ", with: "")
            }
        }
        return nil
    }

    private static func isMoneyDirectionConfusion(_ text: String) -> Bool {
        let c = stripped(text).lowercased()
        let hasMoneyIntent = c.contains("赚钱") || c.contains("搞钱") || c.contains("挣钱") || c.contains("赚到钱")
            || c.contains("副业") || c.contains("收入") || c.contains("提收") || c.contains("涨薪")
            || c.contains("月入") || c.contains("月薪") || c.contains("变现")
        let hasDirectionGap = c.contains("不知道") || c.contains("没方向") || c.contains("没有方向")
            || c.contains("不知道做什么") || c.contains("不知道干什么") || c.contains("不知道做啥")
            || c.contains("不知做什么") || c.contains("不知做啥") || c.contains("没思路")
            || c.contains("不知道选") || c.contains("选什么方向") || c.contains("不会选")
        return hasMoneyIntent && hasDirectionGap
    }

    private static func isVisionExpression(_ corpus: String) -> Bool {
        if corpus.contains("财富自由") || corpus.contains("财务自由") {
            return false
        }
        if visionMarkers.contains(where: { corpus == $0.lowercased() }) { return true }
        if corpus.hasSuffix("成功") && corpus.count <= 6 { return true }
        return visionMarkers.contains(where: { corpus.contains($0.lowercased()) && corpus.count <= 12 })
    }

    private static func detectMethod(_ corpus: String) -> (label: String, domain: Domain)? {
        for anchor in methodAnchors {
            if anchor.keywords.contains(where: { corpus.contains($0.lowercased()) }) {
                guard let domain = domain(byId: anchor.domainId) else { continue }
                return (anchor.label, domain)
            }
        }
        return nil
    }

    private static func containsExamCertificationSignal(_ corpus: String) -> Bool {
        let examSignals = [
            "英语六级", "英语四级", "六级", "四级", "cet6", "cet-6", "cet4", "cet-4",
            "学英语", "雅思", "托福", "考证", "证书", "考试认证",
        ]
        return examSignals.contains { corpus.localizedCaseInsensitiveContains($0) }
    }

    private static func containsWealthAssetObjectSignal(_ corpus: String) -> Bool {
        [
            "别墅", "豪宅", "房子", "房产", "买房", "住宅",
            "轿车", "车子", "豪车", "汽车", "跑车", "资产",
        ].contains { corpus.localizedCaseInsensitiveContains($0) }
    }

    private static func visionQuestionLead(for label: String) -> String {
        if label.isEmpty { return "你认为哪种情况更接近你的目标？" }
        return "你认为哪种情况更接近「\(label)」？"
    }

    private static func stripped(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望", "目标是", "计划"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s
    }
}
