//
//  ResultClarificationResultLibraryV1.swift
//  mylifeos
//
//  结果澄清 V1 稳定版 · Result Backbone
//  系统唯一允许输出的 20 个标准结果；禁止发散、跨域、误收敛、自创结果。
//

import Foundation

enum ResultClarificationResultLibraryV1 {

    // MARK: - Types

    enum IntentDomain: String, CaseIterable, Equatable {
        case wealthIncome = "wealth_income"
        case jobHunting = "job_hunting"
        case startupCareer = "startup_career"
        case healthManagement = "health_management"
        case appearance = "appearance"
        case relationship = "relationship"
        case socialConnection = "social_connection"
        case discipline = "discipline"
        case lifeDirection = "life_direction"

        var displayName: String {
            switch self {
            case .wealthIncome: return "财富收入"
            case .jobHunting: return "求职就业"
            case .startupCareer: return "创业事业"
            case .healthManagement: return "健康管理"
            case .appearance: return "形象提升"
            case .relationship: return "关系"
            case .socialConnection: return "社交人际"
            case .discipline: return "自律执行"
            case .lifeDirection: return "人生方向"
            }
        }

        var legacyEngineCategory: String {
            switch self {
            case .wealthIncome: return "财富"
            case .jobHunting: return "职业"
            case .startupCareer: return "事业"
            case .healthManagement: return "健康"
            case .appearance: return "健康"
            case .relationship: return "恋爱"
            case .socialConnection: return "社交"
            case .discipline: return "学习"
            case .lifeDirection: return "人生方向"
            }
        }
    }

    struct StandardResult: Equatable {
        let id: String
        let text: String
        let domain: IntentDomain
    }

    struct CandidatePlan: Equatable {
        let domain: IntentDomain
        let questionLead: String
        let options: [String]
        let patternId: String
    }

    // MARK: - 20 Fixed Results

    static let allResults: [StandardResult] = [
        StandardResult(id: "wealth.side_income", text: "获得副业收入", domain: .wealthIncome),
        StandardResult(id: "wealth.monthly_raise", text: "增加月收入（+3000以上）", domain: .wealthIncome),
        StandardResult(id: "wealth.first_pot", text: "获得第一桶金（1万+）", domain: .wealthIncome),
        StandardResult(id: "wealth.stable_cashflow", text: "获得稳定现金流", domain: .wealthIncome),

        StandardResult(id: "job.offer", text: "获得Offer", domain: .jobHunting),
        StandardResult(id: "job.interview", text: "获得面试机会", domain: .jobHunting),
        StandardResult(id: "job.career_switch", text: "完成转行", domain: .jobHunting),

        StandardResult(id: "startup.first_paid_user", text: "获得第一位付费用户", domain: .startupCareer),
        StandardResult(id: "startup.hundred_users", text: "获得100用户", domain: .startupCareer),
        StandardResult(id: "startup.first_product", text: "获得第一个可上线产品", domain: .startupCareer),

        StandardResult(id: "health.lose_5kg", text: "减重5kg", domain: .healthManagement),
        StandardResult(id: "health.lose_10kg", text: "减重10kg", domain: .healthManagement),
        StandardResult(id: "health.exercise_habit", text: "形成稳定运动习惯（30天）", domain: .healthManagement),

        StandardResult(id: "appearance.body_fat", text: "提升体脂/减脂成功", domain: .appearance),
        StandardResult(id: "appearance.skin", text: "改善皮肤状态", domain: .appearance),
        StandardResult(id: "appearance.overall_score", text: "提升整体形象评分", domain: .appearance),

        StandardResult(id: "relationship.single", text: "脱单", domain: .relationship),
        StandardResult(id: "relationship.stable", text: "建立稳定恋爱关系", domain: .relationship),

        StandardResult(id: "social.five_friends", text: "结识5位新朋友", domain: .socialConnection),
        StandardResult(id: "social.deep_friend", text: "建立1位深聊朋友", domain: .socialConnection),
        StandardResult(id: "social.circle", text: "加入稳定圈子", domain: .socialConnection),
        StandardResult(id: "social.friend_group", text: "建立稳定朋友圈", domain: .socialConnection),

        StandardResult(id: "discipline.execute_30d", text: "连续执行计划30天（无中断）", domain: .discipline),

        StandardResult(id: "life.direction", text: "找到明确人生方向", domain: .lifeDirection),
    ]

    static var resultCount: Int { allResults.count }

    /// 禁止作为最终结果收敛（愿景/手段/方向）
    static let forbiddenNonResults: [String] = [
        "创业", "做自媒体", "成功", "自由", "改变命运", "赚钱", "学习", "提升自己",
        "变优秀", "幸福", "被认可", "有底气", "翻身", "逆袭", "掌控人生",
        "自由职业", "考证", "健身", "学英语", "读书", "考公", "移民",
        "找到方向", "找到赚钱方向", "找到人生方向", "提升能力", "搞钱",
    ]

    /// 手段锚点 → 锁定创业/财富等领域后展示该领域 20 库中的结果
    static let methodAnchors: [(label: String, keywords: [String], domain: IntentDomain)] = [
        ("创业", ["创业", "开公司", "开店"], .startupCareer),
        ("做项目", ["做项目"], .startupCareer),
        ("做产品", ["做产品"], .startupCareer),
        ("做自媒体", ["做自媒体", "自媒体", "短视频", "直播", "公众号"], .startupCareer),
        ("做副业", ["做副业", "副业"], .wealthIncome),
        ("搞钱", ["搞钱"], .wealthIncome),
        ("投资", ["投资", "理财"], .wealthIncome),
        ("健身", ["健身", "锻炼"], .healthManagement),
        ("学英语", ["学英语", "英语"], .jobHunting),
        ("考证", ["考证", "考个证", "拿证"], .jobHunting),
        ("考公", ["考公", "考编", "上岸"], .jobHunting),
        ("读书", ["读书", "阅读"], .discipline),
        ("学习", ["学习", "学编程", "编程"], .lifeDirection),
    ]

    // MARK: - Public API

    static func results(for domain: IntentDomain) -> [StandardResult] {
        allResults.filter { $0.domain == domain }
    }

    static func candidateTexts(for domain: IntentDomain, alternateSet: Int = 0) -> [String] {
        let pool = results(for: domain).map(\.text)
        guard pool.count > 4 else { return pool }
        let set = max(0, alternateSet)
        if set == 0 { return Array(pool.prefix(4)) }
        let offset = (set * 4) % pool.count
        let rotated = Array(pool[offset...]) + Array(pool[..<offset])
        return Array(rotated.prefix(4))
    }

    static func matchStandardResult(_ text: String) -> StandardResult? {
        let trimmed = stripped(text)
        guard !trimmed.isEmpty else { return nil }
        let corpus = trimmed.lowercased()

        if let exact = allResults.first(where: { $0.text.lowercased() == corpus }) {
            return exact
        }

        for result in allResults {
            let rt = result.text.lowercased()
            if normalizedMatch(corpus, result: rt) { return result }
            if corpus.contains(rt) { return result }
            if rt.contains(corpus), corpus.count >= 8 { return result }
        }
        return nil
    }

    static func isStandardResult(_ text: String) -> Bool {
        matchStandardResult(text) != nil
    }

    static func isForbiddenNonResult(_ text: String) -> Bool {
        let corpus = stripped(text).lowercased()
        guard !corpus.isEmpty else { return false }
        if isStandardResult(text) { return false }
        let hasResultVerb = ["获得", "通过", "完成", "达到", "建立", "形成", "连续"].contains { corpus.contains($0) }
        if hasResultVerb,
           ["收入", "offer", "面试", "用户", "客户", "产品", "资格", "录取"].contains(where: { corpus.contains($0.lowercased()) }) {
            return false
        }
        for marker in forbiddenNonResults {
            if matchesForbiddenMarker(marker, in: corpus) { return true }
        }
        if methodAnchors.contains(where: { anchor in
            anchor.keywords.contains(where: { matchesForbiddenMarker($0, in: corpus) })
        }) {
            return !hasResultVerb
        }
        if ["成功", "自由", "优秀", "幸福", "改变命运"].contains(where: { matchesForbiddenMarker($0, in: corpus) }) {
            return !corpus.contains("获得") && !corpus.contains("完成") && !corpus.contains("建立")
        }
        return false
    }

    static func detectMixedDomains(in text: String) -> Bool {
        let corpus = stripped(text).lowercased()
        guard !corpus.isEmpty else { return false }
        var hitDomains = Set<IntentDomain>()
        for domain in IntentDomain.allCases {
            if domainKeywords[domain]?.contains(where: { corpus.contains($0) }) == true {
                hitDomains.insert(domain)
            }
        }
        for result in allResults where corpus.contains(result.text.lowercased()) {
            hitDomains.insert(result.domain)
        }
        return hitDomains.count > 1
    }

    /// 领域识别 → 映射到 20 库中该领域的候选
    static func resolveIntentDomain(userInput: String) -> IntentDomain {
        let corpus = stripped(userInput).lowercased()
        guard !corpus.isEmpty else { return .lifeDirection }

        if let method = detectMethod(corpus) { return method.domain }

        var best: (domain: IntentDomain, score: Int)?
        for (domain, keywords) in domainKeywords {
            let score = keywords.reduce(0) { partial, keyword in
                corpus.contains(keyword) ? partial + keyword.count : partial
            }
            if score > 0, score > (best?.score ?? 0) {
                best = (domain, score)
            }
        }
        if let best { return best.domain }

        if corpus.contains("钱") || corpus.contains("赚") || corpus.contains("收入") || corpus.contains("发财") {
            return .wealthIncome
        }
        if corpus.contains("美") || corpus.contains("帅") || corpus.contains("颜值") {
            return .appearance
        }
        if corpus.contains("朋友") || corpus.contains("社交") || corpus.contains("人脉")
            || corpus.contains("圈子") || corpus.contains("归属") {
            return .socialConnection
        }
        if corpus.contains("迷茫") || corpus.contains("方向") || corpus.contains("未来") {
            return .lifeDirection
        }

        return .lifeDirection
    }

    static func plan(userInput: String, alternateSet: Int = 0) -> CandidatePlan? {
        let source = stripped(userInput)
        guard !source.isEmpty else { return nil }

        if detectMixedDomains(in: source) {
            return CandidatePlan(
                domain: resolveIntentDomain(userInput: source),
                questionLead: "你提到了多个不同方向的目标。请先选一个最想先达成的结果：",
                options: candidateTexts(for: resolveIntentDomain(userInput: source), alternateSet: alternateSet),
                patternId: "mixed_goal_split"
            )
        }

        if isStandardResult(source) {
            return nil
        }

        let corpus = source.lowercased()

        if isVisionExpression(corpus) {
            let domain = resolveIntentDomain(userInput: source)
            let v2Options = ResultClarificationResultSystemV2.candidateResults(
                expression: source,
                domain: domain,
                alternateSet: alternateSet
            )
            return CandidatePlan(
                domain: domain,
                questionLead: ResultClarificationResultSystemV2.plan(userInput: source, alternateSet: alternateSet)?
                    .questionLead ?? visionQuestionLead(for: source, domain: domain),
                options: v2Options.count >= 2
                    ? sanitizeOptions(v2Options, lockedDomain: domain)
                    : candidateTexts(for: domain, alternateSet: alternateSet),
                patternId: "vision_to_domain_results_v2"
            )
        }

        if let method = detectMethod(corpus) {
            let v2Options = ResultClarificationResultSystemV2.candidateResults(
                expression: source,
                domain: method.domain,
                alternateSet: alternateSet
            )
            return CandidatePlan(
                domain: method.domain,
                questionLead: "你希望通过「\(method.label)」获得哪种结果？",
                options: v2Options.count >= 2
                    ? sanitizeOptions(v2Options, lockedDomain: method.domain)
                    : candidateTexts(for: method.domain, alternateSet: alternateSet),
                patternId: "method_to_domain_results_v2"
            )
        }

        let domain = resolveIntentDomain(userInput: source)
        let v2Options = ResultClarificationResultSystemV2.candidateResults(
            expression: source,
            domain: domain,
            alternateSet: alternateSet
        )
        let options = v2Options.count >= 2
            ? sanitizeOptions(v2Options, lockedDomain: domain)
            : candidateTexts(for: domain, alternateSet: alternateSet)
        return CandidatePlan(
            domain: domain,
            questionLead: ResultClarificationResultSystemV2.plan(userInput: source, alternateSet: alternateSet)?
                .questionLead ?? domainQuestionLead(for: domain, userInput: source),
            options: options,
            patternId: "domain_result_library_v2"
        )
    }

    static func sanitizeOptions(_ options: [String], lockedDomain: IntentDomain? = nil) -> [String] {
        var seen = Set<String>()
        var cleaned: [String] = []
        for raw in options {
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            guard isStandardResult(text) || matchStandardResult(text) != nil else { continue }
            guard let result = matchStandardResult(text) else { continue }
            if let lockedDomain, result.domain != lockedDomain { continue }
            let key = result.id
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            cleaned.append(result.text)
        }
        return cleaned
    }

    static func legacyDomainId(for domain: IntentDomain) -> String {
        domain.rawValue
    }

    static func isVisionInput(_ userInput: String) -> Bool {
        isVisionExpression(stripped(userInput).lowercased())
    }

    static func methodAnchor(in userInput: String) -> (label: String, domain: IntentDomain)? {
        detectMethod(stripped(userInput).lowercased())
    }

    static var promptSection: String {
        """
        # 结果库 V1（20 个固定标准结果 · 唯一允许收敛层）

        架构：用户输入 → Intent 领域识别 → 映射到 20 库候选 → 用户选择 → 确认 → 验证目标
        禁止：发散候选 · 跨域推荐 · 自创结果 · 愿景/手段直接收敛

        20 个标准结果：
        \(allResults.enumerated().map { "\($0.offset + 1). \($0.element.text)" }.joined(separator: "\n"))

        禁止收敛：\(forbiddenNonResults.prefix(8).joined(separator: " · "))
        """
    }

    // MARK: - Private

    private static let domainKeywords: [IntentDomain: [String]] = [
        .wealthIncome: [
            "赚钱", "搞钱", "发财", "有钱", "收入", "工资", "月薪", "存款", "攒钱",
            "副业", "现金流", "负债", "储蓄", "投资", "暴富", "财富自由", "财务自由",
            "被动收入", "经济独立", "月入", "年入", "生活费",
            "别墅", "豪宅", "房子", "房产", "买房", "住宅", "轿车", "车子", "豪车", "汽车", "跑车", "资产",
        ],
        .jobHunting: [
            "求职", "面试", "offer", "跳槽", "转行", "晋升", "实习", "找工作", "就业",
            "涨薪", "进大厂", "考编", "考公", "上岸", "换工作", "工作",
        ],
        .startupCareer: [
            "创业", "事业", "业务", "公司", "产品", "客户", "营收", "品牌", "团队",
            "自媒体", "短视频", "直播", "公众号", "项目", "付费用户", "用户", "上线", "mvp",
        ],
        .healthManagement: [
            "健康", "减肥", "减重", "增肌", "体能", "睡眠", "饮食", "运动", "变瘦", "健身",
        ],
        .appearance: [
            "变美", "变好看", "变帅", "形象", "穿搭", "护肤", "皮肤", "发型", "气质",
            "颜值", "体态", "外貌", "减脂", "塑形", "妆容",
        ],
        .relationship: [
            "脱单", "恋爱", "找对象", "伴侣", "相亲", "约会", "单身", "结婚", "谈恋爱",
        ],
        .socialConnection: [
            "朋友", "很多朋友", "真正的朋友", "社交", "人脉", "圈子", "归属", "同频",
            "认识人", "认识新朋友", "交朋友", "朋友圈",
        ],
        .discipline: [
            "自律", "拖延", "执行力", "专注", "早起", "坚持", "完成率", "行动", "内耗",
        ],
        .lifeDirection: [
            "迷茫", "没方向", "不知道做什么", "人生方向", "意义", "价值观", "转型",
            "成功", "改变命运", "未来", "改变人生",
        ],
    ]

    private static func stripped(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isVisionExpression(_ corpus: String) -> Bool {
        let markers = ["成功", "改变命运", "自由", "优秀", "幸福", "证明自己", "被认可",
                       "翻身", "逆袭", "掌控人生", "有底气", "人生赢家"]
        return markers.contains(where: { matchesForbiddenMarker($0, in: corpus) })
    }

    private static func detectMethod(_ corpus: String) -> (label: String, domain: IntentDomain)? {
        for anchor in methodAnchors {
            if anchor.keywords.contains(where: { matchesForbiddenMarker($0, in: corpus) }) {
                return (anchor.label, anchor.domain)
            }
        }
        return nil
    }

    private static func matchesForbiddenMarker(_ marker: String, in corpus: String) -> Bool {
        if corpus == marker.lowercased() { return true }
        let ambiguous = ["创业", "学习", "成功", "自由", "优秀", "幸福", "健身"]
        if ambiguous.contains(marker) { return corpus == marker.lowercased() }
        return corpus.contains(marker.lowercased())
    }

    private static func normalizedMatch(_ corpus: String, result: String) -> Bool {
        let aliases: [String: [String]] = [
            "获得稳定现金流": ["被动收入覆盖生活费", "稳定现金流", "被动收入"],
            "获得Offer": ["offer", "获得offer", "拿到offer"],
            "获得100用户": ["100用户", "100位用户", "100个用户", "获得100个付费用户", "100个付费用户"],
            "获得第一位付费用户": ["第一位付费用户", "第一个付费用户", "首批付费用户"],
            "减重5kg": ["减5kg", "减5公斤", "减重5公斤"],
            "减重10kg": ["减10kg", "减10公斤", "减重10公斤", "减重10斤"],
            "找到明确人生方向": ["明确人生方向"],
            "连续执行计划30天（无中断）": ["连续30天", "坚持30天", "连续执行30天"],
        ]
        guard let keys = aliases.first(where: { $0.key.lowercased() == result })?.value else {
            return false
        }
        return keys.contains(where: { corpus.contains($0.lowercased()) })
    }

    private static func visionQuestionLead(for input: String, domain: IntentDomain) -> String {
        let label = stripped(input)
        return "「\(label)」还太抽象。在\(domain.displayName)领域，你更想先达成哪种可验证结果？"
    }

    private static func domainQuestionLead(for domain: IntentDomain, userInput: String) -> String {
        let label = stripped(userInput)
        switch domain {
        case .wealthIncome:
            return "你说的赚钱/财富目标，具体更想先得到哪种结果？"
        case .jobHunting:
            return "你说的求职目标，具体更想先拿到哪种结果？"
        case .startupCareer:
            return "你希望通过创业/项目获得哪种结果？"
        case .healthManagement:
            return "你说的健康目标，具体更想先改善哪项结果？"
        case .appearance:
            return "你想变美/变帅，主要想先具体改善哪一类结果？"
        case .relationship:
            return "你说的关系目标，具体更想先达成哪种结果？"
        case .socialConnection:
            return "我先把「\(label)」压成几个社交结果；不准就选 E 自己说。你更接近哪一种？"
        case .discipline:
            return "你说的自律/执行目标，具体更想先达成哪种结果？"
        case .lifeDirection:
            return label.isEmpty
                ? "你现在最缺的是哪种可验证的人生方向结果？"
                : "「\(label)」具体更想先落到哪种可验证结果？"
        }
    }
}
