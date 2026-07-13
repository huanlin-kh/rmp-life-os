//
//  ResultClarificationCaseLibrary.swift
//  mylifeos
//
//  第二代 · 语义锚点库（训练题 + 回归测试，不是对话大脑）
//  对外只通过 ResultClarificationSemanticAnchor.resolve 输出 domain + goalType。
//  遗留 API（focusedCandidates 等）仅供追问树 fallback，不得作为首轮对话决策。
//

import Foundation

enum ResultClarificationCaseLibrary {
    private static var injectedDataDirectory: URL?

    static func configureDataDirectory(_ url: URL?) {
        injectedDataDirectory = url
    }

    private static func data(named name: String) -> Data? {
        if let url = Bundle.main.url(forResource: name, withExtension: "json"),
           let data = try? Data(contentsOf: url) {
            return data
        }
        if let url = injectedDataDirectory?.appendingPathComponent("\(name).json"),
           let data = try? Data(contentsOf: url) {
            return data
        }
        return nil
    }

    // MARK: - Types

    struct Category: Equatable {
        let id: String
        /// 二级结果库展示名（如「财富类」）
        let displayName: String
        /// 15 个一级分类之一（如「财富」「事业」）
        let primaryCategory: String
        let options: [String]
        /// 注入给 AI 的推荐逻辑说明（仅系统内部）
        let recommendationHints: String?
    }

    struct AbstractMapping: Equatable {
        let expression: String
        let categoryId: String
    }

    struct MatchResult: Equatable {
        let category: Category
        /// 命中的抽象表达（若有）
        let matchedExpression: String?
        let score: Int
        let matchedKeywords: [String]
        /// 二级分类（如「收入增长」「MVP完成」）
        let subCategory: String
    }

    struct Recommendation: Equatable {
        let option: String
        let reason: String
        let allOptions: [String]
    }

    /// 15×20 标准通俗歧义节点（input + 4 options）
    struct StandardTemplate: Equatable {
        let input: String
        let primaryCategory: String
        let options: [String]
    }

    struct StandardTemplateMatch: Equatable {
        let template: StandardTemplate
        let matchedInput: String
    }

    private struct AbstractRecord: Decodable {
        let abstractInput: String
        let categoryId: String
    }

    private struct SpecificResultRecord: Decodable {
        let category: String
        let specificResults: [String]
    }

    private struct SubCategoryRecord: Decodable {
        let category: String
        let subCategories: [String]
    }

    private struct StandardTemplateNodeRecord: Decodable {
        let input: String
        let options: [String]
    }

    private struct StandardTemplateCategoryRecord: Decodable {
        let category: String
        let nodes: [StandardTemplateNodeRecord]
    }

    private struct StandardTemplatesFile: Decodable {
        let version: Int
        let categories: [StandardTemplateCategoryRecord]
    }

    // MARK: - 一级分类（15）

    static let primaryCategories: [String] = [
        "财富", "事业", "产品", "职业", "学习", "考试", "技能",
        "健康", "减肥", "恋爱", "社交", "家庭", "情绪", "内容创作", "人生方向",
    ]

    /// 严格可验证结果库（从 Data/ResultClarificationSpecificResults.json 加载）
    static let specificResultsByCategory: [String: [String]] = loadSpecificResults()

    /// 860+ 抽象表达库（从 Data/ResultClarificationAbstractInputs.json 加载）
    static let abstractMappings: [AbstractMapping] = loadAbstractMappings()

    /// 长词优先的抽象表达序（避免每次 match 都 sort 860+ 条）
    private static let abstractMappingsByLength: [AbstractMapping] = abstractMappings.sorted {
        $0.expression.count > $1.expression.count
    }

    /// 二级分类库（从 Data/ResultClarificationSubCategories.json 加载）
    static let subCategoriesByPrimary: [String: [String]] = loadSubCategories()

    /// 300 标准通俗歧义节点（从 Data/ResultClarificationStandardTemplates.json 加载）
    static let standardTemplates: [StandardTemplate] = loadStandardTemplates()

    /// 长词优先的标准模板序（精确/子串匹配）
    private static let standardTemplatesByLength: [StandardTemplate] = standardTemplates.sorted {
        $0.input.count > $1.input.count
    }

    /// 标准模板总数（15×20=300）
    static let standardTemplateCount: Int = standardTemplates.count

    // MARK: - 二级结果库（选项来自 strict specificResults JSON）

    private struct CategoryDef {
        let id: String
        let displayName: String
        let primaryCategory: String
        /// 若与 primaryCategory 不同，从此分类取 specificResults（如创业类用事业库）
        let resultsCategory: String
        let recommendationHints: String?
    }

    private static let categoryDefs: [CategoryDef] = [
        .init(
            id: "wealth", displayName: "财富类", primaryCategory: "财富", resultsCategory: "财富",
            recommendationHints: """
            创业/产品语境：优先「完成第一笔非工资收入」或「建立稳定现金流来源」
            被动收入语境：优先「被动收入覆盖全部支出」或「被动收入覆盖基本生活费」
            储蓄语境：优先「存款达到100万元」或「建立6个月生活备用金」
            收入提升语境：优先对应月收入或副业月收入档位
            """
        ),
        .init(
            id: "career", displayName: "事业类", primaryCategory: "事业", resultsCategory: "事业",
            recommendationHints: """
            早期验证：优先「完成一次商业模式验证」或「获得第一个真实客户」
            收入语境：优先「获得第一笔业务收入」或「业务月收入达到1万元」
            交付语境：优先「建立一个可持续交付流程」或「完成一次付费交付」
            """
        ),
        .init(id: "startup", displayName: "创业类", primaryCategory: "事业", resultsCategory: "事业", recommendationHints: nil),
        .init(
            id: "product", displayName: "产品类", primaryCategory: "产品", resultsCategory: "产品",
            recommendationHints: """
            早期验证：优先「完成MVP版本」或「验证一个核心需求是否成立」
            付费验证：优先「验证用户是否愿意付费」或「获得第一个付费用户」
            体验验证：优先「获得10份有效用户反馈」或「完成一次完整用户体验流程」
            """
        ),
        .init(id: "self_discipline", displayName: "自律类", primaryCategory: "技能", resultsCategory: "技能", recommendationHints: nil),
        .init(id: "learning", displayName: "学习类", primaryCategory: "学习", resultsCategory: "学习", recommendationHints: nil),
        .init(id: "english", displayName: "英语类", primaryCategory: "学习", resultsCategory: "考试", recommendationHints: nil),
        .init(id: "exam", displayName: "考试类", primaryCategory: "考试", resultsCategory: "考试", recommendationHints: nil),
        .init(id: "honor", displayName: "荣誉奖项类", primaryCategory: "荣誉奖项", resultsCategory: "荣誉奖项", recommendationHints: nil),
        .init(id: "skill", displayName: "技能类", primaryCategory: "技能", resultsCategory: "技能", recommendationHints: nil),
        .init(id: "weight_loss", displayName: "减肥类", primaryCategory: "减肥", resultsCategory: "减肥", recommendationHints: nil),
        .init(id: "health", displayName: "健康类", primaryCategory: "健康", resultsCategory: "健康", recommendationHints: nil),
        .init(id: "dating", displayName: "恋爱类", primaryCategory: "恋爱", resultsCategory: "恋爱", recommendationHints: nil),
        .init(id: "social", displayName: "社交类", primaryCategory: "社交", resultsCategory: "社交", recommendationHints: nil),
        .init(id: "family", displayName: "家庭类", primaryCategory: "家庭", resultsCategory: "家庭", recommendationHints: nil),
        .init(id: "emotion", displayName: "情绪类", primaryCategory: "情绪", resultsCategory: "情绪", recommendationHints: nil),
        .init(id: "life_direction", displayName: "人生方向类", primaryCategory: "人生方向", resultsCategory: "人生方向", recommendationHints: nil),
        .init(id: "content_creation", displayName: "内容创作类", primaryCategory: "内容创作", resultsCategory: "内容创作", recommendationHints: nil),
        .init(id: "career_development", displayName: "职业发展类", primaryCategory: "职业", resultsCategory: "职业", recommendationHints: nil),
        .init(id: "investment", displayName: "投资理财类", primaryCategory: "财富", resultsCategory: "财富", recommendationHints: nil),
    ]

    static let categories: [Category] = categoryDefs.map { def in
        Category(
            id: def.id,
            displayName: def.displayName,
            primaryCategory: def.primaryCategory,
            options: specificResultsByCategory[def.resultsCategory] ?? [],
            recommendationHints: def.recommendationHints
        )
    }

    /// 取某一级分类下的全部可验证结果（供归类器/验证目标模块使用）
    static func specificResults(for primaryCategory: String) -> [String] {
        specificResultsByCategory[primaryCategory] ?? []
    }

    /// 具体目标库 V1（500+）注入 AI 系统提示词；命中后禁止进入抽象表达库。
    static func buildSpecificGoalLibraryPromptSection() -> String {
        let orderedCategories = [
            "财富", "考试", "荣誉奖项", "产品", "事业", "职业", "学习", "技能",
            "健康", "减肥", "恋爱", "社交", "家庭", "情绪", "内容创作", "人生方向",
        ]
        var lines = [
            "## 具体目标库 V1（500+，写死优先）",
            "",
            "用途：用户输入命中以下内容时，必须优先走具体目标库，禁止进入抽象表达库。",
            "命中具体目标库 → 直接走对应案例，不允许进入抽象表达库。",
            "",
            "```json",
        ]
        lines.append("{")
        let present = orderedCategories.filter { !(specificResultsByCategory[$0] ?? []).isEmpty }
        for (index, category) in present.enumerated() {
            let items = specificResultsByCategory[category] ?? []
            let encoded = items.map { "\"\($0.replacingOccurrences(of: "\"", with: "\\\""))\"" }.joined(separator: ",")
            let suffix = index == present.count - 1 ? "" : ","
            lines.append("  \"\(category)\": [\(encoded)]\(suffix)")
        }
        lines.append("}")
        lines.append("```")
        let total = present.reduce(0) { $0 + (specificResultsByCategory[$1]?.count ?? 0) }
        lines.append("共 \(total) 条具体目标。")
        return lines.joined(separator: "\n")
    }

    /// 取某一级分类下的全部二级分类。
    static func subCategories(for primaryCategory: String) -> [String] {
        subCategoriesByPrimary[primaryCategory] ?? []
    }

    /// 取某一级分类下的全部标准通俗歧义节点。
    static func standardTemplates(for primaryCategory: String) -> [StandardTemplate] {
        standardTemplates.filter { $0.primaryCategory == primaryCategory }
    }

    /// 匹配 300 标准模板：精确命中优先，其次长词子串命中。
    static func matchStandardTemplate(
        userInput: String,
        conversationHistory: [String] = []
    ) -> StandardTemplateMatch? {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if let exact = standardTemplates.first(where: { $0.input == trimmed }) {
            return StandardTemplateMatch(template: exact, matchedInput: exact.input)
        }

        let corpus = normalizedCorpus(userInput: userInput, history: conversationHistory)
        var best: (template: StandardTemplate, score: Int)?
        for template in standardTemplatesByLength {
            let normalized = template.input.lowercased()
            guard corpus.contains(normalized) else { continue }
            let score = keywordWeight(template.input) + 12
            if let current = best {
                if score > current.score { best = (template, score) }
            } else {
                best = (template, score)
            }
        }
        guard let hit = best else { return nil }
        return StandardTemplateMatch(template: hit.template, matchedInput: hit.template.input)
    }

    /// 标准模板歧义澄清文案（4 选项 A/B/C/D）。仅为歧义树第一层，选后须继续收敛。
    static func buildStandardTemplateReply(for match: StandardTemplateMatch) -> String {
        let labels = ["A", "B", "C", "D"]
        let safeOptions = auditedCandidates(
            match.template.options,
            sourcePath: "$.standardTemplates.\(match.template.primaryCategory).options"
        )
        let options = safeOptions.prefix(labels.count).enumerated()
            .map { "\(labels[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        return """
        当你说「\(match.matchedInput)」时，\(match.template.primaryCategory)领域通常包含多种不同理解：

        \(options)
        E 以上都不是

        你更接近哪一个？
        """
    }

    /// 标准通俗歧义节点 · 注入 AI 的提示词（用户选完第一层后须继续问下一层）
    static func buildStandardTemplatePromptAddon(for match: StandardTemplateMatch) -> String {
        let safeOptions = auditedCandidates(
            match.template.options,
            sourcePath: "$.standardTemplates.\(match.template.primaryCategory).options"
        )
        let options = safeOptions.enumerated()
            .map { "\(["A", "B", "C", "D"][$0.offset]) \($0.element)" }
            .joined(separator: " / ")
        return """
        【标准通俗歧义节点 · \(match.template.primaryCategory)】
        命中表达：「\(match.matchedInput)」
        第一层选项（仅消歧义，不是最终结果）：\(options) / E 以上都不是
        当前阶段：navigation 或 clarify；用户选 A/B/C/D 后 draftGoal 更新为所选文案，但禁止 confirm。
        \(ResultClarificationRefinement.noEarlyFinishRule)
        """
    }

    /// 从用户语料匹配二级分类；无命中时返回该一级分类下第一项。
    static func matchSubCategory(primaryCategory: String, corpus: String) -> String {
        let normalized = corpus.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let options = subCategories(for: primaryCategory)
        guard !options.isEmpty else { return "" }

        var best: (name: String, score: Int)?
        for subCategory in options {
            let score = subCategoryMatchScore(subCategory: subCategory, primaryCategory: primaryCategory, corpus: normalized)
            guard score > 0 else { continue }
            if let current = best {
                if score > current.score { best = (subCategory, score) }
            } else {
                best = (subCategory, score)
            }
        }
        return best?.name ?? options[0]
    }

    /// 供 AI 提示词注入：某一级分类下的二级分类列表。
    static func subCategoriesPromptLine(for primaryCategory: String) -> String {
        let items = subCategories(for: primaryCategory)
        guard !items.isEmpty else { return "（无）" }
        return items.joined(separator: "、")
    }

    /// 手段+结果语义下的候选结果（全部来自 strict 结果库）
    static func methodAwareCandidates(
        primaryCategory: String,
        methodCategory: String?,
        corpus: String,
        limit: Int = 5
    ) -> [String] {
        if let method = methodCategory, method != primaryCategory {
            let methodOptions = specificResults(for: method)
            let primaryOptions = specificResults(for: primaryCategory)
            let ranked = rankMethodPrimaryCandidates(
                method: method,
                primary: primaryCategory,
                methodOptions: methodOptions,
                primaryOptions: primaryOptions,
                corpus: corpus
            )
            if !ranked.isEmpty {
                return Array(ranked.prefix(limit))
            }
        }
        guard let category = category(forPrimaryCategory: primaryCategory) else { return [] }
        return topMeaningVariants(for: category, limit: limit, corpus: corpus)
    }

    /// 手段+结果语义下的推荐项（保证落在 strict 结果库内）
    static func recommendWithMethod(
        primaryCategory: String,
        methodCategory: String?,
        userInput: String,
        history: [String] = []
    ) -> Recommendation {
        let corpus = normalizedCorpus(userInput: userInput, history: history)
        let candidates = methodAwareCandidates(
            primaryCategory: primaryCategory,
            methodCategory: methodCategory,
            corpus: corpus,
            limit: 5
        )
        let option: String
        if let method = methodCategory, method != primaryCategory {
            option = pickMethodPrimaryRecommendation(
                method: method,
                primary: primaryCategory,
                corpus: corpus
            ) ?? candidates.first ?? ""
        } else if let category = category(forPrimaryCategory: primaryCategory) {
            option = pickRecommendedOption(category: category, corpus: corpus)
        } else {
            option = candidates.first ?? ""
        }
        let allOptions = specificResults(for: primaryCategory)
        let reason = buildRecommendationReason(
            category: category(forPrimaryCategory: primaryCategory)
                ?? Category(id: "", displayName: "", primaryCategory: primaryCategory, options: allOptions, recommendationHints: nil),
            option: option,
            corpus: corpus
        )
        return Recommendation(option: option, reason: reason, allOptions: allOptions)
    }

    private static func loadSpecificResults() -> [String: [String]] {
        if let data = data(named: "ResultClarificationSpecificResults"),
           let records = try? JSONDecoder().decode([SpecificResultRecord].self, from: data),
           !records.isEmpty {
            return Dictionary(uniqueKeysWithValues: records.map { ($0.category, $0.specificResults) })
        }
        return specificResultsFallback
    }

    private static func loadSubCategories() -> [String: [String]] {
        if let data = data(named: "ResultClarificationSubCategories"),
           let records = try? JSONDecoder().decode([SubCategoryRecord].self, from: data),
           !records.isEmpty {
            return Dictionary(uniqueKeysWithValues: records.map { ($0.category, $0.subCategories) })
        }
        return subCategoriesFallback
    }

    private static func loadStandardTemplates() -> [StandardTemplate] {
        if let data = data(named: "ResultClarificationStandardTemplates"),
           let file = try? JSONDecoder().decode(StandardTemplatesFile.self, from: data),
           file.version >= 1,
           !file.categories.isEmpty {
            return file.categories.flatMap { category in
                category.nodes.compactMap { node in
                    let input = node.input.trimmingCharacters(in: .whitespacesAndNewlines)
                    let options = node.options
                        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty }
                    guard !input.isEmpty, options.count >= 2 else { return nil }
                    return StandardTemplate(
                        input: input,
                        primaryCategory: category.category,
                        options: Array(options.prefix(4))
                    )
                }
            }
        }
        return standardTemplatesFallback
    }

    /// JSON 加载失败时的最小兜底
    private static let specificResultsFallback: [String: [String]] = [
        "财富": ["存款达到10万元", "月收入达到5000元", "完成第一笔非工资收入"],
        "事业": ["获得第一个真实客户", "获得第一笔业务收入"],
        "产品": ["完成MVP版本", "获得第一个付费用户"],
        "职业": ["获得目标岗位offer", "月薪提升20%"],
        "学习": ["学完一门完整课程", "完成100小时学习"],
        "考试": ["通过目标考试", "模拟考试达到目标分数"],
        "技能": ["完成一个技能作品", "获得第一单技能收入"],
        "健康": ["连续30天睡眠达到7小时", "完成一次全面体检"],
        "减肥": ["减重5斤", "连续30天体重记录"],
        "恋爱": ["认识5位潜在对象", "确定一段恋爱关系"],
        "社交": ["认识5位新朋友", "建立3位稳定联系人"],
        "家庭": ["每周和家人进行一次高质量沟通"],
        "情绪": ["连续30天记录情绪", "焦虑频率下降30%"],
        "内容创作": ["发布10篇内容", "获得第一笔内容收入"],
        "人生方向": ["确定一个当前主线", "完成一次90天方向验证"],
    ]

    private static let standardTemplatesFallback: [StandardTemplate] = [
        .init(input: "我想赚钱", primaryCategory: "财富", options: ["工资增加", "副业赚钱", "创业赚钱", "投资赚钱"]),
        .init(input: "我想把产品做好", primaryCategory: "产品", options: ["产品做出来", "有人使用", "有人付费", "有人长期使用"]),
        .init(input: "我想创业成功", primaryCategory: "事业", options: ["赚到第一笔钱", "获得第一个客户", "形成稳定收入", "建立团队"]),
    ]

    private static let subCategoriesFallback: [String: [String]] = [
        "财富": ["收入增长", "存款积累", "现金流", "副业收入", "被动收入", "债务清理", "资产增长", "财务安全"],
        "事业": ["客户获取", "业务收入", "商业模式", "服务交付", "复购转介绍", "团队建设", "长期项目", "品牌信任"],
        "产品": ["MVP完成", "用户体验", "真实反馈", "付费验证", "留存验证", "核心功能", "AI准确率", "产品闭环"],
        "职业": ["找工作", "跳槽转行", "升职加薪", "岗位稳定", "职业定位", "作品集", "职场影响力", "核心项目"],
        "学习": ["课程完成", "知识体系", "学习输出", "深度理解", "思考能力", "复盘能力", "方法论沉淀", "长期学习节奏"],
        "考试": ["课程复习", "刷题训练", "模拟考试", "分数达标", "证书获取", "面试考核", "录取资格", "错题突破"],
        "技能": ["工具掌握", "实战项目", "作品集", "接单能力", "付费交付", "客户反馈", "专业水平", "标准化模板"],
        "健康": ["睡眠作息", "体检指标", "精力恢复", "运动习惯", "饮食记录", "疾病管理", "久坐改善", "健康监测"],
        "减肥": ["体重下降", "体脂下降", "腰围变化", "饮食控制", "运动记录", "暴食管理", "体型改善", "体重维持"],
        "恋爱": ["认识对象", "约会推进", "稳定联系", "关系确认", "择偶标准", "边界沟通", "亲密表达", "错误关系止损"],
        "社交": ["认识新朋友", "稳定联系人", "圈子融入", "主动邀约", "高质量对话", "人脉建设", "公开表达", "关系维护"],
        "家庭": ["亲子沟通", "伴侣沟通", "家庭责任", "家庭财务", "家庭健康", "冲突减少", "边界建立", "陪伴频率"],
        "情绪": ["焦虑减少", "内耗减少", "情绪记录", "认知转念", "睡前稳定", "崩溃次数", "自我安抚", "触发因素识别"],
        "内容创作": ["内容发布", "粉丝增长", "互动反馈", "内容收入", "商业合作", "个人IP", "选题测试", "稳定更新"],
        "人生方向": ["当前主线", "方向取舍", "北极星结果", "90天方向验证", "长期投入方向", "目标优先级", "人生复盘", "决策规则"],
    ]

    private static let subCategoryKeywordHints: [String: [String: [String]]] = [
        "财富": [
            "收入增长": ["收入", "月入", "月薪", "年薪", "赚钱", "挣钱", "涨薪", "加薪"],
            "存款积累": ["存款", "储蓄", "攒钱", "存钱", "10万", "50万", "100万"],
            "现金流": ["现金流", "结余", "收支", "稳定结余"],
            "副业收入": ["副业"],
            "被动收入": ["被动", "理财", "股息", "基金", "股票", "投资"],
            "债务清理": ["债务", "还清", "贷款", "负债"],
            "资产增长": ["资产", "净值", "增值"],
            "财务安全": ["备用金", "应急", "安全", "保障"],
        ],
        "事业": [
            "客户获取": ["客户", "获客", "线索", "咨询"],
            "业务收入": ["收入", "营收", "盈利", "变现", "第一笔"],
            "商业模式": ["商业模式", "模式验证", "验证"],
            "服务交付": ["交付", "服务", "流程"],
            "复购转介绍": ["复购", "转介绍", "长期客户"],
            "团队建设": ["团队", "招人", "合伙"],
            "长期项目": ["长期", "项目", "持续"],
            "品牌信任": ["品牌", "信任", "口碑"],
        ],
        "产品": [
            "MVP完成": ["mvp", "最小", "原型", "版本"],
            "用户体验": ["体验", "用户流程", "ux"],
            "真实反馈": ["反馈", "试用", "内测", "测试"],
            "付费验证": ["付费", "变现", "愿意付费"],
            "留存验证": ["留存", "活跃", "回访"],
            "核心功能": ["核心功能", "功能闭环", "关键功能"],
            "AI准确率": ["准确率", "ai", "模型"],
            "产品闭环": ["闭环", "上线", "发布"],
        ],
        "职业": [
            "找工作": ["找工作", "求职", "面试", "offer"],
            "跳槽转行": ["跳槽", "转行", "换行", "行业"],
            "升职加薪": ["升职", "晋升", "加薪", "涨薪"],
            "岗位稳定": ["稳定", "保住", "岗位"],
            "职业定位": ["定位", "方向", "赛道"],
            "作品集": ["作品集", "简历"],
            "职场影响力": ["影响力", "负责人", "管理"],
            "核心项目": ["核心项目", "负责", "模块"],
        ],
        "学习": [
            "课程完成": ["课程", "学完", "完成课"],
            "知识体系": ["知识体系", "知识地图", "框架"],
            "学习输出": ["输出", "笔记", "文章", "分享"],
            "深度理解": ["理解", "吃透", "搞懂"],
            "思考能力": ["思考", "认知", "思维"],
            "复盘能力": ["复盘", "总结"],
            "方法论沉淀": ["方法论", "方法", "模板"],
            "长期学习节奏": ["节奏", "习惯", "100小时", "30天"],
        ],
        "考试": [
            "课程复习": ["复习", "第一轮"],
            "刷题训练": ["刷题", "题库", "1000道"],
            "模拟考试": ["模拟", "模考"],
            "分数达标": ["分数", "目标分", "7分", "6.5"],
            "证书获取": ["证书", "资格"],
            "面试考核": ["面试"],
            "录取资格": ["录取", "上岸", "考上"],
            "错题突破": ["错题", "薄弱"],
        ],
        "技能": [
            "工具掌握": ["工具", "软件", "掌握"],
            "实战项目": ["项目", "实战", "练习"],
            "作品集": ["作品集", "作品"],
            "接单能力": ["接单", "订单"],
            "付费交付": ["付费", "交付", "收费"],
            "客户反馈": ["反馈", "客户"],
            "专业水平": ["专业", "水平", "专家"],
            "标准化模板": ["模板", "标准化", "流程"],
        ],
        "健康": [
            "睡眠作息": ["睡眠", "作息", "7小时", "熬夜"],
            "体检指标": ["体检", "指标", "异常"],
            "精力恢复": ["精力", "疲劳", "精神"],
            "运动习惯": ["运动", "健身", "体能"],
            "饮食记录": ["饮食", "吃饭"],
            "疾病管理": ["疾病", "管理", "治疗"],
            "久坐改善": ["久坐", "站立"],
            "健康监测": ["监测", "记录", "数据"],
        ],
        "减肥": [
            "体重下降": ["减重", "体重", "瘦", "斤"],
            "体脂下降": ["体脂", "脂肪"],
            "腰围变化": ["腰围", "腹围", "尺码"],
            "饮食控制": ["饮食", "控制", "热量"],
            "运动记录": ["运动", "跑步", "训练"],
            "暴食管理": ["暴食", "贪吃"],
            "体型改善": ["体型", "身材"],
            "体重维持": ["维持", "保持"],
        ],
        "恋爱": [
            "认识对象": ["认识", "相亲", "脱单", "对象"],
            "约会推进": ["约会", "见面", "线下"],
            "稳定联系": ["联系", "聊天", "聊天对象"],
            "关系确认": ["在一起", "确定", "表白", "恋爱关系"],
            "择偶标准": ["择偶", "标准", "要求"],
            "边界沟通": ["边界", "沟通"],
            "亲密表达": ["亲密", "表达", "相处"],
            "错误关系止损": ["止损", "分手", "离开"],
        ],
        "社交": [
            "认识新朋友": ["新朋友", "认识", "10位"],
            "稳定联系人": ["联系人", "保持联系"],
            "圈子融入": ["圈子", "社群", "融入"],
            "主动邀约": ["邀约", "约", "主动"],
            "高质量对话": ["对话", "深聊", "交流"],
            "人脉建设": ["人脉", "资源", "行业联系"],
            "公开表达": ["公开", "演讲", "表达"],
            "关系维护": ["维护", "保持", "联系"],
        ],
        "家庭": [
            "亲子沟通": ["亲子", "孩子", "父母"],
            "伴侣沟通": ["伴侣", "夫妻", "另一半"],
            "家庭责任": ["责任", "分担"],
            "家庭财务": ["家庭财务", "家用"],
            "家庭健康": ["家人健康", "父母健康"],
            "冲突减少": ["冲突", "争吵", "吵架"],
            "边界建立": ["边界", "距离"],
            "陪伴频率": ["陪伴", "回家"],
        ],
        "情绪": [
            "焦虑减少": ["焦虑"],
            "内耗减少": ["内耗"],
            "情绪记录": ["记录情绪", "情绪记录"],
            "认知转念": ["转念", "认知"],
            "睡前稳定": ["睡前", "入睡"],
            "崩溃次数": ["崩溃"],
            "自我安抚": ["安抚", "平静"],
            "触发因素识别": ["触发", "原因"],
        ],
        "内容创作": [
            "内容发布": ["发布", "更新", "发内容", "短视频"],
            "粉丝增长": ["粉丝", "涨粉", "关注"],
            "互动反馈": ["评论", "互动", "反馈"],
            "内容收入": ["内容收入", "变现", "接广告"],
            "商业合作": ["合作", "商单", "品牌"],
            "个人IP": ["ip", "个人品牌", "定位"],
            "选题测试": ["选题", "测试"],
            "稳定更新": ["稳定更新", "日更", "节奏"],
        ],
        "人生方向": [
            "当前主线": ["主线", "方向", "聚焦"],
            "方向取舍": ["取舍", "选择", "放弃"],
            "北极星结果": ["北极星", "最重要"],
            "90天方向验证": ["90天", "三个月", "验证"],
            "长期投入方向": ["长期", "事业", "投入"],
            "目标优先级": ["优先级", "排序", "最重要"],
            "人生复盘": ["复盘", "回顾"],
            "决策规则": ["决策", "规则", "标准"],
        ],
    ]

    private static func subCategoryMatchScore(subCategory: String, primaryCategory: String, corpus: String) -> Int {
        var score = 0
        if corpus.contains(subCategory.lowercased()) {
            score += keywordWeight(subCategory) + 6
        }
        let hints = subCategoryKeywordHints[primaryCategory]?[subCategory] ?? []
        for hint in hints {
            if corpus.contains(hint.lowercased()) {
                score += keywordWeight(hint)
            }
        }
        return score
    }

    private static func finalizedMatch(
        category: Category,
        matchedExpression: String?,
        score: Int,
        matchedKeywords: [String],
        corpus: String
    ) -> MatchResult {
        MatchResult(
            category: category,
            matchedExpression: matchedExpression,
            score: score,
            matchedKeywords: matchedKeywords,
            subCategory: matchSubCategory(primaryCategory: category.primaryCategory, corpus: corpus)
        )
    }

    private static func rankMethodPrimaryCandidates(
        method: String,
        primary: String,
        methodOptions: [String],
        primaryOptions: [String],
        corpus: String
    ) -> [String] {
        let preferred = preferredResultsForMethodPrimary(method: method, primary: primary, corpus: corpus)
        var ranked: [String] = []
        for item in preferred {
            if methodOptions.contains(item), !ranked.contains(item) { ranked.append(item) }
            if primaryOptions.contains(item), !ranked.contains(item) { ranked.append(item) }
        }
        for item in methodOptions where !ranked.contains(item) { ranked.append(item) }
        for item in primaryOptions where !ranked.contains(item) { ranked.append(item) }
        return ranked
    }

    private static func preferredResultsForMethodPrimary(method: String, primary: String, corpus: String) -> [String] {
        switch (primary, method) {
        case ("财富", "内容创作"):
            return ["获得第一笔内容收入", "完成一次内容变现测试", "获得100位粉丝", "连续30天更新内容", "完成第一笔非工资收入"]
        case ("财富", "产品"):
            return ["获得第一个付费用户", "完成一次付费场景验证", "验证用户是否愿意付费", "完成第一笔非工资收入", "获得10位付费用户"]
        case ("财富", "事业"):
            return ["获得第一笔业务收入", "获得第一个真实客户", "完成一次商业模式验证", "业务月收入达到1万元", "完成第一笔非工资收入"]
        case ("财富", "职业"):
            return ["获得一次正式涨薪", "月薪提升20%", "获得目标岗位offer", "完成第一笔非工资收入", "建立稳定现金流来源"]
        case ("产品", "内容创作"):
            return ["获得10位真实用户体验", "获得10份有效用户反馈", "完成一次完整用户体验流程", "获得100位粉丝", "获得100条有效评论"]
        default:
            return []
        }
    }

    private static func pickMethodPrimaryRecommendation(method: String, primary: String, corpus: String) -> String? {
        let preferred = preferredResultsForMethodPrimary(method: method, primary: primary, corpus: corpus)
        let pool = Set(specificResults(for: method) + specificResults(for: primary))
        for item in preferred where pool.contains(item) {
            return item
        }
        if primary == "财富", method == "产品" { return firstInPool(pool, ["获得第一个付费用户"]) }
        if primary == "财富", method == "内容创作" { return firstInPool(pool, ["获得第一笔内容收入"]) }
        if primary == "财富" { return firstInPool(pool, ["完成第一笔非工资收入"]) }
        return preferred.first { pool.contains($0) }
    }

    private static func firstInPool(_ pool: Set<String>, _ candidates: [String]) -> String? {
        candidates.first { pool.contains($0) }
    }

    /// 高频跨类抽象词（短词/别名，补充子串匹配）
    private static let supplementalKeywords: [String: String] = [
        "变优秀": "learning",
        "成功": "career",
        "活得开心": "emotion",
        "活得轻松": "emotion",
        "自律": "self_discipline",
        "执行力": "self_discipline",
        "不拖延": "self_discipline",
        "拖延": "self_discipline",
        "英语": "english",
        "学英语": "english",
        "雅思": "english",
        "考研": "exam",
        "考公": "exam",
        "副业": "wealth",
        "理财": "investment",
        "投资": "investment",
        "赚钱": "wealth",
        "有钱": "wealth",
        "创业": "career",
        "开公司": "startup",
        "做事业": "career",
        "成为厉害的人": "life_direction",
        "改变命运": "life_direction",
        "迷茫": "life_direction",
        "没方向": "life_direction",
        "MVP": "product",
        "做app": "product",
        "做APP": "product",
        "拍视频": "content_creation",
        "写作": "content_creation",
        "第二收入": "wealth",
        "兼职赚钱": "wealth",
        "找对象": "dating",
        "提升能力": "learning",
        "考证": "exam",
        "四级": "exam",
        "六级": "exam",
        "考过": "exam",
        "身体恢复": "health",
    ]

    private static let categoryById: [String: Category] = {
        Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
    }()

    /// 长词优先的补充关键词序（避免每次 match 都 sort）
    private static let supplementalKeywordsByLength: [(keyword: String, categoryId: String)] =
        supplementalKeywords
            .map { (keyword: $0.key, categoryId: $0.value) }
            .sorted { $0.keyword.count > $1.keyword.count }

    /// 进入结果澄清前预热 JSON 与索引，避免首条消息卡顿。
    static func warmUp() {
        _ = abstractMappingsByLength.count
        _ = supplementalKeywordsByLength.count
        _ = specificResultsByCategory.count
        _ = subCategoriesByPrimary.count
        _ = standardTemplatesByLength.count
        _ = categoryById.count
    }

    private static let preferredCategoryIdByPrimary: [String: String] = [
        "财富": "wealth",
        "事业": "career",
        "产品": "product",
        "职业": "career_development",
        "学习": "learning",
        "考试": "exam",
        "技能": "skill",
        "健康": "health",
        "减肥": "weight_loss",
        "恋爱": "dating",
        "社交": "social",
        "家庭": "family",
        "情绪": "emotion",
        "内容创作": "content_creation",
        "人生方向": "life_direction",
    ]

    /// 按一级分类名取默认二级结果库。
    static func category(forPrimaryCategory name: String) -> Category? {
        if let id = preferredCategoryIdByPrimary[name], let category = categoryById[id] {
            return category
        }
        return categories.first { $0.primaryCategory == name }
    }

    // MARK: - Matching

    /// 从用户输入与对话历史匹配最佳案例类别；无匹配返回 nil。
    static func matchCategory(
        userInput: String,
        conversationHistory: [String] = []
    ) -> MatchResult? {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = normalizedCorpus(userInput: userInput, history: conversationHistory)
        guard !corpus.isEmpty else { return nil }

        // 第零层：300 标准通俗歧义节点精确命中
        if let templateMatch = matchStandardTemplate(userInput: trimmed),
           let category = category(forPrimaryCategory: templateMatch.template.primaryCategory) {
            return finalizedMatch(
                category: category,
                matchedExpression: templateMatch.matchedInput,
                score: 1100,
                matchedKeywords: [templateMatch.matchedInput],
                corpus: corpus
            )
        }

        // 第一层：用户最新一句与抽象表达精确匹配
        if let exact = matchExactExpression(trimmed) {
            return exact
        }

        // 第二层：860+ 抽象表达（长词优先，在语料中子串命中）
        if let abstractMatch = matchAbstractExpression(in: corpus) {
            return abstractMatch
        }

        // 第三层：补充高频词
        if let supplemental = matchSupplementalKeywords(in: corpus) {
            return supplemental
        }

        // 第四层：按类别聚合命中
        return matchByCategoryKeywords(in: corpus)
    }

    /// 构建注入 AI system/user 的内部案例上下文（用户不可见）。
    static func buildInternalPromptAddon(
        match: MatchResult,
        userInput: String,
        conversationHistory: [String] = []
    ) -> String {
        let recommendation = recommend(for: match.category, userInput: userInput, history: conversationHistory)
        let corpus = normalizedCorpus(userInput: userInput, history: conversationHistory)
        let candidateOptions = topMeaningVariants(for: match.category, limit: 5, corpus: corpus)
        let optionsList = candidateOptions.enumerated()
            .map { "\($0.offset + 1). \($0.element)" }
            .joined(separator: "\n")

        let anchor = match.matchedExpression ?? userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayAnchor = anchor.isEmpty ? match.category.displayName : anchor
        let templateMatch = matchStandardTemplate(userInput: userInput, conversationHistory: conversationHistory)

        var lines: [String] = [
            "【内部案例库 · 架构流程已完成至「调用案例库」】",
            "用户抽象表达：\(displayAnchor)",
            "一级分类：\(match.category.primaryCategory)",
            "二级分类：\(match.subCategory)（可选值：\(subCategoriesPromptLine(for: match.category.primaryCategory))）",
            "用户阶段：（请从原话推断：想法期/准备期/起步期/验证期/冲刺期）",
            "严格可验证结果候选（\(candidateOptions.count) 项，均可进入验证目标，禁止原样列出编号菜单）：",
            optionsList,
            "系统推荐优先项：\(recommendation.option)",
            "推荐理由（可改写为自然语言）：\(recommendation.reason)",
        ]
        if let templateMatch {
            let meaningOptions = templateMatch.template.options.enumerated()
                .map { "\($0.offset + 1). \($0.element)" }
                .joined(separator: "\n")
            lines.append("标准通俗歧义节点（\(templateMatch.template.options.count) 项，优先用于澄清多种理解）：")
            lines.append(meaningOptions)
        }
        if let hints = match.category.recommendationHints?.trimmingCharacters(in: .whitespacesAndNewlines), !hints.isEmpty {
            lines.append("分类推荐逻辑：\(hints)")
        }
        lines.append("""
        对话输出要求：
        1. 补全用户阶段识别（userStage），对 5 个候选执行 AI 内部评分（candidateScores），禁止展示分数
        2. 必须基于上述 5 个候选进行内部推理；候选须含数字/对象/可验收结果，禁止抽象词（成果、认可、成功、提升等）
        3. reply 用推理口吻说明「\(displayAnchor)」在\(match.category.primaryCategory)领域的多种含义，用【】包裹推荐结果
        4. 禁止向用户展示 5 个候选的 A/B/C/D/E 编号选项菜单；案例库选项仅作内部参照
        5. reply 末尾邀请用户校准：A 就是这个 / B 接近，但要改 / C 不是，我真正想要的是____
        6. 用户选了第一层歧义选项后禁止直接 confirm；必须沿歧义树继续问下一层（数量→时间→口径）
        7. \(ResultClarificationRefinement.noEarlyFinishRule)
        """)
        return lines.joined(separator: "\n")
    }

    /// 本地兜底：案例库 5 候选 → 推理推荐 1 个 → 用户校准。
    static func buildReasoningFollowUp(
        match: MatchResult,
        userInput: String,
        conversationHistory: [String] = []
    ) -> String {
        let anchor = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayAnchor = match.matchedExpression ?? (anchor.isEmpty ? match.category.displayName : anchor)
        let recommendation = recommend(for: match.category, userInput: userInput, history: conversationHistory)
        let corpus = normalizedCorpus(userInput: userInput, history: conversationHistory)
        let circled = ["①", "②", "③", "④", "⑤"]
        let meanings = topMeaningVariants(for: match.category, limit: 5, corpus: corpus)
            .enumerated()
            .map { "\(circled[$0.offset]) \($0.element)" }
            .joined(separator: "\n")

        return """
        当你说「\(displayAnchor)」时，\(match.category.primaryCategory)领域通常包含多种不同理解，例如：
        \(meanings)

        结合你的表达，我认为你更接近：
        【\(recommendation.option)】
        \(recommendation.reason)

        A 就是这个 / B 接近，但要改 / C 不是，我真正想要的是____
        """
    }

    /// 根据案例库推荐一项（本地规则 + 关键词启发）。
    static func recommend(
        for category: Category,
        userInput: String,
        history: [String] = []
    ) -> Recommendation {
        let corpus = normalizedCorpus(userInput: userInput, history: history)
        let option = pickRecommendedOption(category: category, corpus: corpus)
        let reason = buildRecommendationReason(category: category, option: option, corpus: corpus)
        return Recommendation(option: option, reason: reason, allOptions: category.options)
    }

    // MARK: - Private · Data loading

    private static func loadAbstractMappings() -> [AbstractMapping] {
        if let data = data(named: "ResultClarificationAbstractInputs"),
           let records = try? JSONDecoder().decode([AbstractRecord].self, from: data),
           !records.isEmpty {
            return records.map {
                AbstractMapping(
                    expression: $0.abstractInput.trimmingCharacters(in: .whitespacesAndNewlines),
                    categoryId: $0.categoryId
                )
            }
            .filter { !$0.expression.isEmpty }
        }
        return abstractMappingsFallback
    }

    /// JSON 加载失败时的最小兜底集
    private static let abstractMappingsFallback: [AbstractMapping] = [
        .init(expression: "财富自由", categoryId: "wealth"),
        .init(expression: "创业成功", categoryId: "career"),
        .init(expression: "做APP", categoryId: "product"),
        .init(expression: "减肥", categoryId: "weight_loss"),
        .init(expression: "提升自己", categoryId: "learning"),
        .init(expression: "迷茫", categoryId: "life_direction"),
    ]

    // MARK: - Private · Matching

    private static func matchExactExpression(_ input: String) -> MatchResult? {
        let normalized = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return nil }

        if let mapping = abstractMappings.first(where: { $0.expression.lowercased() == normalized }),
           let category = categoryById[mapping.categoryId] {
            return finalizedMatch(
                category: category,
                matchedExpression: mapping.expression,
                score: 1000,
                matchedKeywords: [mapping.expression],
                corpus: normalized
            )
        }
        return nil
    }

    private static func matchAbstractExpression(in corpus: String) -> MatchResult? {
        var best: (mapping: AbstractMapping, score: Int)?
        for mapping in abstractMappingsByLength {
            let normalized = mapping.expression.lowercased()
            guard corpus.contains(normalized) else { continue }
            let score = keywordWeight(mapping.expression) + 10
            if let current = best {
                if score > current.score { best = (mapping, score) }
            } else {
                best = (mapping, score)
            }
        }
        guard let hit = best, let category = categoryById[hit.mapping.categoryId] else { return nil }
        return finalizedMatch(
            category: category,
            matchedExpression: hit.mapping.expression,
            score: hit.score,
            matchedKeywords: [hit.mapping.expression],
            corpus: corpus
        )
    }

    private static func matchSupplementalKeywords(in corpus: String) -> MatchResult? {
        for entry in supplementalKeywordsByLength {
            guard corpus.contains(entry.keyword.lowercased()),
                  let category = categoryById[entry.categoryId] else { continue }
            return finalizedMatch(
                category: category,
                matchedExpression: entry.keyword,
                score: keywordWeight(entry.keyword) + 5,
                matchedKeywords: [entry.keyword],
                corpus: corpus
            )
        }
        return nil
    }

    private static func matchByCategoryKeywords(in corpus: String) -> MatchResult? {
        var best: MatchResult?
        for category in categories {
            let expressions = abstractMappings
                .filter { $0.categoryId == category.id }
                .map(\.expression)
            var score = 0
            var hits: [String] = []
            for keyword in expressions {
                if corpus.contains(keyword.lowercased()) {
                    score += keywordWeight(keyword)
                    hits.append(keyword)
                }
            }
            guard score > 0, let cat = categoryById[category.id] else { continue }
            let candidate = finalizedMatch(
                category: cat,
                matchedExpression: hits.max(by: { $0.count < $1.count }),
                score: score,
                matchedKeywords: hits,
                corpus: corpus
            )
            if let current = best {
                if candidate.score > current.score {
                    best = candidate
                } else if candidate.score == current.score,
                          (candidate.matchedExpression?.count ?? 0) > (current.matchedExpression?.count ?? 0) {
                    best = candidate
                }
            } else {
                best = candidate
            }
        }
        return best
    }

    /// 按用户语料从 strict 结果库中筛选强相关候选（回归测试与本地澄清共用）。
    static func canonicalTarget(for userInput: String, category: String) -> String {
        let corpus = ResultClarificationClassifier.normalizeChineseNumerals(
            userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        ).lowercased()
        switch category {
        case "财富":
            if corpus.contains("业务") && (corpus.contains("月入") || corpus.contains("万")) { return "业务月收入1万元" }
            if corpus.contains("月入过万") || corpus.contains("月入一万") || corpus.contains("月入1万") { return "月收入1万元" }
            if corpus.contains("第一桶金") { return "获得第一笔收入" }
            if corpus.contains("赚很多") || corpus.contains("赚很多钱") { return "赚钱达到目标收入" }
            if corpus.contains("不缺钱") { return "不缺钱且覆盖全部支出" }
            if corpus.contains("不用上班") { return "不用上班也能覆盖支出" }
            if corpus.contains("不打工") { return "不打工也能覆盖支出" }
            if corpus.contains("生活费") || corpus.contains("不用愁") { return "被动收入覆盖生活费" }
            if corpus.contains("备用金") || corpus.contains("安全感") { return "存够6个月备用金" }
            if corpus.contains("买车") { return "存够买车首付" }
            if corpus.contains("买房") { return "存够买房首付" }
            if corpus.contains("年入100万") || corpus.contains("一年赚100万") { return "个人年收入100万元" }
            if corpus.contains("存100万") { return "存款100万元" }
            if corpus.contains("存50万") { return "存款50万元" }
            if corpus.contains("存20万") { return "存款20万元" }
            if corpus.contains("存10万") { return "存款10万元" }
            if corpus.contains("资产100万") || corpus.contains("资产净值100万") { return "资产净值100万元" }
            if corpus.contains("财富自由") || corpus.contains("财务自由") { return "被动收入覆盖全部支出" }
            if corpus.contains("副业") && corpus.contains("赚") { return "副业收入" }
            if corpus.contains("去哪里都可以") || (corpus.contains("哪里都可以") && corpus.contains("去")) { return "地点自由" }
            if corpus.contains("第一笔副业") { return "第一笔副业收入" }
            if corpus.contains("第一笔收入") && !corpus.contains("业务") { return "获得第一笔收入" }
            if corpus.contains("月入5000") || corpus.contains("月入5千") { return "月收入5000元" }
            if corpus.contains("年入30万") { return "年收入30万元" }
            if corpus.contains("结余") && corpus.contains("3000") { return "月结余3000元" }
            if corpus.contains("家庭") && corpus.contains("结余") { return "家庭每月结余5000元" }
            if corpus.contains("还清网贷") { return "还清网贷" }
            if corpus.contains("信用卡") { return "信用卡按时还款" }
            if corpus.contains("净利润") && corpus.contains("10") { return "净利润10万元" }
            if corpus.contains("流水") && corpus.contains("100") { return "流水100万元" }
        case "产品":
            if corpus.contains("留存") || corpus.contains("回来") { return "7日留存达到40%" }
            if corpus.contains("喜欢") || corpus.contains("满意") { return "获得10条真实用户反馈" }
            if corpus.contains("拉跨") || corpus.contains("准确率") { return "AI准确率90%" }
            if corpus.contains("可信") || corpus.contains("页面") { return "UI信任感评分提升" }
            if corpus.contains("闭环") || corpus.contains("跑通") { return "核心流程闭环跑通" }
            if corpus.contains("会员") { return "获得10位付费会员" }
            if corpus.contains("上架") && corpus.contains("鸿蒙") { return "鸿蒙正式发布" }
            if corpus.contains("上架") { return "完成App上架" }
            if corpus.contains("注册流程") { return "注册流程完成" }
            if corpus.contains("新手引导") { return "新手引导完成" }
            if corpus.contains("复盘模块") { return "方向回顾模块完成" }
            if corpus.contains("蓝图规划模块") { return "蓝图规划模块完成" }
            if corpus.contains("结果澄清ai") { return "结果澄清AI完成" }
            if corpus.contains("验证目标ai") { return "验证目标AI完成" }
            if corpus.contains("障碍识别ai") { return "障碍识别AI完成" }
            if corpus.contains("时间资源ai") { return "时间资源AI完成" }
            if corpus.contains("蓝图生成ai") { return "蓝图生成AI完成" }
            if corpus.contains("内测") && corpus.contains("10") { return "RMP完成10人内测" }
        case "事业":
            if corpus.contains("交付") || corpus.contains("完成一次交付") { return "完成一次交付" }
            if corpus.contains("商业闭环") || corpus.contains("闭环") { return "完成商业闭环验证" }
            if corpus.contains("转介绍") { return "获得3个转介绍客户" }
            if corpus.contains("开店") { return "完成第一家店开业" }
            if corpus.contains("接单") { return "完成第一单接单交付" }
            if corpus.contains("项目") { return "完成第一个项目交付" }
            if corpus.contains("做项目") { return "完成第一个项目" }
        case "职业":
            if corpus.contains("升职") && corpus.contains("主管") { return "升职为主管" }
            if corpus.contains("大厂") { return "进入目标大厂" }
            if corpus.contains("转正") { return "试用期转正成功" }
            if corpus.contains("进面") { return "进入面试环节" }
            if corpus.contains("舒服") { return "找到工作舒服岗位" }
            if corpus.contains("年薪50万") { return "年薪达到50万元" }
            if corpus.contains("终面") { return "通过终面" }
            if corpus.contains("简历") { return "简历优化完成" }
            if corpus.contains("领导") && corpus.contains("认可") { return "获得领导认可" }
            if corpus.contains("绩效") { return "绩效达到A" }
            if corpus.contains("普通话") { return "普通话二甲" }
            if corpus.contains("通过一面") { return "通过一面" }
            if corpus.contains("通过二面") { return "通过二面" }
            if corpus.contains("减少加班") { return "加班减少" }
            if corpus.contains("远程工作") { return "远程工作岗位" }
            if corpus.contains("面试逆袭") { return "面试通过" }
        case "技能":
            if corpus.contains("学ai") { return "掌握AI工作流" }
            if corpus.contains("表达") { return "公开演讲表达达标" }
            if corpus.contains("接单") { return "完成第一单技能接单" }
        case "学习":
            if corpus.contains("10本书") || corpus.contains("10本") { return "读完10本书" }
            if corpus.contains("导师") && corpus.contains("认可") { return "获得导师认可" }
            if corpus.contains("文献综述") { return "完成文献综述" }
            if corpus.contains("开题报告") { return "开题报告完成" }
            if corpus.contains("研究报告") { return "研究报告完成" }
            if corpus.contains("知识库") { return "知识库搭建完成" }
            if corpus.contains("学习计划") { return "学习规划模块完成" }
            if corpus.contains("结构化表达") { return "结构化表达" }
            if corpus.contains("6000词") { return "背完6000词" }
            if corpus.contains("英文论文") { return "看懂英文论文" }
            if corpus.contains("英文交流") { return "10分钟英文交流" }
            if corpus.contains("每周输出") && corpus.contains("笔记") { return "每周输出3篇笔记" }
            if corpus.contains("论文发表") { return "论文发表" }
        case "健康":
            if corpus.contains("早睡早起") { return "连续30天早睡早起" }
            if corpus.contains("睡够") && corpus.contains("7") { return "连续30天睡够7小时" }
            if corpus.contains("7点") && corpus.contains("起床") { return "连续30天7点起床" }
            if corpus.contains("每周运动") { return "连续4周每周运动3次" }
            if corpus.contains("身体好") { return "体检指标全部正常" }
        case "内容创作":
            if corpus.contains("内容收入") { return "获得第一笔内容收入" }
            if corpus.contains("播放") { return "短视频单条10万播放" }
            if corpus.contains("文章") { return "完成30篇文章发布" }
            if corpus.contains("个人ip") { return "建立个人IP定位" }
            if corpus.contains("账号做起来") { return "账号粉丝达到1万" }
            if corpus.contains("靠内容赚钱") { return "第一笔内容收入" }
            if corpus.contains("阅读") && corpus.contains("1万") { return "文章阅读1万" }
            if corpus.contains("日本") && corpus.contains("生活") { return "日本长期居住" }
        case "考试":
            if corpus.contains("拿证") { return "教资拿证" }
            if corpus.contains("过线") { return "考试过线" }
            if corpus.contains("考上") { return "考研考上" }
            if corpus.contains("成绩") { return "成绩提升到目标分数" }
            if corpus.contains("录取") { return "成功录取" }
            if corpus.contains("进面") || corpus.contains("国考") { return "国考进面" }
            if corpus.contains("考编") && corpus.contains("教师") { return "教师编录取" }
            if corpus.contains("普通话") { return "普通话二甲" }
            if corpus.contains("上岸") && !corpus.contains("考研") && !corpus.contains("考公") { return "明确上岸类型" }
            if corpus.contains("上岸") { return "考研上岸" }
            if corpus.contains("进入复试") || corpus.contains("复试") { return "考研进入复试" }
            if corpus.contains("单科过线") { return "单科过线" }
            if corpus.contains("考研英语") && corpus.contains("70") { return "考研英语70分" }
            if corpus.contains("数学考") && corpus.contains("120") { return "数学120分" }
            if corpus.contains("n2") || corpus.contains("考n2") { return "日语N2通过" }
        case "荣誉奖项":
            if corpus.contains("拿奖") { return "国奖拿奖" }
            if corpus.contains("专利") { return "专利授权" }
        case "恋爱":
            if corpus.contains("孤独") || corpus.contains("不孤独") { return "建立稳定恋爱关系" }
            if corpus.contains("有人爱我") { return "建立稳定亲密关系" }
            if corpus.contains("有人陪") { return "建立陪伴型恋爱关系" }
        case "情绪":
            if corpus.contains("不痛苦") { return "痛苦感下降50%" }
            if corpus.contains("不刷短剧") { return "连续30天不刷短剧" }
            if corpus.contains("精神稳定") { return "情绪稳定30天" }
        case "减肥":
            if corpus.contains("不暴食") { return "连续30天不暴食" }
        case "家庭":
            if corpus.contains("承担") && corpus.contains("开销") { return "承担家里月度开销" }
        default:
            break
        }
        return ""
    }

    static func focusedCandidates(
        primaryCategory: String,
        userInput: String,
        preferredTarget: String = "",
        excludedTerms: [String] = [],
        limit: Int = 4
    ) -> [String] {
        if let preset = presetCandidates(for: userInput, primaryCategory: primaryCategory, excludedTerms: excludedTerms) {
            // 领域专属 preset 已是权威候选集，禁止再 prepend preferredTarget 挤掉分数档/子类型选项。
            return Array(filterExecutionFreeCandidates(preset).prefix(limit))
        }

        let corpus = userInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let options = specificResults(for: primaryCategory)
        guard !options.isEmpty else { return [] }

        let exclusions = excludedTerms
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }

        func isExcluded(_ option: String) -> Bool {
            let normalized = option.lowercased()
            return exclusions.contains { normalized.contains($0) }
        }

        func score(_ option: String) -> Int {
            let normalized = option.lowercased()
            if isExcluded(option) { return Int.min }
            var value = 0
            let tokens = corpus
                .replacingOccurrences(of: "不是", with: " ")
                .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
                .map(String.init)
                .filter { $0.count >= 2 }
            for token in tokens where normalized.contains(token.lowercased()) {
                value += min(token.count, 8)
            }
            if !preferredTarget.isEmpty, normalized.contains(preferredTarget.lowercased()) {
                value += 20
            }
            if corpus.contains("四级"), normalized.contains("四级") { value += 12 }
            if corpus.contains("六级"), normalized.contains("六级") { value += 12 }
            if corpus.contains("雅思"), normalized.contains("雅思") { value += 12 }
            if corpus.contains("托福"), normalized.contains("托福") { value += 12 }
            if corpus.contains("考研"), normalized.contains("考研") { value += 12 }
            if corpus.contains("考公") || corpus.contains("公务员"), normalized.contains("国考") || normalized.contains("省考") || normalized.contains("事业编") || normalized.contains("选调") {
                value += 10
            }
            if corpus.contains("深圳"), normalized.contains("深圳") { value += 15 }
            if corpus.contains("国奖") || corpus.contains("国家奖学金"), normalized.contains("国家奖学金") { value += 20 }
            if corpus.contains("一等奖学金"), normalized.contains("一等奖学金") { value += 20 }
            if corpus.contains("付费"), normalized.contains("付费") { value += 12 }
            if corpus.contains("留存"), normalized.contains("留存") { value += 12 }
            if corpus.contains("减肥") || corpus.contains("体重"), normalized.contains("体重") || normalized.contains("减重") { value += 8 }
            if corpus.contains("体脂"), normalized.contains("体脂") { value += 12 }
            if corpus.contains("腰围"), normalized.contains("腰围") { value += 12 }
            if corpus.contains("脱单") || corpus.contains("女朋友") || corpus.contains("男朋友"), normalized.contains("恋爱") || normalized.contains("对象") || normalized.contains("关系") {
                value += 10
            }
            if corpus.contains("自媒体") || corpus.contains("涨粉") || corpus.contains("粉丝"), normalized.contains("粉丝") || normalized.contains("内容") || normalized.contains("更新") {
                value += 8
            }
            if corpus.contains("创业"), normalized.contains("客户") || normalized.contains("收入") || normalized.contains("交付") || normalized.contains("商业") {
                value += 8
            }
            if corpus.contains("offer"), normalized.contains("offer") { value += 15 }
            if corpus.contains("产品经理"), normalized.contains("产品经理") { value += 15 }
            return value
        }

        let ranked = options
            .filter { !isExcluded($0) }
            .sorted { score($0) == score($1) ? $0.count < $1.count : score($0) > score($1) }

        var result: [String] = []
        let preferred = preferredTarget.trimmingCharacters(in: .whitespacesAndNewlines)
        if !preferred.isEmpty, !isExcluded(preferred) {
            result.append(preferred)
        }
        for option in ranked where result.count < limit && !result.contains(option) {
            result.append(option)
        }
        if result.isEmpty {
            return Array(filterExecutionFreeCandidates(options).prefix(limit))
        }
        return Array(filterExecutionFreeCandidates(result).prefix(limit))
    }

    /// Rule 9：候选集禁止执行级细节词（学习计划/复盘/打卡等）
    private static func filterExecutionFreeCandidates(_ options: [String]) -> [String] {
        let locallySafe = options.filter {
            !ResultClarificationRuleEngine.containsForbiddenOutput($0)
        }
        return auditedCandidates(locallySafe, sourcePath: "$.focusedCandidates")
    }

    private static func auditedCandidates(_ options: [String], sourcePath: String) -> [String] {
        ResultClarificationContentAudit.normalizedCandidates(
            options,
            sourceFile: "ResultClarificationCaseLibrary",
            sourcePath: sourcePath
        ).map(\.text)
    }

    private static func presetCandidates(
        for userInput: String,
        primaryCategory: String,
        excludedTerms: [String]
    ) -> [String]? {
        let corpus = userInput.lowercased()
        let exclusions = Set(excludedTerms.map { $0.lowercased() })
        func allowed(_ options: [String]) -> [String] {
            options.filter { option in
                !exclusions.contains { option.lowercased().contains($0) }
            }
        }

        if corpus.contains("四级") {
            return allowed(["425+", "500+", "550+", "600+"])
        }
        if corpus.contains("六级") {
            return allowed(["425+", "500+", "550+", "600+"])
        }
        if corpus.contains("考研上岸") {
            return allowed(["录取研究生", "考研成功录取", "成功录取"])
        }
        if corpus.contains("考研") {
            return allowed(["过国家线", "进入复试", "成功录取", "目标院校录取"])
        }
        if corpus.contains("考公") || (corpus.contains("公务员") && !corpus.contains("深圳")) {
            return allowed(["国考", "省考", "事业编", "选调生"])
        }
        if corpus.contains("国考") {
            return allowed(["国考录取", "国考成功录取", "国考进入面试", "国考过线"])
        }
        if corpus.contains("省考") {
            return allowed(["省考录取", "省考成功录取", "省考进入面试", "省考过线"])
        }
        if corpus.contains("事业编") {
            return allowed(["事业编录取", "事业编成功录取", "事业编笔试通过", "事业编面试通过"])
        }
        if corpus.contains("选调") {
            return allowed(["选调生录取", "选调生成功录取", "选调生过线", "选调生面试通过"])
        }
        if corpus.contains("cpa") {
            return allowed(["CPA通过", "CPA通过专业阶段", "CPA通过一科", "CPA全科通过"])
        }
        if corpus.contains("财富自由") || corpus.contains("财务自由") {
            return allowed(["被动收入覆盖支出", "被动收入覆盖全部支出", "资产达到目标", "财务独立"])
        }
        if corpus.contains("副业") && corpus.contains("赚") {
            return allowed(["副业收入", "副业月收入3000元", "副业月收入1万元", "第一笔副业收入"])
        }
        if corpus.contains("深圳") && corpus.contains("公务员") {
            return allowed(["深圳市直", "深圳区级", "深圳街道", "指定岗位"])
        }
        if corpus.contains("教资") || corpus.contains("教师资格证") {
            return allowed(["笔试通过", "面试通过", "认定完成", "拿到证书", "拿证"])
        }
        if corpus.contains("托福") {
            return allowed(["托福80分", "托福90分", "托福100分", "托福110分"])
        }
        if corpus.contains("法考") {
            return allowed(["客观题通过", "主观题通过", "法考通过", "证书领取"])
        }
        if corpus.contains("国奖") || corpus.contains("国家奖学金") {
            return allowed(["国家奖学金", "本学年国奖", "本科期间国奖", "自定义"])
        }
        if corpus.contains("一等奖学金") {
            return allowed(["一等奖学金"])
        }
        if corpus.contains("优秀学生") && !corpus.contains("干部") {
            return allowed(["优秀学生"])
        }
        if corpus.contains("优秀毕业生") {
            return allowed(["优秀毕业生"])
        }
        if corpus.contains("保研") {
            return allowed(["获得保研资格", "保研目标院校", "保研成功", "推免录取"])
        }
        if corpus.contains("有钱") || corpus.contains("赚钱") {
            return allowed(["收入增加", "存款增加", "资产增加", "被动收入"])
        }
        if corpus.contains("一年赚100万") || corpus.contains("年入100万") {
            return allowed(["营业额100万", "利润100万", "到手100万", "个人收入100万"])
        }
        if corpus.contains("买房") {
            return allowed(["首付", "首套房", "改善房", "投资房"])
        }
        if corpus.contains("经济独立") {
            return allowed(["自养", "不靠父母", "覆盖支出", "财务独立"])
        }
        if corpus.contains("app") || corpus.contains("做app") {
            return allowed(["MVP", "上线", "用户", "付费用户"])
        }
        if corpus.contains("rmp") && corpus.contains("上线") {
            return allowed(["内测上线", "公测上线", "正式上线", "应用市场上线"])
        }
        if corpus.contains("100个付费用户") || corpus.contains("100付费用户") {
            return allowed(["90天", "180天", "1年", "自定义时间"])
        }
        if corpus.contains("被动收入") || corpus.contains("覆盖生活费") {
            return allowed(["被动收入覆盖生活费", "被动收入覆盖房租", "被动收入覆盖全部支出"])
        }
        if corpus.contains("还清债务") || corpus.contains("还债") {
            return allowed(["还清债务", "还清主要债务", "还清信用卡"])
        }
        if corpus.contains("留存") {
            return allowed(["次日留存40%", "7日留存40%", "30日留存20%", "长期留存提升"])
        }
        if corpus.contains("上架") && corpus.contains("鸿蒙") {
            return allowed(["鸿蒙应用市场审核", "鸿蒙正式发布", "鸿蒙商店发布"])
        }
        if corpus.contains("上架") && !corpus.contains("鸿蒙") {
            return allowed(["应用市场上线", "内测发布", "正式发布", "商店审核通过"])
        }
        if corpus.contains("上岸") && !corpus.contains("考研") && !corpus.contains("考公") && !corpus.contains("考编") {
            return allowed(["考研上岸", "考公上岸", "考编上岸", "事业编上岸", "其他考试上岸"])
        }
        if corpus.contains("拿证") && !corpus.contains("教资") && !corpus.contains("cpa") && !corpus.contains("法考") {
            return allowed(["教师资格证通过", "CPA通过", "法考通过", "其他证书"])
        }
        if corpus.contains("考证") {
            return allowed(["教师资格证", "心理咨询师证", "会计证", "法律职业资格证"])
        }
        if corpus.contains("创业") && !corpus.contains("成为") {
            return allowed(["开店", "电商", "自媒体", "咨询服务"])
        }
        if corpus.contains("拿奖") {
            return allowed(["国家奖学金", "校级奖学金", "竞赛奖项", "优秀学生"])
        }
        if corpus.contains("进面") {
            return allowed(["国考进面", "省考进面", "事业编进面", "求职面试"])
        }
        if corpus.contains("录取") && !corpus.contains("考研") && !corpus.contains("考公") {
            return allowed(["研究生录取", "公务员录取", "学校录取", "岗位录取"])
        }
        if corpus.contains("过线") {
            return allowed(["考研过国家线", "单科过线", "岗位分数线", "考试过线"])
        }
        if corpus.contains("考好一点") || corpus.contains("考好") {
            return allowed(["考试及格", "达到目标分", "考试高分", "排名提升"])
        }
        if corpus.contains("成绩提升") {
            return allowed(["单科提升", "总分提升", "排名提升", "模考提升"])
        }
        if corpus.contains("导师") && corpus.contains("认可") {
            return allowed(["论文反馈", "项目认可", "推荐机会", "保研支持"])
        }
        if corpus.contains("拿到offer") || (corpus.contains("拿到") && corpus.contains("offer")) {
            return allowed(["目标岗位Offer", "实习Offer", "正式Offer", "大厂Offer"])
        }
        if corpus.contains("赚很多") || corpus.contains("赚很多钱") {
            return allowed(["月收入目标", "年收入目标", "存款目标", "资产目标"])
        }
        if corpus.contains("不缺钱") {
            return allowed(["生活费覆盖", "6个月备用金", "稳定收入", "被动收入覆盖"])
        }
        if corpus.contains("收入稳定") {
            return allowed(["连续3个月收入稳定", "连续6个月收入稳定", "固定现金流"])
        }
        if corpus.contains("生活费") && (corpus.contains("不用愁") || corpus.contains("不愁")) {
            return allowed(["收入覆盖生活费", "被动收入覆盖生活费", "备用金覆盖生活费"])
        }
        if corpus.contains("证明给父母看") {
            return allowed(["收入证明", "事业证明", "学业证明", "生活稳定证明"])
        }
        if corpus.contains("证明给同学看") {
            return allowed(["事业结果", "财富结果", "作品结果", "职业结果"])
        }
        if corpus.contains("给父母") || corpus.contains("父母钱") {
            return allowed(["每月补贴父母", "承担家庭开销", "给父母固定转账"])
        }
        if corpus.contains("家庭存款") {
            return allowed(["家庭存款增加", "家庭备用金", "家庭资产增长"])
        }
        if corpus.contains("买车资金") || (corpus.contains("买车") && corpus.contains("资金")) {
            return allowed(["攒购车款", "买车首付", "全款买车", "月供能力"])
        }
        if corpus.contains("退休金") {
            return allowed(["退休金目标", "被动收入覆盖养老", "投资资产", "养老现金流"])
        }
        if corpus.contains("现金储备") {
            return allowed(["3个月备用金", "6个月备用金", "12个月备用金"])
        }
        if corpus.contains("降低支出") || corpus.contains("减少支出") {
            return allowed(["每月支出下降", "预算控制达标", "消费减少", "固定支出优化"])
        }
        if corpus.contains("到手") || (corpus.contains("税后") && !corpus.contains("税前")) {
            return allowed(["到手收入", "税后收入", "可支配现金", "税后月入"])
        }
        if corpus.contains("产品有人用") || (corpus.contains("有人用") && corpus.contains("产品")) {
            return allowed(["获得真实用户", "获得活跃用户", "7日留存达标", "用户复用"])
        }
        if corpus.contains("产品有口碑") {
            return allowed(["用户推荐", "客户转介绍", "好评反馈", "用户复用"])
        }
        if corpus.contains("注册转化") {
            return allowed(["注册转化率提升", "体验转化率提升", "付费转化率提升"])
        }
        if corpus.contains("需求成立") {
            return allowed(["用户需求成立", "用户愿意使用", "用户愿意付费", "用户反馈验证"])
        }
        if corpus.contains("卖出第一单") || (corpus.contains("卖出") && corpus.contains("第一单")) {
            return allowed(["第一单成交", "第一笔收入", "第一个付费客户"])
        }
        if corpus.contains("建立报价") || corpus.contains("报价体系") {
            return allowed(["建立报价表", "服务套餐定价", "成交价格标准", "付费标准"])
        }
        if corpus.contains("可复制") && corpus.contains("商业模式") {
            return allowed(["可复制增长", "可复制交付", "可复制盈利"])
        }
        if corpus.contains("稳定复购") {
            return allowed(["复购客户", "连续复购", "复购率提升"])
        }
        if corpus.contains("成交率") {
            return allowed(["咨询转成交率", "私域成交率", "销售转化率"])
        }
        if corpus.contains("接到客户") {
            return allowed(["获得第一个客户", "获得10个客户", "获得长期客户"])
        }
        if corpus.contains("私域成交") {
            return allowed(["私域成交", "私域客户转化", "私域转化率"])
        }
        if corpus.contains("做副业") {
            return allowed(["第一笔副业收入", "副业月收入3000元", "副业客户", "副业交付"])
        }
        if corpus.contains("长期关系") && corpus.contains("不是") {
            return allowed(["长期恋爱关系", "稳定恋爱关系", "明确恋爱关系"])
        }
        if corpus.contains("利润") && corpus.contains("不是") && corpus.contains("流水") {
            return allowed(["利润100万", "净利润目标", "到手利润"])
        }
        if corpus.contains("会员") && corpus.contains("系统") {
            return allowed(["会员系统完成", "订阅功能完成", "订阅系统完成", "会员功能上线"])
        }
        if corpus.contains("付费") && corpus.contains("交付") {
            return allowed(["完成一次付费交付", "完成首单付费交付", "付费交付验收", "交付验收通过"])
        }
        if corpus.contains("提高表达") || corpus.contains("表达能力") || corpus.contains("提升表达") {
            return allowed(["表达清楚", "公开表达", "公开演讲", "说服别人"])
        }
        if corpus.contains("商业模式成立") {
            return allowed(["有人买", "有复购", "有利润", "可复制"])
        }
        if corpus.contains("稳定现金流") {
            return allowed(["形成稳定现金流", "连续3个月盈利", "稳定月现金流", "连续收入"])
        }
        if corpus.contains("完成mvp") || (corpus.contains("mvp") && corpus.contains("完成")) {
            return allowed(["MVP完成", "完成MVP", "核心功能闭环", "完成核心功能闭环"])
        }
        if (corpus.contains("app") || corpus.contains("App")) && corpus.contains("上线") {
            return allowed(["内测上线", "公测上线", "应用商店上线", "App Store上架"])
        }
        if corpus.contains("真实用户") {
            return allowed(["获得100位真实用户", "获得100个真实用户", "100位真实用户"])
        }
        if corpus.contains("愿意付费") {
            return allowed(["付费验证", "获得第一个付费用户", "验证用户愿意付费"])
        }
        if corpus.contains("rmp") && (corpus.contains("有用") || corpus.contains("觉得")) {
            return allowed(["用户正反馈", "用户愿意继续使用", "获得10条用户反馈", "用户满意度提升"])
        }
        if corpus.contains("程序员") && corpus.contains("offer") {
            return allowed(["程序员Offer", "程序员offer"])
        }
        if corpus.contains("跳槽") && corpus.contains("成功") {
            return allowed(["跳槽成功", "目标岗位Offer", "成功跳槽"])
        }
        if corpus.contains("肠胃") {
            return allowed(["肠胃不适减少", "排便规律", "饮食稳定", "肠胃稳定"])
        }
        if corpus.contains("精力评分") {
            return allowed(["精力评分达到7分", "精力评分7分以上", "连续30天精力评分7分"])
        }
        if corpus.contains("codex") {
            return allowed(["完成Codex开发任务", "Codex功能开发完成", "掌握Codex使用"])
        }
        if corpus.contains("独立开发") && (corpus.contains("app") || corpus.contains("App")) {
            return allowed(["独立开发App", "完成App功能", "独立完成App"])
        }
        if corpus.contains("第一单") && corpus.contains("设计") {
            return allowed(["获得第一单设计收入", "完成第一单设计交付"])
        }
        if corpus.contains("会员") || corpus.contains("有人买") {
            return allowed(["10位付费会员", "50位付费会员", "100位付费会员", "首月会员收入"])
        }
        if corpus.contains("闭环") || corpus.contains("跑通") {
            return allowed(["核心流程闭环", "支付流程闭环", "注册流程闭环", "全流程跑通"])
        }
        if corpus.contains("拉跨") || corpus.contains("准确率") {
            return allowed(["AI准确率90%", "100案例测试通过", "用户反馈验证", "20案例测试"])
        }
        if corpus.contains("可信") || corpus.contains("页面") {
            return allowed(["UI信任感提升", "页面转化率提升", "用户反馈改善", "设计迭代完成"])
        }
        if corpus.contains("用户喜欢") || corpus.contains("用户回来") || corpus.contains("用户满意") {
            return allowed(["10条用户反馈", "7日留存40%", "NPS提升", "用户满意度提升"])
        }
        if corpus.contains("业务") && (corpus.contains("月入") || corpus.contains("万")) {
            return allowed(["业务月收入1万元", "业务月利润5000元", "业务月流水3万元", "第一笔业务收入"])
        }
        if corpus.contains("交付") {
            return allowed(["完成一次客户交付", "完成第一个项目交付", "完成首单交付", "交付验收通过"])
        }
        if corpus.contains("开店") {
            return allowed(["第一家店开业", "完成选址", "完成装修", "首月营业"])
        }
        if corpus.contains("转介绍") {
            return allowed(["3个转介绍客户", "5个转介绍客户", "转介绍成交1单", "转介绍率10%"])
        }
        if corpus.contains("商业闭环") {
            return allowed(["商业闭环验证", "获客-成交-复购闭环", "第一笔商业收入", "商业模式验证"])
        }
        if corpus.contains("第一桶金") || corpus.contains("第一笔收入") {
            return allowed(["获得第一笔收入", "第一笔非工资收入", "第一笔业务收入", "第一笔内容收入"])
        }
        if corpus.contains("升职") || corpus.contains("主管") {
            return allowed(["升职为主管", "晋升一级", "获得管理岗", "团队负责人"])
        }
        if corpus.contains("大厂") {
            return allowed(["进入目标大厂", "获得大厂Offer", "通过大厂面试", "大厂入职"])
        }
        if corpus.contains("转正") {
            return allowed(["试用期转正", "转正成功", "通过转正考核", "正式员工"])
        }
        if corpus.contains("进面") {
            return allowed(["进入面试", "通过笔试进面", "面试环节", "结构化面试"])
        }
        if corpus.contains("学ai") {
            return allowed(["掌握AI工作流", "会用AI辅助开发", "AI产品开发", "AI工具熟练"])
        }
        if corpus.contains("10本书") || corpus.contains("10本") {
            return allowed(["读完10本书", "读完12本书", "读完20本书", "每月读2本书"])
        }
        if corpus.contains("睡够") || corpus.contains("7小时") {
            return allowed(["连续30天睡够7小时", "连续14天睡够7小时", "平均睡眠7小时", "睡眠达标"])
        }
        if corpus.contains("7点") && corpus.contains("起床") {
            return allowed(["连续30天7点起床", "连续14天7点起床", "工作日7点起床", "早起习惯养成"])
        }
        if corpus.contains("内容收入") || corpus.contains("第一笔内容") {
            return allowed(["第一笔内容收入", "内容月收入1000元", "首单内容变现", "内容付费验证"])
        }
        if corpus.contains("播放") {
            return allowed(["单条10万播放", "单条50万播放", "累计100万播放", "爆款视频1条"])
        }
        if corpus.contains("文章") && corpus.contains("30") {
            return allowed(["发布30篇文章", "完成30篇长文", "30篇公众号更新", "30篇内容输出"])
        }
        if corpus.contains("个人ip") {
            return allowed(["建立个人IP", "IP定位清晰", "IP粉丝1万", "IP商业验证"])
        }
        if corpus.contains("导师") && corpus.contains("认可") {
            return allowed(["获得导师认可", "论文导师签字", "导师推荐", "导师评价优秀"])
        }
        if corpus.contains("买车") {
            return allowed(["存够买车首付", "全款买车", "贷款买车", "换车"])
        }
        if corpus.contains("考公") && corpus.contains("上岸") {
            return allowed(["考公上岸", "国考录取", "省考录取", "事业编录取"])
        }
        if corpus.contains("上岸") && corpus.contains("考公") {
            return allowed(["考公上岸", "国考录取", "省考录取", "事业编录取"])
        }
        if corpus.contains("普通话") {
            return allowed(["普通话二甲", "普通话一甲", "普通话二级乙等", "普通话三级甲等"])
        }
        if corpus.contains("领导") && corpus.contains("认可") {
            return allowed(["获得领导认可", "领导绩效好评", "领导提名晋升", "领导推荐"])
        }
        if corpus.contains("绩效") && corpus.contains("a") {
            return allowed(["绩效达到A", "绩效A级", "季度绩效A", "年度绩效A"])
        }
        if corpus.contains("赚很多") || corpus.contains("赚很多钱") {
            return allowed(["赚钱达到目标", "副业赚钱月入1万", "被动收入覆盖支出", "赚钱不再焦虑"])
        }
        if corpus.contains("不缺钱") {
            return allowed(["不缺钱且覆盖支出", "存款覆盖6个月支出", "被动收入覆盖支出", "资产性收入覆盖支出"])
        }
        if corpus.contains("不用上班") {
            return allowed(["不用上班也能生活", "不用上班覆盖支出", "自由职业收入", "被动收入不用上班"])
        }
        if corpus.contains("不打工") {
            return allowed(["不打工也能生活", "不打工覆盖支出", "创业收入替代打工", "自由职业不打工"])
        }
        if corpus.contains("做项目") || (corpus.contains("项目") && corpus.contains("做")) {
            return allowed(["完成第一个项目", "项目交付验收", "项目上线", "项目获得用户"])
        }
        if corpus.contains("身体好") {
            return allowed(["身体指标恢复正常", "体检全部正常", "连续30天身体状态良好", "身体恢复达标"])
        }
        if corpus.contains("有人陪") {
            return allowed(["有人陪的恋爱关系", "建立陪伴关系", "每周有人陪", "稳定陪伴关系"])
        }
        if corpus.contains("不孤独") {
            return allowed(["不孤独且有陪伴", "建立不孤独社交圈", "不孤独恋爱关系", "每周社交不孤独"])
        }
        if corpus.contains("年入100万") {
            return allowed(["个人年收入100万元", "到手年收入100万元", "个人收入100万", "税后年收入100万元"])
        }
        if corpus.contains("完成一次交付") {
            return allowed(["完成一次交付", "完成一次客户交付", "完成首单交付", "交付验收通过"])
        }
        if corpus.contains("第一桶金") {
            return allowed(["获得第一笔收入", "第一笔非工资收入", "第一笔业务收入", "第一笔内容收入"])
        }
        if corpus.contains("赚很多") || corpus.contains("不缺钱") {
            return allowed(["被动收入覆盖支出", "存款50万元", "月收入3万元", "资产100万元"])
        }
        if corpus.contains("生活费") || corpus.contains("不用愁") {
            return allowed(["被动收入覆盖生活费", "存款6个月生活费", "月收入覆盖支出", "财务缓冲"])
        }
        if corpus.contains("备用金") || corpus.contains("安全感") {
            return allowed(["6个月备用金", "12个月备用金", "3万元备用金", "10万元备用金"])
        }
        if corpus.contains("不用上班") || corpus.contains("不打工") {
            return allowed(["被动收入覆盖支出", "副业收入覆盖生活", "自由职业收入", "创业收入"])
        }
        if corpus.contains("月入过万") || corpus.contains("月入一万") {
            return allowed(["月收入1万元", "副业月收入1万元", "连续3个月月入1万", "税后月入1万"])
        }
        if corpus.contains("过线") {
            return allowed(["考研过线", "考试过线", "过国家线", "过复试线"])
        }
        if corpus.contains("考上") {
            return allowed(["考研考上", "考公考上", "考试考上", "目标考试考上"])
        }
        if corpus.contains("成绩") {
            return allowed(["成绩提升20分", "成绩达到目标", "GPA提升", "排名提升"])
        }
        if corpus.contains("录取") && !corpus.contains("考研") && !corpus.contains("考公") {
            return allowed(["成功录取", "考研录取", "考公录取", "目标院校录取"])
        }
        if corpus.contains("不孤独") || (corpus.contains("对象") && corpus.contains("不是朋友")) {
            return allowed(["建立恋爱关系", "找到对象", "开始约会", "确定关系"])
        }
        if corpus.contains("专注") {
            return allowed(["连续30天专注2小时", "每日深度工作2小时", "专注习惯养成", "减少分心50%"])
        }
        if corpus.contains("复盘") {
            return allowed(["每周方向回顾1次", "连续4周回顾", "建立回顾习惯", "月度方向回顾"])
        }
        if corpus.contains("ai准确率") || corpus.contains("提高ai") {
            return allowed(["20案例测试", "100案例测试", "用户反馈验证", "AI准确率90%"])
        }
        if corpus.contains("创业") {
            return allowed(["第一个客户", "第一笔收入", "第一次交付", "商业验证"])
        }
        if corpus.contains("商业模式") {
            return allowed(["商业验证"])
        }
        if corpus.contains("找工作") {
            return allowed(["获得面试", "获得Offer", "成功入职", "转正成功"])
        }
        if corpus.contains("产品经理") && corpus.contains("offer") {
            return allowed(["产品经理Offer"])
        }
        if corpus.contains("涨薪") && !corpus.contains("%") {
            return allowed(["涨薪20%", "涨薪30%", "涨薪50%", "涨薪100%"])
        }
        if corpus.contains("跳槽") {
            return allowed(["薪资提升", "平台升级", "行业转换", "岗位匹配"])
        }
        if corpus.contains("转行") {
            return allowed(["方向确定", "技能补齐", "获得面试", "成功入职"])
        }
        if corpus.contains("学英语") || (corpus.contains("英语") && corpus.contains("学")) {
            return allowed(["考试", "工作", "出国", "日常交流"])
        }
        if corpus.contains("学编程") {
            return allowed(["看懂代码", "能修改代码", "独立开发项目", "靠编程赚钱"])
        }
        if corpus.contains("学ai") {
            return allowed(["会用AI", "AI工作流", "AI产品开发", "AI辅助开发"])
        }
        if corpus.contains("提高写作") || corpus.contains("写作") && corpus.contains("提高") {
            return allowed(["文章输出", "长文写作", "商业文案", "写作变现"])
        }
        if corpus.contains("提升表达") || corpus.contains("表达") && primaryCategory == "技能" {
            return allowed(["说清楚", "演讲表达", "说服表达", "公开分享"])
        }
        if corpus.contains("减肥") && !corpus.contains("kg") && !corpus.contains("斤") {
            return allowed(["体重下降", "体脂下降", "腰围减少", "达到目标体重"])
        }
        if corpus.contains("早睡早起") {
            return allowed(["早睡", "早起", "睡够时间", "连续达标"])
        }
        if corpus.contains("每周运动") || corpus.contains("运动3次") {
            return allowed(["每周运动3次"])
        }
        if (corpus.contains("恋爱") || corpus.contains("女朋友") || corpus.contains("男朋友"))
            && !corpus.contains("控制欲") && !corpus.contains("占有欲") {
            return allowed(["建立恋爱关系", "开始约会", "确定关系", "长期关系"])
        }
        if corpus.contains("付费用户") || (corpus.contains("100") && corpus.contains("付费")) {
            return allowed(["90天获得100付费用户", "180天获得100付费用户", "获得100位付费用户", "自定义时间"])
        }
        if corpus.contains("精力恢复") || corpus.contains("精力") && primaryCategory == "健康" {
            return allowed(["精力恢复", "精力评分提升", "精力稳定", "精力充沛"])
        }
        if corpus.contains("脱单") {
            return allowed(["认识对象", "开始约会", "确定关系", "长期关系"])
        }
        if corpus.contains("结婚") {
            return allowed(["订婚", "领证", "举办婚礼", "建立家庭"])
        }
        if corpus.contains("交朋友") {
            return allowed(["认识新朋友", "建立稳定联系人", "找到知心朋友", "加入圈子"])
        }
        if corpus.contains("自媒体") || corpus.contains("做自媒体") {
            return allowed(["内容定位", "稳定更新", "粉丝增长", "内容变现"])
        }
        if corpus.contains("家庭关系变好") || corpus.contains("家庭少吵架") {
            return allowed(["减少争吵", "增加沟通", "增加陪伴", "获得理解"])
        }
        if corpus.contains("情绪稳定") {
            return allowed(["情绪稳定", "焦虑下降", "内耗下降", "情绪平稳"])
        }
        if corpus.contains("上岸") && !corpus.contains("考研") && !corpus.contains("考公") {
            return allowed(["考研上岸", "考公上岸", "考编上岸", "事业编上岸"])
        }
        if corpus.contains("拿证") {
            return allowed(["教资拿证", "CPA拿证", "法考取证", "计算机二级拿证"])
        }
        if corpus.contains("拿奖") {
            return allowed(["国奖拿奖", "校级拿奖", "竞赛拿奖", "优秀学生拿奖"])
        }
        if corpus.contains("成功") || corpus.contains("优秀") || corpus.contains("改变命运") || corpus.contains("证明自己") {
            return allowed(["收入证明", "作品证明", "事业证明", "能力证明"])
        }
        if corpus.contains("人生方向") {
            return allowed(["确定主线", "验证方向", "明确北极星", "90天方向验证"])
        }
        if corpus.contains("进入复试") || corpus.contains("复试") {
            return allowed(["考研进入复试", "目标院校复试", "复试通过"])
        }
        if corpus.contains("单科过线") {
            return allowed(["单科分数线达标", "单科过线", "单科达标"])
        }
        if corpus.contains("考研英语") && corpus.contains("70") {
            return allowed(["考研英语70分"])
        }
        if corpus.contains("数学考") && corpus.contains("120") {
            return allowed(["数学120分", "数学考120分"])
        }
        if corpus.contains("面试逆袭") {
            return allowed(["面试通过", "面试分数提升", "终面通过"])
        }
        if corpus.contains("论文发表") {
            return allowed(["论文发表", "论文录用"])
        }
        if corpus.contains("专利授权") || corpus.contains("专利") {
            return allowed(["专利授权"])
        }
        if corpus.contains("净利润") && corpus.contains("10") {
            return allowed(["净利润10万元", "净利润10万"])
        }
        if corpus.contains("流水") && corpus.contains("100") {
            return allowed(["营业额100万元", "流水100万元"])
        }
        if corpus.contains("月结余") || (corpus.contains("结余") && corpus.range(of: #"\d+"#, options: .regularExpression) != nil) {
            if corpus.contains("家庭") {
                return allowed(["家庭每月结余5000元", "家庭月结余5000元"])
            }
            return allowed(["月结余3000元", "每月结余3000元"])
        }
        if corpus.contains("6个月备用金") {
            return allowed(["6个月生活备用金", "建立6个月备用金"])
        }
        if corpus.contains("投资年化") {
            return allowed(["投资年化收益10%", "年化收益10%"])
        }
        if corpus.contains("房租收入") && corpus.contains("生活费") {
            return allowed(["房租收入覆盖生活费"])
        }
        if corpus.contains("减少每月支出") || (corpus.contains("支出") && corpus.contains("减少")) {
            return allowed(["每月支出减少2000元", "支出减少2000元"])
        }
        if corpus.contains("还清网贷") || corpus.contains("网贷") {
            return allowed(["还清网贷"])
        }
        if corpus.contains("信用卡") && corpus.contains("逾期") {
            return allowed(["信用卡按时还款", "信用卡不逾期"])
        }
        if corpus.contains("注册流程") {
            return allowed(["注册流程完成", "注册流程跑通", "完成注册流程"])
        }
        if corpus.contains("新手引导") {
            return allowed(["新手引导完成", "用户引导流程完成", "完成用户引导"])
        }
        if corpus.contains("复盘模块") {
            return allowed(["方向回顾模块完成"])
        }
        if corpus.contains("蓝图规划模块") {
            return allowed(["蓝图规划模块完成"])
        }
        if corpus.contains("结果澄清ai") {
            return allowed(["结果澄清AI完成", "结果澄清AI准确率测试通过"])
        }
        if corpus.contains("验证目标ai") {
            return allowed(["验证目标AI完成", "验证目标准确率达标"])
        }
        if corpus.contains("障碍识别ai") {
            return allowed(["障碍识别AI完成"])
        }
        if corpus.contains("时间资源ai") {
            return allowed(["时间资源AI完成"])
        }
        if corpus.contains("蓝图生成ai") {
            return allowed(["蓝图生成AI完成"])
        }
        if corpus.contains("rmp") && corpus.contains("内测") {
            return allowed(["RMP完成10人内测", "完成10人内测"])
        }
        if corpus.contains("注册公司") {
            return allowed(["注册公司"])
        }
        if corpus.contains("找到合伙人") || corpus.contains("合伙人") {
            return allowed(["找到合伙人"])
        }
        if corpus.contains("3人团队") {
            return allowed(["建立3人团队"])
        }
        if corpus.contains("月复购率") {
            return allowed(["月复购率20%"])
        }
        if corpus.contains("成交率") && corpus.contains("30") {
            return allowed(["成交率30%", "成交率提升到30%"])
        }
        if corpus.contains("长期客户") {
            return allowed(["10个长期客户", "获得10个长期客户"])
        }
        if corpus.contains("报价体系") {
            return allowed(["报价体系跑通", "建立报价体系"])
        }
        if corpus.contains("私域转化率") {
            return allowed(["私域转化率10%"])
        }
        if corpus.contains("服务标准化") {
            return allowed(["服务流程标准化", "服务标准化完成"])
        }
        if corpus.contains("连续3个月盈利") {
            return allowed(["连续3个月盈利"])
        }
        if corpus.contains("实习offer") {
            return allowed(["实习Offer"])
        }
        if corpus.contains("校招offer") {
            return allowed(["校招Offer"])
        }
        if corpus.contains("社招offer") {
            return allowed(["社招Offer"])
        }
        if corpus.contains("通过一面") {
            return allowed(["通过一面"])
        }
        if corpus.contains("通过二面") {
            return allowed(["通过二面"])
        }
        if corpus.contains("减少加班") {
            return allowed(["加班减少", "工作时长下降"])
        }
        if corpus.contains("远程工作") {
            return allowed(["远程工作岗位", "远程工作模式"])
        }
        if corpus.contains("英文论文") {
            return allowed(["看懂英文论文"])
        }
        if corpus.contains("英文交流") && corpus.contains("10") {
            return allowed(["10分钟英文交流", "完成英语口语10分钟表达"])
        }
        if corpus.contains("6000词") {
            return allowed(["背完6000词"])
        }
        if corpus.contains("文献综述") {
            return allowed(["文献综述完成", "完成文献综述"])
        }
        if corpus.contains("开题报告") {
            return allowed(["开题报告完成"])
        }
        if corpus.contains("研究报告") && !corpus.contains("产品") {
            return allowed(["研究报告完成"])
        }
        if corpus.contains("知识库搭建") || corpus.contains("知识库") {
            return allowed(["知识库搭建完成", "完成知识库搭建"])
        }
        if corpus.contains("学习计划") {
            return allowed(["学习规划模块完成"])
        }
        if corpus.contains("结构化表达") {
            return allowed(["结构化表达", "掌握结构化表达"])
        }
        if corpus.contains("每周输出") && corpus.contains("笔记") {
            return allowed(["每周输出3篇笔记"])
        }
        if corpus.contains("figma") {
            return allowed(["完成Figma原型", "Figma原型完成"])
        }
        if corpus.contains("ui设计稿") || (corpus.contains("ui") && corpus.contains("设计稿")) {
            return allowed(["UI设计稿完成", "完成UI设计稿"])
        }
        if corpus.contains("flutter") {
            return allowed(["掌握Flutter基础", "完成Flutter项目", "Flutter开发能力"])
        }
        if corpus.contains("鸿蒙") && corpus.contains("demo") {
            return allowed(["完成鸿蒙开发Demo", "鸿蒙开发Demo完成"])
        }
        if corpus.contains("网页") {
            return allowed(["网页完成", "前端页面完成", "完成一个网页"])
        }
        if corpus.contains("剪辑") && corpus.contains("学会") {
            return allowed(["完成视频剪辑作品", "视频剪辑能力"])
        }
        if corpus.contains("短视频作品") {
            return allowed(["短视频作品完成"])
        }
        if corpus.contains("摄影") && corpus.contains("学会") {
            return allowed(["完成摄影作品", "摄影能力"])
        }
        if corpus.contains("商业海报") || corpus.contains("海报") {
            return allowed(["商业海报完成", "完成海报设计"])
        }
        if corpus.contains("excel") && corpus.contains("数据表") {
            return allowed(["Excel数据表完成"])
        }
        if corpus.contains("ppt汇报") || (corpus.contains("ppt") && corpus.contains("汇报")) {
            return allowed(["PPT汇报完成"])
        }
        if corpus.contains("数据分析报告") {
            return allowed(["数据分析报告完成", "完成数据分析报告"])
        }
        if corpus.contains("cursor") && corpus.contains("改代码") {
            return allowed(["用Cursor完成代码修改", "掌握Cursor开发"])
        }
        if corpus.contains("codex") && corpus.contains("开发") {
            return allowed(["用Codex完成开发功能", "掌握Codex使用"])
        }
        if corpus.contains("api接口") || corpus.contains("api") {
            return allowed(["API接口完成"])
        }
        if corpus.contains("数据库设计") {
            return allowed(["数据库设计完成"])
        }
        if corpus.contains("登录功能") {
            return allowed(["登录功能完成"])
        }
        if corpus.contains("打卡功能") {
            return allowed(["习惯记录功能完成"])
        }
        if corpus.contains("锁机功能") {
            return allowed(["锁机功能完成"])
        }
        if corpus.contains("金币奖励") {
            return allowed(["金币奖励系统完成"])
        }
        if corpus.contains("发布10篇") || (corpus.contains("10篇") && corpus.contains("内容")) {
            return allowed(["发布10篇内容"])
        }
        if corpus.contains("连续30天更新") {
            return allowed(["连续30天更新内容"])
        }
        if corpus.contains("公众号") && corpus.contains("阅读") {
            return allowed(["公众号阅读量1万"])
        }
        if corpus.contains("小红书") {
            return allowed(["小红书1000粉"])
        }
        if corpus.contains("抖音") && corpus.contains("播放") {
            return allowed(["抖音10万播放"])
        }
        if corpus.contains("b站") && corpus.contains("播放") {
            return allowed(["B站1万播放"])
        }
        if corpus.contains("有效评论") {
            return allowed(["100条有效评论"])
        }
        if corpus.contains("私信咨询") {
            return allowed(["10人私信咨询", "私信咨询10人"])
        }
        if corpus.contains("内容定位") {
            return allowed(["内容定位完成", "建立个人IP定位"])
        }
        if corpus.contains("知识付费") {
            return allowed(["知识付费课程完成", "获得第一笔内容收入"])
        }
        if corpus.contains("第一节课") {
            return allowed(["卖出第一节课", "第一笔课程收入"])
        }
        if corpus.contains("直播首秀") {
            return allowed(["完成第一次直播", "直播首秀完成"])
        }
        if corpus.contains("直播成交") {
            return allowed(["直播成交第一单"])
        }
        if corpus.contains("带货收入") {
            return allowed(["带货收入1000元"])
        }
        if corpus.contains("广告合作") {
            return allowed(["广告合作一次", "获得一次商业合作"])
        }
        if corpus.contains("代表作") {
            return allowed(["代表作品完成", "完成一个内容作品集"])
        }
        if corpus.contains("出版") && corpus.contains("书") {
            return allowed(["出版一本书", "完成书稿"])
        }
        if corpus.contains("电子书") {
            return allowed(["电子书完成"])
        }
        if corpus.contains("选题库") {
            return allowed(["选题库完成", "建立内容发布流程"])
        }
        if corpus.contains("爆款选题") {
            return allowed(["10个爆款选题", "完成10个选题测试"])
        }
        if corpus.contains("亲子关系") {
            return allowed(["亲子沟通改善", "连续4周减少家庭争吵", "家庭关系理解增加"])
        }
        if corpus.contains("少吵架") || (corpus.contains("吵架") && corpus.contains("爸爸")) {
            return allowed(["和爸爸争吵减少", "连续4周减少家庭争吵"])
        }
        if corpus.contains("陪妈妈") {
            return allowed(["每周陪妈妈一次", "每周陪伴家人一次"])
        }
        if corpus.contains("家庭开销") || (corpus.contains("承担") && corpus.contains("家庭")) {
            return allowed(["承担家庭开销"])
        }
        if corpus.contains("家庭支出记录") {
            return allowed(["建立家庭支出记录", "家庭支出记录完成"])
        }
        if corpus.contains("家庭财务沟通") {
            return allowed(["完成一次家庭财务沟通", "家庭财务沟通完成"])
        }
        if corpus.contains("妈妈体检") || (corpus.contains("体检") && corpus.contains("妈妈")) {
            return allowed(["帮妈妈完成体检", "完成一次家庭健康安排"])
        }
        if corpus.contains("父母知道") || corpus.contains("我的计划") {
            return allowed(["让父母明确知道当前计划", "向父母说明当前计划"])
        }
        if corpus.contains("家庭边界") {
            return allowed(["建立家庭边界", "完成一次家庭边界沟通"])
        }
        if corpus.contains("家庭内耗") {
            return allowed(["家庭内耗减少", "内耗时间减少50%"])
        }
        if corpus.contains("焦虑次数") {
            return allowed(["焦虑频率下降30%", "焦虑次数减少50%"])
        }
        if corpus.contains("胡思乱想") {
            return allowed(["睡前胡思乱想减少", "睡前焦虑次数下降50%"])
        }
        if corpus.contains("崩溃次数") {
            return allowed(["崩溃次数减少50%", "崩溃次数减少"])
        }
        if corpus.contains("情绪急救卡") {
            return allowed(["完成情绪急救卡", "情绪急救卡完成"])
        }
        if corpus.contains("认知转念") {
            return allowed(["完成10次认知转念"])
        }
        if corpus.contains("自责") {
            return allowed(["自责减少", "自我攻击减少"])
        }
        if corpus.contains("害怕失败") {
            return allowed(["失败恐惧减少", "减少害怕失败"])
        }
        if corpus.contains("刷手机") {
            return allowed(["睡前不刷手机", "连续30天睡前不刷短剧"])
        }
        if corpus.contains("短剧时间") || corpus.contains("短剧") {
            return allowed(["短剧时间减少", "连续30天睡前不刷短剧"])
        }
        if corpus.contains("恢复行动力") || corpus.contains("行动力") {
            return allowed(["行动恢复", "能开始做事", "恢复行动力"])
        }
        if corpus.contains("日本") && (corpus.contains("生活") || corpus.contains("居住") || corpus.contains("移民")) {
            return allowed(["日本留学", "日本工作", "日本长期居住", "日本移民"])
        }
        if corpus.contains("去哪里都可以") || (corpus.contains("哪里都可以") && corpus.contains("去")) {
            return allowed(["地点自由", "远程工作", "旅居生活", "时间自由"])
        }
        // Case426-500 生活方式预设候选
        if corpus.contains("搬出去住") || corpus.contains("离开家里") {
            return allowed(["独立租房", "搬家预算", "稳定居住", "独立居住"])
        }
        if corpus.contains("一个人生活") {
            return allowed(["独立居住", "独立经济", "独立作息", "稳定居住"])
        }
        if corpus.contains("更好的房子") || (corpus.contains("租") && corpus.contains("房子")) {
            return allowed(["租到更好房子", "租金预算", "通勤距离", "稳定租房"])
        }
        if corpus.contains("生活规律") {
            return allowed(["规律作息", "规律饮食", "固定节律", "固定作息"])
        }
        if corpus.contains("每天早起") {
            return allowed(["固定起床时间", "连续早起天数", "早起习惯", "7点起床"])
        }
        if corpus.contains("每天运动") {
            return allowed(["每天运动", "每周运动次数", "运动时长", "每周运动3次"])
        }
        if corpus.contains("少吃外卖") {
            return allowed(["外卖次数减少", "自己做饭", "饮食记录", "每周做饭次数"])
        }
        if corpus.contains("学会做饭") {
            return allowed(["会做基础餐", "一周做饭次数", "做出固定菜品", "自己做饭"])
        }
        if corpus.contains("房间干净") {
            return allowed(["房间整理", "每周清洁", "收纳完成", "房间整洁"])
        }
        if corpus.contains("断舍离") {
            return allowed(["清理物品", "收纳整理", "减少囤积", "断舍离完成"])
        }
        if corpus.contains("养成阅读习惯") || (corpus.contains("阅读习惯") && corpus.contains("养成")) {
            return allowed(["每天阅读", "每月读书数量", "输出笔记", "持续阅读"])
        }
        if corpus.contains("少玩游戏") {
            return allowed(["游戏时间减少", "工作时不玩", "替代行动", "游戏时长下降"])
        }
        if corpus.contains("戒掉熬夜") || corpus.contains("熬夜刷手机") {
            return allowed(["睡前不刷手机", "不熬夜", "屏幕时间下降", "固定睡觉时间"])
        }
        if corpus.contains("少喝奶茶") {
            return allowed(["奶茶次数减少", "糖分摄入减少", "替代饮品", "少喝含糖饮料"])
        }
        if corpus.contains("皮肤变好") {
            return allowed(["痘痘减少", "作息改善", "护肤习惯", "饮食改善"])
        }
        if corpus.contains("牙齿变整齐") || corpus.contains("牙齿矫正") {
            return allowed(["牙齿矫正", "牙科检查", "口腔护理", "矫正方案"])
        }
        if corpus.contains("穿衣更好看") {
            return allowed(["穿搭改善", "体型改善", "衣橱整理", "穿衣风格"])
        }
        if corpus.contains("气质变好") {
            return allowed(["体态改善", "穿搭改善", "表达训练", "礼仪训练"])
        }
        if corpus.contains("声音好听") {
            return allowed(["发声训练", "普通话训练", "表达训练", "声音练习"])
        }
        if corpus.contains("普通话标准") {
            return allowed(["普通话等级", "发音训练", "普通话考试", "普通话二甲"])
        }
        if corpus.contains("练字") {
            return allowed(["字迹改善", "每日练字", "书法作品", "持续练习"])
        }
        if corpus.contains("学画画") {
            return allowed(["绘画基础", "完成作品", "临摹练习", "每周画画"])
        }
        if corpus.contains("学钢琴") {
            return allowed(["钢琴曲目", "每周练习", "演奏能力", "钢琴基础"])
        }
        if corpus.contains("学唱歌") {
            return allowed(["音准提升", "气息训练", "完成一首歌", "唱歌练习"])
        }
        if corpus.contains("学跳舞") {
            return allowed(["舞蹈动作", "完成一支舞", "每周练习", "舞蹈基础"])
        }
        if corpus.contains("培养一个爱好") || corpus.contains("培养爱好") {
            return allowed(["运动爱好", "艺术爱好", "内容爱好", "社交爱好"])
        }
        if corpus.contains("周末不荒废") {
            return allowed(["周末计划", "周末学习", "周末运动", "周末社交"])
        }
        if corpus.contains("仪式感") {
            return allowed(["晨间仪式", "睡前仪式", "节律仪式", "每日仪式"])
        }
        if corpus.contains("生活更精致") {
            return allowed(["居住环境", "穿搭改善", "饮食改善", "时间分配"])
        }
        if corpus.contains("少发脾气") {
            return allowed(["发脾气次数减少", "冲突前暂停", "情绪表达", "情绪记录"])
        }
        if corpus.contains("不那么敏感") {
            return allowed(["过度解读减少", "情绪波动减少", "关系安全感", "敏感反应下降"])
        }
        if corpus.contains("不玻璃心") {
            return allowed(["受挫恢复更快", "自我攻击减少", "情绪稳定", "抗压提升"])
        }
        if corpus.contains("不怕被拒绝") {
            return allowed(["被拒绝恐惧下降", "主动尝试次数增加", "拒绝耐受提升", "主动表达"])
        }
        if corpus.contains("敢表达自己") {
            return allowed(["主动表达", "公开表达", "清楚表达", "表达训练"])
        }
        if corpus.contains("学会拒绝") {
            return allowed(["边界表达", "拒绝次数", "减少讨好", "建立边界"])
        }
        if corpus.contains("不讨好别人") || corpus.contains("不讨好") {
            return allowed(["讨好行为减少", "边界建立", "自我表达", "减少讨好"])
        }
        if corpus.contains("远离消耗") {
            return allowed(["减少联系", "建立边界", "关系止损", "远离消耗关系"])
        }
        if corpus.contains("让领导信任") {
            return allowed(["任务交付稳定", "负责核心项目", "获得正反馈", "领导认可"])
        }
        if corpus.contains("稳定的人") && corpus.contains("成为") {
            return allowed(["情绪稳定", "作息稳定", "收入稳定", "关系稳定"])
        }
        if corpus.contains("温柔的人") {
            return allowed(["情绪表达", "沟通方式", "关系相处", "温柔沟通"])
        }
        if corpus.contains("成为自律的人") || (corpus.contains("自律的人") && corpus.contains("成为")) {
            return allowed(["早起习惯", "专注训练", "方向回顾", "习惯坚持"])
        }
        if corpus.contains("有魅力的人") {
            return allowed(["外形改善", "表达提升", "社交提升", "能力提升"])
        }
        if corpus.contains("可靠的人") || corpus.contains("靠谱的人") || corpus.contains("成为可靠") {
            return allowed(["守承诺", "按时完成", "长期坚持", "值得信赖"])
        }
        if corpus.contains("被需要的人") {
            return allowed(["帮助别人", "提供价值", "稳定关系", "被他人需要"])
        }
        if corpus.contains("归属感") {
            return allowed(["稳定圈子", "亲密关系", "家庭连接", "同频朋友"])
        }
        if corpus.contains("掌控感") {
            return allowed(["计划可控", "财务可控", "情绪可控", "时间可控"])
        }
        if corpus.contains("逃避现实") {
            return allowed(["面对任务", "减少逃避行为", "完成现实行动", "直面问题"])
        }
        if corpus.contains("面对问题") {
            return allowed(["问题拆解", "下一步行动", "完成一次处理", "问题解决"])
        }
        if corpus.contains("解决拖延") {
            return allowed(["按时开始", "减少拖延时长", "完成任务", "拖延减少"])
        }
        if corpus.contains("半途而废") {
            return allowed(["完成率提高", "连续坚持", "完成一个项目", "坚持完成"])
        }
        if corpus.contains("坚持冥想") || corpus.contains("冥想") {
            return allowed(["每日冥想", "情绪稳定", "睡前放松", "持续冥想"])
        }
        if corpus.contains("三分钟热度") {
            return allowed(["持续天数", "完成率提高", "项目推进", "连续坚持"])
        }
        if corpus.contains("养成好习惯") {
            return allowed(["早睡习惯", "运动习惯", "学习习惯", "回顾习惯"])
        }
        if corpus.contains("戒掉坏习惯") {
            return allowed(["减少刷手机", "戒烟", "戒酒", "少熬夜"])
        }
        if corpus.contains("每天过得充实") {
            return allowed(["学习安排", "工作安排", "运动安排", "社交安排"])
        }
        if corpus.contains("每天有进步") {
            return allowed(["学习输出", "任务完成", "技能练习", "方向回顾"])
        }
        if corpus.contains("把时间用好") {
            return allowed(["时间记录", "计划执行", "减少浪费时间", "时间管理"])
        }
        if corpus.contains("生活幸福感") || corpus.contains("幸福感") {
            return allowed(["睡眠改善", "关系改善", "兴趣发展", "财务稳定"])
        }
        // Case501-530 人生方向 / 选择 / 价值感预设
        if corpus.contains("不知道自己想干什么") {
            return allowed(["职业方向", "学习方向", "创业方向", "生活方向"])
        }
        if corpus.contains("很迷茫") {
            return allowed(["不知道目标", "不知道选择", "不知道未来", "不知道下一步"])
        }
        if corpus.contains("不知道未来怎么办") {
            return allowed(["工作方向", "财富方向", "学习方向", "关系方向"])
        }
        if corpus.contains("人生没有方向") || corpus.contains("没有方向") {
            return allowed(["当前主线不清楚", "长期方向不清楚", "目标太多无法取舍", "不知道先做什么"])
        }
        if corpus.contains("我想重新开始"),
           !(corpus.contains("一段关系") || (corpus.contains("重新开始") && corpus.contains("关系") && !corpus.contains("重新规划"))) {
            return allowed(["重新规划工作", "重新规划生活", "重新规划学习", "重新规划关系"])
        }
        if corpus.contains("不喜欢现在的工作") {
            return allowed(["换岗位", "换公司", "换行业", "提升当前工作条件"])
        }
        if corpus.contains("不想继续读书") {
            return allowed(["找工作", "学实用技能", "换专业方向", "休整后再决定"])
        }
        if corpus.contains("考研还是工作") {
            return allowed(["考研", "工作", "先实习验证", "同时准备一段时间"])
        }
        if corpus.contains("考公还是考研") {
            return allowed(["考公", "考研", "先评估录取概率", "先评估职业目标"])
        }
        if corpus.contains("我想辞职") {
            return allowed(["找好下家再辞", "转行", "休整一段时间", "创业或自由职业"])
        }
        if corpus.contains("换城市") {
            return allowed(["为工作机会换城市", "为生活成本换城市", "为家人关系换城市", "为生活方式换城市"])
        }
        if corpus.contains("离开现在的环境") {
            return allowed(["换城市", "换工作", "换圈子", "换生活方式"])
        }
        if corpus.contains("后悔选错专业") || (corpus.contains("不喜欢") && corpus.contains("专业")) {
            return allowed(["转专业", "跨专业考研", "转行就业", "补实用技能"])
        }
        if corpus.contains("适合什么工作") {
            return allowed(["技术类工作", "沟通销售类工作", "运营管理类工作", "创作内容类工作"])
        }
        if corpus.contains("不知道自己喜欢什么") {
            return allowed(["创作类兴趣", "运动类兴趣", "社交类兴趣", "学习研究类兴趣"])
        }
        if corpus.contains("害怕做错选择") {
            return allowed(["降低选择风险", "设置试验期", "比较两个方案", "做一次小验证"])
        }
        if corpus.contains("总是在纠结") {
            return allowed(["缩短纠结时间", "建立决策标准", "做出一个选择", "用小实验验证"])
        }
        if corpus.contains("拖到最后一刻") {
            return allowed(["提前开始任务", "每天推进一点", "减少临时赶工", "建立截止前检查点"])
        }
        if corpus.contains("摆脱穷困") {
            return allowed(["提高收入", "增加存款", "找更高薪工作", "建立副业收入"])
        }
        if corpus.contains("改变家庭命运") {
            return allowed(["提高家庭收入", "建立稳定事业", "提升职业收入", "改善家庭资产"])
        }
        if corpus.contains("被别人看不起") {
            return allowed(["收入结果证明", "能力结果证明", "作品结果证明", "职业结果证明"])
        }
        if corpus.contains("不甘心") {
            return allowed(["事业突破", "财富突破", "职业突破", "作品突破"])
        }
        if corpus.contains("活出自己的人生") {
            return allowed(["自主选择职业", "建立长期事业", "拥有自由生活方式", "做真正想做的事"])
        }
        if corpus.contains("一辈子普通") {
            return allowed(["做出作品", "建立事业", "提高收入", "获得影响力"])
        }
        if corpus.contains("留下名字") || corpus.contains("历史上留下") {
            return allowed(["留下作品", "建立理论", "做出产品或发明", "产生社会影响"])
        }
        // Case531-565 现实生活版预设
        if corpus.contains("结婚") && !corpus.contains("离婚") {
            return allowed(["找到结婚对象", "订婚", "领证", "举办婚礼"])
        }
        if corpus.contains("幸福婚姻") {
            return allowed(["稳定关系", "良好沟通", "家庭规划", "长期陪伴"])
        }
        if corpus.contains("挽回婚姻") {
            return allowed(["恢复沟通", "婚姻修复", "信任重建", "共同规划"])
        }
        if corpus.contains("离婚") {
            return allowed(["评估关系", "财产安排", "子女安排", "离婚手续"])
        }
        if corpus.contains("改善夫妻关系") || corpus.contains("夫妻关系") {
            return allowed(["沟通改善", "冲突减少", "增加陪伴", "信任提升"])
        }
        if corpus.contains("真正的朋友") {
            return allowed(["深度关系", "长期朋友", "信任关系", "同频圈子"])
        }
        if corpus.contains("扩大社交圈") {
            return allowed(["新朋友", "兴趣社群", "行业圈子", "线下活动"])
        }
        if corpus.contains("融入群体") {
            return allowed(["参与活动", "建立联系", "增加互动", "稳定关系"])
        }
        if corpus.contains("修复友情") {
            return allowed(["恢复联系", "澄清误会", "重建信任", "重新建立关系"])
        }
        if corpus.contains("摆脱孤独") {
            return allowed(["增加朋友", "增加社交活动", "建立亲密关系", "加入群体"])
        }
        if corpus.contains("和领导关系更好") {
            return allowed(["提高沟通", "提高信任", "提高配合", "核心项目参与"])
        }
        if corpus.contains("得到领导认可") || (corpus.contains("领导") && corpus.contains("认可")) {
            return allowed(["工作成果", "核心任务", "项目负责", "绩效提升"])
        }
        if corpus.contains("提高影响力") {
            return allowed(["团队影响力", "项目影响力", "行业影响力", "内容影响力"])
        }
        if corpus.contains("成为团队核心") || corpus.contains("团队核心") {
            return allowed(["核心项目", "核心技能", "关键贡献", "团队负责人"])
        }
        if corpus.contains("被提拔") {
            return allowed(["晋升主管", "晋升经理", "核心岗位", "项目负责人"])
        }
        if corpus.contains("出版一本书") || (corpus.contains("出版") && corpus.contains("书")) {
            return allowed(["完成书稿", "出版", "销量", "读者反馈"])
        }
        if corpus.contains("拍一部电影") || corpus.contains("拍电影") {
            return allowed(["剧本", "拍摄", "上映", "观众反馈"])
        }
        if corpus.contains("成为作家") {
            return allowed(["完成作品", "出版", "收入", "影响力"])
        }
        if corpus.contains("成为导演") {
            return allowed(["完成短片", "完成作品", "获奖", "职业导演"])
        }
        if corpus.contains("成为艺术家") {
            return allowed(["创作作品", "展示作品", "获得认可", "职业化"])
        }
        if corpus.contains("成熟一点") {
            return allowed(["情绪稳定", "承担责任", "独立决策", "长期规划"])
        }
        if corpus.contains("我想独立") && !corpus.contains("经济独立") {
            return allowed(["经济独立", "生活独立", "思想独立", "决策独立"])
        }
        if corpus.contains("承担责任") {
            return allowed(["家庭责任", "工作责任", "财务责任", "自我管理"])
        }
        if corpus.contains("成为可靠的人") || (corpus.contains("可靠") && corpus.contains("成为")) {
            return allowed(["守承诺", "按时完成", "长期坚持", "值得信赖"])
        }
        if corpus.contains("控制情绪") {
            return allowed(["发脾气减少", "情绪稳定", "沟通改善", "自我觉察"])
        }
        if corpus.contains("欠了很多钱") || (corpus.contains("欠") && corpus.contains("钱")) {
            return allowed(["还债计划", "收入提升", "支出控制", "债务清理"])
        }
        if corpus.contains("失业") {
            return allowed(["找工作", "提升技能", "临时收入", "职业规划"])
        }
        if corpus.contains("失恋") {
            return allowed(["情绪恢复", "生活恢复", "社交恢复", "新生活规划"])
        }
        if corpus.contains("觉得自己失败了") {
            return allowed(["事业", "学业", "财富", "关系"])
        }
        if corpus.contains("对未来很害怕") || corpus.contains("害怕未来") {
            return allowed(["职业", "财富", "家庭", "健康"])
        }
        if corpus.contains("幸福人生") {
            return allowed(["家庭", "健康", "财富", "事业"])
        }
        if corpus.contains("人生圆满") {
            return allowed(["家庭", "健康", "事业", "梦想"])
        }
        if corpus.contains("活成自己喜欢的样子") {
            return allowed(["工作状态", "生活状态", "家庭状态", "身体状态"])
        }
        if corpus.contains("理想生活") {
            return allowed(["居住", "工作", "财富", "家庭"])
        }
        if corpus.contains("死而无憾") {
            return allowed(["家庭", "梦想", "作品", "体验"])
        }
        // Case566-625 居住/健康/社交/情绪/家庭预设
        if corpus.contains("搬到") && corpus.contains("城市") {
            return allowed(["确定目标城市", "找到工作机会", "评估居住成本", "适应生活方式"])
        }
        if corpus.contains("站稳脚跟") {
            return allowed(["稳定工作", "稳定收入", "居住稳定", "建立社交支持"])
        }
        if corpus.contains("回老家") {
            return allowed(["老家找到工作", "评估创业机会", "获得家庭支持", "评估生活成本"])
        }
        if corpus.contains("逃离小县城") || (corpus.contains("小县城") && corpus.contains("逃离")) {
            return allowed(["换到新城市", "找到新工作", "提升收入", "建立新圈子"])
        }
        if corpus.contains("装修") && corpus.contains("房间") {
            return allowed(["房间布局优化", "装修预算确定", "收纳方案完成", "工作区设置"])
        }
        if corpus.contains("摆脱合租") || corpus.contains("合租生活") {
            return allowed(["独居租房", "租金预算", "通勤距离优化", "居住安全提升"])
        }
        if corpus.contains("减少通勤") || (corpus.contains("通勤") && corpus.contains("时间")) {
            return allowed(["换住处", "换工作", "远程工作安排", "通勤时间目标"])
        }
        if corpus.contains("胃养好") || (corpus.contains("胃") && corpus.contains("养")) {
            return allowed(["规律饮食", "少刺激食物", "肠胃复查", "症状减少"])
        }
        if corpus.contains("不长痘") || (corpus.contains("皮肤") && corpus.contains("痘")) {
            return allowed(["痘痘减少", "睡眠改善", "饮食记录", "护肤习惯"])
        }
        if corpus.contains("驼背") {
            return allowed(["体态训练", "拉伸练习", "力量训练", "站姿改善"])
        }
        if corpus.contains("眼睛") && (corpus.contains("累") || corpus.contains("疲劳")) {
            return allowed(["用眼时间减少", "眼部休息", "屏幕时间控制", "眼科检查"])
        }
        if corpus.contains("暴饮暴食") {
            return allowed(["暴食次数减少", "触发因素记录", "替代行动", "饮食规律"])
        }
        if corpus.contains("腰酸背痛") {
            return allowed(["久坐减少", "拉伸训练", "医疗检查", "疼痛频率下降"])
        }
        if corpus.contains("陌生人") && corpus.contains("说话") {
            return allowed(["主动破冰", "简短交流", "线下互动", "社交恐惧下降"])
        }
        if corpus.contains("更会聊天") {
            return allowed(["开启话题", "接话能力", "深度聊天", "关系推进"])
        }
        if corpus.contains("另一半") && corpus.contains("理解") {
            return allowed(["需求表达", "深度沟通", "关系理解提升", "共同约定"])
        }
        if corpus.contains("猜对方") || (corpus.contains("猜") && corpus.contains("心思")) {
            return allowed(["减少猜测", "明确沟通", "关系安全感", "边界确认"])
        }
        if corpus.contains("边界感") {
            return allowed(["拒绝别人", "设定边界", "减少讨好", "保护时间"])
        }
        if corpus.contains("过度解释") {
            return allowed(["减少过度解释", "边界表达", "自我确认"])
        }
        if corpus.contains("讨好型") {
            return allowed(["讨好行为减少", "拒绝练习", "需求表达", "边界建立"])
        }
        if corpus.contains("争取利益") {
            return allowed(["谈薪", "谈判练习", "表达需求", "争取资源"])
        }
        if corpus.contains("委屈自己") {
            return allowed(["能表达需求", "能拒绝别人", "建立边界", "减少讨好"])
        }
        if corpus.contains("拒绝不合理") {
            return allowed(["拒绝表达", "工作边界", "关系边界", "沟通模板"])
        }
        if corpus.contains("情绪牵着走") {
            return allowed(["情绪觉察", "暂停反应", "转念练习", "稳定行动"])
        }
        if corpus.contains("报复心理") {
            return allowed(["愤怒减少", "注意力回收", "关系止损", "自我建设"])
        }
        if corpus.contains("放下过去") {
            return allowed(["减少联系", "减少回想", "情绪恢复", "新生活重建"])
        }
        if corpus.contains("执着一个人") {
            return allowed(["执念减少", "断联", "情绪转移", "生活恢复"])
        }
        if corpus.contains("恨") && corpus.contains("人") {
            return allowed(["怨恨减少", "情绪释放", "关系边界", "自我恢复"])
        }
        if corpus.contains("找回热情") {
            return allowed(["兴趣恢复", "低成本尝试", "日常能量恢复", "目标重启"])
        }
        if corpus.contains("生活动力") {
            return allowed(["可完成小目标", "规律生活", "关系支持", "兴趣行动"])
        }
        if corpus.contains("醒来有期待") {
            return allowed(["每日目标", "兴趣安排", "关系连接", "身体状态"])
        }
        if corpus.contains("浑浑噩噩") {
            return allowed(["作息稳定", "任务明确", "每日完成感", "减少逃避"])
        }
        if corpus.contains("对生活的掌控") {
            return allowed(["时间掌控", "财务掌控", "情绪掌控", "任务掌控"])
        }
        if corpus.contains("一团乱") {
            return allowed(["作息整理", "房间整理", "财务整理", "任务整理"])
        }
        if corpus.contains("家里") && corpus.contains("温暖") {
            return allowed(["家庭沟通", "陪伴增加", "居住环境改善", "冲突减少"])
        }
        if corpus.contains("婆媳关系") {
            return allowed(["边界沟通", "伴侣协调", "冲突减少", "相处规则"])
        }
        if corpus.contains("工作空间") || (corpus.contains("安静") && corpus.contains("工作")) {
            return allowed(["独立书桌", "安静房间", "共享办公", "工作室"])
        }
        // Case626-660 金钱/恋爱/职业/健康/成长/梦想/价值感
        if corpus.contains("算着花钱") {
            return allowed(["收入提高", "支出降低", "建立备用金", "增加副业收入"])
        }
        if corpus.contains("给父母") && corpus.contains("更好") {
            return allowed(["增加家庭收入", "改善居住条件", "医疗保障", "更多陪伴"])
        }
        if corpus.contains("属于自己的车") || (corpus.contains("买") && corpus.contains("车")) {
            return allowed(["攒首付", "全款购车", "月供能力", "明确用车需求"])
        }
        if corpus.contains("应急资金") {
            return allowed(["3个月备用金", "6个月备用金", "12个月备用金", "家庭备用金"])
        }
        if corpus.contains("担心失业") {
            return allowed(["提升技能", "增加存款", "副业收入", "行业竞争力"])
        }
        if corpus.contains("真正爱我") {
            return allowed(["认识异性", "建立关系", "长期恋爱", "找到婚姻对象"])
        }
        if corpus.contains("喜不喜欢") {
            return allowed(["表达心意", "增加了解", "约会接触", "明确关系"])
        }
        if corpus.contains("结束单身") || corpus.contains("单身生活") {
            return allowed(["增加认识异性机会", "建立联系", "开始约会", "建立恋爱关系"])
        }
        if corpus.contains("值得被爱") {
            return allowed(["情绪稳定", "自我成长", "沟通能力", "建立边界"])
        }
        if corpus.contains("热爱的工作") {
            return allowed(["兴趣方向", "擅长方向", "市场需求", "职业试验"])
        }
        if corpus.contains("收入") && corpus.contains("工作") {
            return allowed(["涨薪", "跳槽", "转行", "升职"])
        }
        if corpus.contains("工作更有意义") {
            return allowed(["帮助别人", "创造价值", "成长空间", "扩大影响力"])
        }
        if corpus.contains("喜欢") && corpus.contains("赚钱") {
            return allowed(["兴趣变现", "自由职业", "内容创作", "创业验证"])
        }
        if corpus.contains("更多选择权") {
            return allowed(["技能提升", "收入提高", "资产积累", "职业竞争力"])
        }
        if corpus.contains("充满精力") {
            return allowed(["睡眠改善", "规律运动", "饮食调整", "压力管理"])
        }
        if corpus.contains("总是疲惫") {
            return allowed(["睡眠改善", "完成体检", "规律运动", "调整工作节奏"])
        }
        if corpus.contains("身体越来越好") {
            return allowed(["睡眠改善", "规律运动", "饮食调整", "定期检查"])
        }
        if corpus.contains("行动自如") || (corpus.contains("老了") && !corpus.contains("照顾")) {
            return allowed(["运动习惯", "肌肉力量", "慢病管理", "长期健康"])
        }
        if corpus.contains("远离疾病") {
            return allowed(["定期体检", "饮食调整", "规律运动", "稳定作息"])
        }
        if corpus.contains("更优秀") && corpus.contains("成为") {
            return allowed(["学习能力提升", "职业发展", "收入提高", "身体健康"])
        }
        if corpus.contains("突破自己") {
            return allowed(["能力突破", "收入突破", "身体突破", "关系突破"])
        }
        if corpus.contains("执行力") {
            return allowed(["按时开始", "完成任务", "长期坚持", "专注时间"])
        }
        if corpus.contains("行动派") {
            return allowed(["少想多做", "每天行动", "完成项目", "形成习惯"])
        }
        if corpus.contains("更自信") {
            return allowed(["外形改善", "能力提升", "收入提高", "表达训练"])
        }
        if corpus.contains("世界杯") {
            return allowed(["攒钱", "规划行程", "购买门票", "成行观赛"])
        }
        if corpus.contains("南极") {
            return allowed(["旅行预算", "安排时间", "规划行程", "出发成行"])
        }
        if corpus.contains("看遍") && corpus.contains("中国") {
            return allowed(["34省覆盖", "自驾旅行", "深度旅行", "旅居"])
        }
        if corpus.contains("演唱会") {
            return allowed(["购买门票", "安排时间", "规划行程", "完成体验"])
        }
        if corpus.contains("婚纱照") {
            return allowed(["确定对象", "筹备婚礼", "拍摄婚纱照", "制定结婚计划"])
        }
        if corpus.contains("属于自己的事业") {
            return allowed(["商业验证", "获得客户", "稳定收入", "建立团队"])
        }
        if corpus.contains("活得值得") {
            return allowed(["家庭幸福", "事业成就", "帮助别人", "创造作品"])
        }
        if corpus.contains("人生") && corpus.contains("有价值") {
            return allowed(["创造价值", "建立事业", "家庭责任", "社会贡献"])
        }
        if corpus.contains("被世界记住") {
            return allowed(["留下作品", "完成发明", "建立理论", "产生社会影响"])
        }
        if corpus.contains("留下点什么") {
            return allowed(["留下作品", "留下内容", "建立企业", "建立理论"])
        }
        if corpus.contains("白活") {
            return allowed(["实现梦想", "家庭幸福", "事业成就", "人生体验"])
        }
        // Case661-700 婚姻/家庭/健康/养老/边界
        if corpus.contains("要不要结婚") {
            return allowed(["订婚", "领证", "举办婚礼", "建立家庭"])
        }
        if corpus.contains("要不要生孩子") {
            return allowed(["经济条件", "养育责任", "伴侣共识", "个人意愿"])
        }
        if corpus.contains("好妈妈") {
            return allowed(["陪伴孩子", "情绪稳定", "教育方式", "家庭支持"])
        }
        if corpus.contains("好丈夫") {
            return allowed(["伴侣沟通", "家庭责任", "经济支持", "情绪稳定"])
        }
        if corpus.contains("伴侣") && corpus.contains("信任") {
            return allowed(["稳定沟通", "履行承诺", "透明表达", "减少冲突"])
        }
        if corpus.contains("患得患失") {
            return allowed(["关系安全感", "明确沟通", "减少猜测", "情绪稳定"])
        }
        if corpus.contains("学会独处") {
            return allowed(["独处安排", "兴趣培养", "情绪稳定", "生活节奏"])
        }
        if corpus.contains("一个人的生活") {
            return allowed(["独立居住", "兴趣生活", "财务独立", "社交边界"])
        }
        if corpus.contains("自己的节奏") {
            return allowed(["作息节奏", "工作节奏", "学习节奏", "社交节奏"])
        }
        if corpus.contains("催着走") {
            return allowed(["自主选择", "边界沟通", "节奏管理", "减少比较"])
        }
        if corpus.contains("前任") {
            return allowed(["断联", "保持边界", "复合评估", "情绪恢复"])
        }
        if corpus.contains("相信爱情") {
            return allowed(["情绪恢复", "关系认知", "重新社交", "建立安全感"])
        }
        if corpus.contains("感情") && corpus.contains("工作") {
            return allowed(["情绪恢复", "工作专注", "关系边界", "减少反复思考"])
        }
        if corpus.contains("感情里") && corpus.contains("卑微") {
            return allowed(["需求表达", "边界建立", "自我价值", "关系平等"])
        }
        if corpus.contains("双向奔赴") {
            return allowed(["认识对象", "关系筛选", "稳定投入", "明确关系"])
        }
        if corpus.contains("家里人支持") || (corpus.contains("家里") && corpus.contains("支持")) {
            return allowed(["说明计划", "展示进展", "减少冲突", "获得理解"])
        }
        if corpus.contains("被家里控制") {
            return allowed(["经济独立", "生活边界", "沟通规则", "独立决策"])
        }
        if corpus.contains("和父母") && corpus.contains("距离") {
            return allowed(["生活边界", "沟通频率", "经济边界", "情绪边界"])
        }
        if corpus.contains("父母尊重") || (corpus.contains("父母") && corpus.contains("选择")) {
            return allowed(["表达选择", "展示计划", "设定边界", "减少争吵"])
        }
        if corpus.contains("婆媳矛盾") || (corpus.contains("婆媳") && corpus.contains("缓和")) {
            return allowed(["伴侣协调", "边界沟通", "减少冲突", "相处规则"])
        }
        if corpus.contains("更好的教育") && corpus.contains("孩子") {
            return allowed(["学习资源", "习惯培养", "兴趣发展", "学校选择"])
        }
        if corpus.contains("让孩子自信") {
            return allowed(["鼓励反馈", "能力培养", "社交支持", "情绪稳定"])
        }
        if corpus.contains("少叛逆") {
            return allowed(["沟通方式", "规则边界", "亲子信任", "情绪管理"])
        }
        if corpus.contains("像朋友") && corpus.contains("孩子") {
            return allowed(["深度沟通", "尊重选择", "陪伴时间", "冲突减少"])
        }
        if corpus.contains("教育金") {
            return allowed(["教育金目标", "每月储蓄", "投资规划", "学费准备"])
        }
        if corpus.contains("不拖累孩子") {
            return allowed(["养老金", "医疗保障", "健康管理", "居住安排"])
        }
        if corpus.contains("规划养老") || (corpus.contains("提前") && corpus.contains("养老")) {
            return allowed(["养老金", "医疗保障", "居住地", "陪伴支持"])
        }
        if corpus.contains("买保险") {
            return allowed(["医疗险", "重疾险", "意外险", "养老保障"])
        }
        if corpus.contains("生病花钱") {
            return allowed(["医保", "商业保险", "医疗备用金", "体检预防"])
        }
        if corpus.contains("慢性病") {
            return allowed(["定期复查", "指标监测", "饮食运动", "遵医嘱"])
        }
        if corpus.contains("体检异常") {
            return allowed(["复查", "生活方式改善", "指标达标", "医生建议执行"])
        }
        if corpus.contains("害怕体检") {
            return allowed(["完成体检", "理解指标", "建立复查计划", "降低恐惧"])
        }
        if corpus.contains("牙齿") {
            return allowed(["补牙", "矫正", "洁牙", "口腔检查"])
        }
        if corpus.contains("改善视力") || corpus.contains("视力") {
            return allowed(["用眼习惯", "配镜检查", "眼科检查", "减少疲劳"])
        }
        if corpus.contains("看医生") {
            return allowed(["完成就诊", "降低恐惧", "问题梳理", "复查安排"])
        }
        if corpus.contains("顶梁柱") {
            return allowed(["稳定收入", "家庭责任", "照顾父母", "重大决策承担"])
        }
        if corpus.contains("家人过上好日子") || (corpus.contains("家人") && corpus.contains("好日子")) {
            return allowed(["家庭收入", "居住改善", "健康保障", "陪伴支持"])
        }
        if corpus.contains("家庭经济压力") {
            return allowed(["增加收入", "控制支出", "还债", "备用金"])
        }
        if corpus.contains("帮父母还债") || (corpus.contains("父母") && corpus.contains("还债")) {
            return allowed(["债务金额", "每月还款", "收入增加", "支出计划"])
        }
        if corpus.contains("给父母养老") {
            return allowed(["经济支持", "医疗安排", "陪伴频率", "居住安排"])
        }
        // Case701-760 财富/独立/执行/社交/形象/恋爱
        if corpus.contains("月光") {
            return allowed(["控制支出", "增加结余", "建立预算", "存下备用金"])
        }
        if corpus.contains("冲动消费") {
            return allowed(["减少冲动购买", "购买计划", "延迟消费", "月支出下降"])
        }
        if corpus.contains("管理好工资") || (corpus.contains("管理") && corpus.contains("工资")) {
            return allowed(["工资分配", "每月储蓄", "支出预算", "结余目标"])
        }
        if corpus.contains("学会理财") {
            return allowed(["记账", "预算", "储蓄", "低风险投资学习"])
        }
        if corpus.contains("留退路") {
            return allowed(["备用金", "可迁移技能", "副收入", "人脉支持"])
        }
        if corpus.contains("不靠任何人") {
            return allowed(["经济独立", "独立居住", "自我照顾", "稳定收入"])
        }
        if corpus.contains("自己做决定") {
            return allowed(["决策标准", "自主选择", "承担结果", "减少依赖"])
        }
        if corpus.contains("父母") && corpus.contains("依赖") {
            return allowed(["经济独立", "生活自理", "情绪独立", "决策独立"])
        }
        if corpus.contains("独立处理问题") {
            return allowed(["问题拆解", "自己做决定", "完成一次处理", "结果回顾"])
        }
        if corpus.contains("遇事不慌") {
            return allowed(["情绪暂停", "问题拆解", "应急方案", "稳定行动"])
        }
        if corpus.contains("逃避电话") || (corpus.contains("电话") && corpus.contains("逃避")) {
            return allowed(["接电话次数增加", "沟通准备", "减少回避", "完成必要沟通"])
        }
        if corpus.contains("谈工资") || (corpus.contains("老板") && corpus.contains("工资")) {
            return allowed(["准备谈薪依据", "提出加薪需求", "完成一次谈薪", "获得明确反馈"])
        }
        if corpus.contains("谈价格") || (corpus.contains("客户") && corpus.contains("价格")) {
            return allowed(["报价清晰", "价值表达", "完成一次报价", "成交价格提高"])
        }
        if corpus.contains("免费帮") {
            return allowed(["建立收费边界", "明确服务范围", "拒绝免费劳动", "获得付费合作"])
        }
        if corpus.contains("尊重我的时间") {
            return allowed(["明确时间边界", "减少被打断", "拒绝无效请求", "固定专注时间"])
        }
        if corpus.contains("被打扰") || corpus.contains("减少打扰") {
            return allowed(["屏蔽干扰", "设定沟通时间", "专注时间保护", "减少临时打断"])
        }
        if corpus.contains("一天安排") || corpus.contains("安排清楚") {
            return allowed(["工作节奏", "生活节奏", "休息节奏", "学习节奏"])
        }
        if corpus.contains("忙乱") {
            return allowed(["任务排序", "减少多任务", "每日重点", "提前安排"])
        }
        if corpus.contains("办事效率") {
            return allowed(["减少拖延", "优化流程", "缩短完成时间", "提高任务完成率"])
        }
        if corpus.contains("事情做完") {
            return allowed(["完成当前任务", "完成一个项目", "提高完成率", "减少半途而废"])
        }
        if corpus.contains("说话") && corpus.contains("条理") {
            return allowed(["结构化表达", "重点清楚", "逻辑顺序", "听众能听懂"])
        }
        if corpus.contains("写东西") {
            return allowed(["观点清楚", "结构清楚", "读者能理解", "完成文章"])
        }
        if corpus.contains("发朋友圈") {
            return allowed(["自然表达", "减少在意评价", "分享频率", "朋友圈内容"])
        }
        if corpus.contains("群里说话") {
            return allowed(["群内发言", "表达观点", "参与讨论", "社交恐惧下降"])
        }
        if corpus.contains("出丑") {
            return allowed(["出丑恐惧下降", "小范围尝试", "被评价后恢复", "自我接纳"])
        }
        if corpus.contains("笑话") && !corpus.contains("幽默") {
            return allowed(["评价恐惧下降", "自我标准建立", "尝试次数增加", "情绪恢复"])
        }
        if corpus.contains("自我攻击") {
            return allowed(["自我攻击减少", "自责记录", "转念练习", "情绪稳定"])
        }
        if corpus.contains("觉得自己没用") || corpus.contains("没用") && corpus.contains("自己") {
            return allowed(["能力证明", "完成小目标", "作品成果", "生活稳定"])
        }
        if corpus.contains("建立自尊") || corpus.contains("重新建立自尊") {
            return allowed(["完成承诺", "建立边界", "作品证明", "自我评价稳定"])
        }
        if corpus.contains("变得体面") || corpus.contains("体面") {
            return allowed(["穿搭形象", "居住整洁", "收入稳定", "行为得体"])
        }
        if corpus.contains("看起来更精神") || (corpus.contains("精神") && corpus.contains("看起来")) {
            return allowed(["睡眠改善", "体态改善", "穿搭清爽", "精力恢复"])
        }
        if corpus.contains("邋遢") {
            return allowed(["穿搭整理", "房间整洁", "个人卫生", "生活习惯"])
        }
        if corpus.contains("护肤") {
            return allowed(["每日护肤", "痘痘减少", "皮肤稳定", "作息饮食改善"])
        }
        if corpus.contains("学会化妆") || (corpus.contains("化妆") && !corpus.contains("整容")) {
            return allowed(["日常妆", "通勤妆", "重要场合妆", "化妆技巧"])
        }
        if corpus.contains("更会穿搭") || (corpus.contains("穿搭") && !corpus.contains("拍照")) {
            return allowed(["基础穿搭", "通勤穿搭", "约会穿搭", "衣橱整理"])
        }
        if corpus.contains("拍照") {
            return allowed(["表情管理", "姿势改善", "穿搭优化", "拍照技巧"])
        }
        if corpus.contains("气场") {
            return allowed(["体态改善", "表达训练", "穿搭优化", "自信行为"])
        }
        if corpus.contains("猥琐") {
            return allowed(["穿搭清爽", "边界感", "表达自然", "个人卫生"])
        }
        if corpus.contains("亲和力") {
            return allowed(["表情自然", "说话温和", "主动回应", "社交互动"])
        }
        if corpus.contains("愿意接近") {
            return allowed(["外在清爽", "表达友好", "情绪稳定", "共同话题"])
        }
        if corpus.contains("冷场") {
            return allowed(["准备话题", "接话能力", "互动频率", "自然结束对话"])
        }
        if corpus.contains("幽默感") || corpus.contains("幽默") {
            return allowed(["轻松表达", "适度玩笑", "观察反馈", "减少尴尬"])
        }
        if corpus.contains("说错话") {
            return allowed(["表达前暂停", "场合判断", "说话回顾", "减少冲突"])
        }
        if corpus.contains("人情世故") {
            return allowed(["场合判断", "礼貌回应", "关系维护", "边界分寸"])
        }
        if corpus.contains("情商") {
            return allowed(["理解他人", "表达自己", "情绪管理", "关系处理"])
        }
        if corpus.contains("直男") {
            return allowed(["倾听", "共情表达", "边界感", "约会沟通"])
        }
        if corpus.contains("女生聊天") || (corpus.contains("女生") && corpus.contains("聊天")) {
            return allowed(["开启话题", "接话", "表达兴趣", "约会推进"])
        }
        if corpus.contains("约喜欢的人") || (corpus.contains("约") && corpus.contains("喜欢")) {
            return allowed(["邀约表达", "约会安排", "对方反馈", "关系推进"])
        }
        if corpus.contains("表白") {
            return allowed(["表达心意", "选择时机", "接受回应", "明确关系"])
        }
        if corpus.contains("怎么相亲") || (corpus.contains("相亲") && corpus.contains("怎么")) {
            return allowed(["相亲准备", "自我介绍", "沟通了解", "关系筛选"])
        }
        if corpus.contains("相亲成功") {
            return allowed(["认识对象", "约会推进", "互相满意", "确定关系"])
        }
        if corpus.contains("相亲") && corpus.contains("尴尬") {
            return allowed(["聊天话题", "自我介绍", "放松表达", "了解对方"])
        }
        if corpus.contains("烂桃花") {
            return allowed(["识别不稳定关系", "边界判断", "价值观匹配", "行为观察"])
        }
        if corpus.contains("爱错人") {
            return allowed(["择偶标准", "行为观察", "边界感", "关系筛选"])
        }
        if corpus.contains("靠谱对象") || (corpus.contains("靠谱") && corpus.contains("对象")) {
            return allowed(["择偶标准", "认识渠道", "稳定相处", "价值观匹配"])
        }
        if corpus.contains("恋爱") && corpus.contains("学习") {
            return allowed(["时间边界", "情绪边界", "学习优先级", "沟通规则"])
        }
        if corpus.contains("恋爱") && corpus.contains("工作") {
            return allowed(["情绪稳定", "工作边界", "沟通时间", "专注恢复"])
        }
        if corpus.contains("保持自己") || (corpus.contains("关系里") && corpus.contains("自己")) {
            return allowed(["自我边界", "独立时间", "需求表达", "不讨好"])
        }
        // Case761-820 情绪/恋爱/学习/考试/职业/事业/家庭/居住
        if corpus.contains("和自己和解") || corpus.contains("和解") && corpus.contains("自己") {
            return allowed(["接纳过去", "减少自责", "重建自我评价", "回到现实行动"])
        }
        if corpus.contains("和过去和解") || (corpus.contains("过去") && corpus.contains("和解")) {
            return allowed(["痛苦回顾", "接纳现实", "注意力回到当下", "新目标"])
        }
        if corpus.contains("讨厌自己") {
            return allowed(["自我攻击减少", "完成小目标", "建立自我肯定", "情绪稳定"])
        }
        if corpus.contains("羞耻") {
            return allowed(["羞耻触发减少", "自我接纳", "停止自我攻击", "重新行动"])
        }
        if corpus.contains("丢脸") || corpus.contains("反复想") {
            return allowed(["反刍减少", "注意力转移", "睡前稳定", "情绪恢复"])
        }
        if corpus.contains("过去的阴影") || (corpus.contains("阴影") && corpus.contains("过去")) {
            return allowed(["减少回想", "建立新生活", "情绪恢复", "关系边界"])
        }
        if corpus.contains("被抛弃") {
            return allowed(["关系安全感", "明确沟通", "自我稳定", "关系边界"])
        }
        if corpus.contains("容易上头") {
            return allowed(["情绪暂停", "观察对方行为", "放慢关系节奏", "保持自我"])
        }
        if corpus.contains("了解一个人") || corpus.contains("慢慢了解") {
            return allowed(["稳定聊天", "线下见面", "价值观了解", "关系观察"])
        }
        if corpus.contains("恋爱脑") {
            return allowed(["保持生活节奏", "关系边界", "判断对方投入", "自我价值稳定"])
        }
        if corpus.contains("更坦诚") || (corpus.contains("亲密关系") && corpus.contains("坦诚")) {
            return allowed(["表达感受", "表达需求", "讨论边界", "共同解决问题"])
        }
        if corpus.contains("冷战") {
            return allowed(["冲突后沟通", "情绪暂停", "主动表达", "修复关系"])
        }
        if corpus.contains("学会道歉") {
            return allowed(["承认影响", "表达歉意", "修复行动", "避免重复"])
        }
        if corpus.contains("学会原谅") {
            return allowed(["评估伤害", "设定边界", "情绪放下", "关系选择"])
        }
        if corpus.contains("反复拉扯") || (corpus.contains("拉扯") && corpus.contains("关系")) {
            return allowed(["明确关系", "停止暧昧", "建立边界", "做出选择"])
        }
        if corpus.contains("内耗") && corpus.contains("暧昧") {
            return allowed(["明确关系", "减少联系", "情绪止损", "重新筛选"])
        }
        if corpus.contains("坚持学习") || (corpus.contains("坚持") && corpus.contains("学习") && !corpus.contains("方法")) {
            return allowed(["学习时长", "完成课程", "连续坚持", "输出笔记"])
        }
        if corpus.contains("学习方法") || (corpus.contains("学习") && corpus.contains("方法")) {
            return allowed(["听课", "刷题", "输出笔记", "项目实践"])
        }
        if corpus.contains("学了就忘") {
            return allowed(["复习机制", "输出练习", "间隔复习", "应用知识"])
        }
        if corpus.contains("理解能力") {
            return allowed(["拆解概念", "复述内容", "做题应用", "教别人"])
        }
        if corpus.contains("记忆力") {
            return allowed(["间隔复习", "睡眠改善", "记忆方法", "输出检测"])
        }
        if corpus.contains("注意力") && corpus.contains("收回来") {
            return allowed(["减少刷手机", "减少内耗", "专注任务", "回到现实行动"])
        }
        if corpus.contains("注意力") {
            return allowed(["专注时长", "减少干扰", "专注环境", "任务拆小"])
        }
        if corpus.contains("不粗心") || (corpus.contains("考试") && corpus.contains("粗心")) {
            return allowed(["检查流程", "错题归因", "审题训练", "正确率提高"])
        }
        if corpus.contains("做题速度") {
            return allowed(["限时训练", "题型熟练", "正确率稳定", "答题节奏"])
        }
        if corpus.contains("不怕考试") {
            return allowed(["模考适应", "考前焦虑下降", "稳定发挥", "复习确定感"])
        }
        if corpus.contains("课堂表现") {
            return allowed(["主动回答", "课堂参与", "作业质量", "老师反馈"])
        }
        if corpus.contains("老师认可") {
            return allowed(["作业质量", "课堂表现", "项目成果", "推荐机会"])
        }
        if corpus.contains("不挂科") || corpus.contains("挂科") {
            return allowed(["及格", "补弱科", "完成复习", "通过考试"])
        }
        if corpus.contains("高绩点") || corpus.contains("绩点") {
            return allowed(["GPA目标", "单科成绩", "排名提升", "奖学金机会"])
        }
        if corpus.contains("学生会") {
            return allowed(["面试通过", "部门选择", "活动参与", "能力锻炼"])
        }
        if corpus.contains("班干部") {
            return allowed(["竞选成功", "服务同学", "组织活动", "老师认可"])
        }
        if corpus.contains("大学不虚度") {
            return allowed(["学业", "技能", "社交", "实习"])
        }
        if corpus.contains("找到实习") || (corpus.contains("实习") && corpus.contains("找到")) {
            return allowed(["获得实习面试", "获得实习Offer", "进入目标公司", "完成实习"])
        }
        if corpus.contains("实习转正") {
            return allowed(["实习表现", "转正机会", "主管反馈", "转正成功"])
        }
        if corpus.contains("第一份工作") {
            return allowed(["行业选择", "岗位选择", "城市选择", "成长空间"])
        }
        if corpus.contains("换工作") && corpus.contains("频繁") {
            return allowed(["明确职业方向", "评估岗位匹配", "稳定工作", "减少跳槽"])
        }
        if corpus.contains("成长性") && corpus.contains("行业") {
            return allowed(["行业趋势", "岗位成长", "收入空间", "能力匹配"])
        }
        if corpus.contains("低价值工作") {
            return allowed(["提升技能", "转岗", "跳槽", "进入核心岗位"])
        }
        if corpus.contains("简历") && corpus.contains("亮点") {
            return allowed(["项目经历", "作品集", "实习经历", "数据成果"])
        }
        if corpus.contains("客户信任") {
            return allowed(["稳定交付", "案例证明", "沟通透明", "客户反馈"])
        }
        if corpus.contains("销售能力") {
            return allowed(["开发客户", "需求沟通", "成交转化", "复购维护"])
        }
        if corpus.contains("推销") {
            return allowed(["开口次数", "被拒绝恢复", "价值表达", "成交练习"])
        }
        if corpus.contains("卖东西") {
            return allowed(["产品价值表达", "报价练习", "客户需求确认", "成交反馈"])
        }
        if corpus.contains("愿意复购") || (corpus.contains("客户") && corpus.contains("复购")) {
            return allowed(["交付满意", "售后跟进", "复购机制", "产品质量"])
        }
        if corpus.contains("服务质量") {
            return allowed(["服务稳定", "客户满意", "反馈机制", "标准化服务"])
        }
        if corpus.contains("口碑") {
            return allowed(["客户好评", "转介绍", "案例展示", "稳定交付"])
        }
        if corpus.contains("熟人介绍") {
            return allowed(["陌生客户", "公域引流", "私域转化", "渠道建设"])
        }
        if corpus.contains("稳定客源") || corpus.contains("客源") {
            return allowed(["线上渠道", "线下渠道", "老客户复购", "转介绍"])
        }
        if corpus.contains("小店") || (corpus.contains("开") && corpus.contains("店")) {
            return allowed(["第一个顾客", "月收入覆盖生活费", "稳定客流", "盈利"])
        }
        if corpus.contains("摆摊") {
            return allowed(["首日营业", "日营业额", "利润", "稳定营业"])
        }
        if corpus.contains("做电商") || (corpus.contains("电商") && !corpus.contains("产品")) {
            return allowed(["第一单", "稳定成交", "商品验证", "月销售额"])
        }
        if corpus.contains("直播带货") || (corpus.contains("直播") && corpus.contains("带货")) {
            return allowed(["直播开播", "第一单成交", "带货收入", "迭代优化"])
        }
        if corpus.contains("老人") && corpus.contains("照顾") {
            return allowed(["家庭分工", "护理安排", "医疗支持", "陪伴频率"])
        }
        if corpus.contains("老人") && corpus.contains("医院") {
            return allowed(["医院选择", "挂号就诊", "检查治疗", "复诊安排"])
        }
        if corpus.contains("遗产") {
            return allowed(["财产梳理", "家庭沟通", "法律咨询", "分配方案"])
        }
        if corpus.contains("立遗嘱") {
            return allowed(["财产梳理", "继承安排", "法律咨询", "遗嘱文件"])
        }
        if corpus.contains("亲戚") && corpus.contains("借钱") {
            return allowed(["借款边界", "还款约定", "拒绝表达", "家庭沟通"])
        }
        if corpus.contains("道德绑架") {
            return allowed(["边界表达", "减少被迫答应", "家庭沟通", "情绪稳定"])
        }
        if corpus.contains("邻居") && corpus.contains("噪音") {
            return allowed(["沟通协商", "物业介入", "记录证据", "居住改善"])
        }
        if corpus.contains("租房纠纷") {
            return allowed(["合同核对", "沟通房东", "保留证据", "解决纠纷"])
        }
        if corpus.contains("房东") && (corpus.contains("坑") || corpus.contains("不被")) {
            return allowed(["合同检查", "押金安全", "房屋检查", "租金透明"])
        }
        if corpus.contains("室友") || corpus.contains("靠谱室友") {
            return allowed(["生活习惯匹配", "租金分担", "沟通规则", "居住边界"])
        }
        // Case821-880 留学/移居/生活/财富/恋爱/家庭/情绪
        if corpus.contains("出国留学") || (corpus.contains("出国") && corpus.contains("留学")) {
            return allowed(["目标国家", "目标学校", "语言成绩", "申请材料"])
        }
        if corpus.contains("奖学金") && corpus.contains("出国") {
            return allowed(["留学奖学金", "申请材料", "语言成绩", "学校录取"])
        }
        if corpus.contains("国外工作") || (corpus.contains("国外") && corpus.contains("工作")) {
            return allowed(["目标国家", "工作签证", "目标岗位", "语言能力"])
        }
        if corpus.contains("移民") && !corpus.contains("留学") {
            return allowed(["工作移民", "留学移民", "投资移民", "家庭团聚"])
        }
        if corpus.contains("绿卡") {
            return allowed(["目标国家绿卡", "签证路径", "工作/学习条件", "申请材料"])
        }
        if corpus.contains("换国籍") {
            return allowed(["目标国家", "居住年限", "申请条件", "语言要求"])
        }
        if corpus.contains("学一门外语") || (corpus.contains("外语") && corpus.contains("学")) {
            return allowed(["英语", "日语", "韩语", "法语/其他语言"])
        }
        if corpus.contains("学日语") {
            return allowed(["日语N5", "日语N3", "日语N2", "日语交流"])
        }
        if corpus.contains("日本留学") {
            return allowed(["语言学校", "本科/研究生申请", "留学费用", "签证材料"])
        }
        if corpus.contains("考n2") || (corpus.contains("n2") && corpus.contains("考")) {
            return allowed(["日语N2通过"])
        }
        if corpus.contains("生活有秩序") || corpus.contains("有秩序") {
            return allowed(["作息秩序", "房间秩序", "财务秩序", "任务秩序"])
        }
        if corpus.contains("不那么慌") || (corpus.contains("每天") && corpus.contains("慌")) {
            return allowed(["任务排序", "提前准备", "减少拖延", "情绪稳定"])
        }
        if corpus.contains("不赖床") || (corpus.contains("早上") && corpus.contains("赖床")) {
            return allowed(["固定起床", "睡前准备", "连续记录", "连续达标"])
        }
        if corpus.contains("报复性熬夜") {
            return allowed(["睡前手机控制", "白天压力管理", "固定睡觉时间", "替代放松"])
        }
        if corpus.contains("周一") && corpus.contains("崩溃") {
            return allowed(["周日晚准备", "周一任务减压", "工作节奏调整", "情绪恢复"])
        }
        if corpus.contains("不迟到") && corpus.contains("上班") {
            return allowed(["提前出门", "固定起床", "通勤预留", "连续准时"])
        }
        if corpus.contains("忘事情") || corpus.contains("不再忘") {
            return allowed(["待办记录", "提醒系统", "固定检查", "遗漏减少"])
        }
        if corpus.contains("家务") {
            return allowed(["家务分工", "固定时间", "家人分工", "房间整洁"])
        }
        if corpus.contains("大扫除") {
            return allowed(["每周完成一次大扫除"])
        }
        if corpus.contains("健康食物") || corpus.contains("冰箱里") {
            return allowed(["每周采购", "健康食材清单", "做饭安排", "少外卖"])
        }
        if corpus.contains("月底就没钱") || corpus.contains("一到月底") {
            return allowed(["预算控制", "月结余", "消费记录", "备用金"])
        }
        if corpus.contains("学会记账") || (corpus.contains("记账") && corpus.contains("学会")) {
            return allowed(["每日记账", "分类支出", "月度回顾", "支出下降"])
        }
        if corpus.contains("固定存钱") || (corpus.contains("每月") && corpus.contains("存钱")) {
            return allowed(["每月存500", "每月存1000", "每月存3000", "自定义金额"])
        }
        if corpus.contains("花呗") {
            return allowed(["花呗消费减少", "按时还款", "关闭分期", "现金消费"])
        }
        if corpus.contains("分期买") || (corpus.contains("分期") && corpus.contains("东西")) {
            return allowed(["分期次数减少", "延迟消费", "全款消费", "月支出控制"])
        }
        if corpus.contains("攒钱") && corpus.contains("旅行") {
            return allowed(["旅行预算", "每月储蓄", "目的地", "出发时间"])
        }
        if corpus.contains("买") && corpus.contains("电脑") {
            return allowed(["电脑预算", "每月储蓄", "购买时间", "用途匹配"])
        }
        if corpus.contains("换") && corpus.contains("手机") {
            return allowed(["手机预算", "储蓄计划", "旧机处理", "购买时间"])
        }
        if corpus.contains("朋友") && (corpus.contains("借钱") || corpus.contains("不再向")) {
            return allowed(["建立备用金", "控制支出", "增加收入", "还清借款"])
        }
        if corpus.contains("欠朋友") || (corpus.contains("朋友") && corpus.contains("还")) {
            return allowed(["债务金额", "每月还款", "沟通还款计划", "完成还清"])
        }
        if corpus.contains("靠谱") && corpus.contains("对象") {
            return allowed(["稳定沟通", "兑现承诺", "财务稳定", "情绪稳定"])
        }
        if corpus.contains("对象") && corpus.contains("安全感") {
            return allowed(["稳定联系", "明确关系", "兑现承诺", "透明沟通"])
        }
        if corpus.contains("小事吵架") || (corpus.contains("吵架") && corpus.contains("小事")) {
            return allowed(["冲突暂停", "沟通规则", "情绪管理", "争吵次数减少"])
        }
        if corpus.contains("表达爱") {
            return allowed(["语言表达", "行动表达", "陪伴时间", "重要日子准备"])
        }
        if corpus.contains("纪念日") {
            return allowed(["纪念日提醒", "礼物准备", "约会安排", "表达心意"])
        }
        if corpus.contains("约会安排好") || (corpus.contains("约会") && corpus.contains("安排")) {
            return allowed(["时间地点", "预算", "活动安排", "对方感受"])
        }
        if corpus.contains("总是我主动") || (corpus.contains("主动") && corpus.contains("恋爱")) {
            return allowed(["观察对方投入", "表达需求", "降低单方付出", "明确关系"])
        }
        if corpus.contains("值不值得") && corpus.contains("关系") {
            return allowed(["关系投入", "价值观匹配", "冲突解决", "未来规划"])
        }
        if corpus.contains("家庭") && (corpus.contains("少吵架") || corpus.contains("吵架")) {
            return allowed(["减少争吵", "增加沟通", "增加陪伴", "获得理解"])
        }
        if corpus.contains("数据分析") && corpus.contains("报告") {
            return allowed(["明确分析主题", "完成数据收集", "形成分析结论", "输出可用报告"])
        }
        if corpus.contains("分辨") && corpus.contains("烂桃花") {
            return allowed(["识别不稳定关系", "边界判断", "价值观匹配", "行为观察"])
        }
        if corpus.contains("失恋") {
            return allowed(["减少联系", "情绪恢复", "生活重建", "新目标"])
        }
        if corpus.contains("亲戚") && corpus.contains("底气") {
            return allowed(["收入稳定", "生活独立", "事业进展", "情绪边界"])
        }
        if corpus.contains("催婚") {
            return allowed(["沟通边界", "情绪边界", "家庭沟通", "减少冲突"])
        }
        if corpus.contains("亲戚比较") {
            return allowed(["自我标准", "回应边界", "减少比较影响", "情绪稳定"])
        }
        if corpus.contains("兄弟姐妹") && corpus.contains("关系") {
            return allowed(["增加沟通", "减少争执", "共同处理家庭事务", "情感连接"])
        }
        if corpus.contains("兄弟姐妹") && corpus.contains("财产") {
            return allowed(["财产梳理", "家庭会议", "规则协商", "法律咨询"])
        }
        if corpus.contains("钱") && corpus.contains("家人") && corpus.contains("吵架") {
            return allowed(["财务边界", "支出沟通", "借钱规则", "减少冲突"])
        }
        if corpus.contains("父母") && (corpus.contains("催") || corpus.contains("别总")) {
            return allowed(["沟通频率", "沟通方式", "展示计划", "情绪边界"])
        }
        if corpus.contains("干涉") && corpus.contains("感情") {
            return allowed(["关系边界", "伴侣沟通", "父母沟通", "自主选择"])
        }
        if corpus.contains("干涉") && corpus.contains("工作") {
            return allowed(["职业计划", "沟通边界", "展示进展", "自主决策"])
        }
        if corpus.contains("养活自己") || (corpus.contains("家人") && corpus.contains("相信")) {
            return allowed(["稳定收入", "支出记录", "工作计划", "独立生活"])
        }
        if corpus.contains("童年影响") || (corpus.contains("童年") && corpus.contains("影响")) {
            return allowed(["触发点识别", "情绪恢复", "关系边界", "新生活行动"])
        }
        if corpus.contains("坏脾气") {
            return allowed(["发火次数减少", "情绪暂停", "沟通训练", "冲突回顾"])
        }
        if corpus.contains("少抱怨") || corpus.contains("抱怨") {
            return allowed(["抱怨次数减少", "问题转行动", "感恩记录", "情绪回顾"])
        }
        if corpus.contains("负能量") {
            return allowed(["负面表达减少", "替代表达", "情绪记录", "关系反馈改善"])
        }
        if corpus.contains("变得积极") || (corpus.contains("积极") && corpus.contains("自己")) {
            return allowed(["行动增加", "正向记录", "关系支持", "身体状态改善"])
        }
        if corpus.contains("熬夜") && corpus.contains("愧疚") {
            return allowed(["熬夜减少", "停止自责", "重新恢复作息", "替代放松"])
        }
        if corpus.contains("计划就崩溃") || (corpus.contains("没完成") && corpus.contains("崩溃")) {
            return allowed(["降低计划强度", "停止自我攻击", "完成最低标准", "情绪稳定"])
        }
        if corpus.contains("不完美") && corpus.contains("接受") {
            return allowed(["自我接纳", "完成小目标", "减少苛责", "稳定行动"])
        }
        if corpus.contains("追求完美") {
            return allowed(["完成比完美重要", "设定合格标准", "减少反复修改", "按时交付"])
        }
        if corpus.contains("允许自己休息") || (corpus.contains("休息") && corpus.contains("允许")) {
            return allowed(["安排休息时间", "减少休息愧疚", "恢复精力", "工作休息平衡"])
        }
        // Case881-940 家庭/恋爱/婚姻/事业/职业/情绪
        if corpus.contains("接到身边") || (corpus.contains("父母") && corpus.contains("接到")) {
            return allowed(["居住空间", "经济能力", "照顾安排", "家庭沟通"])
        }
        if corpus.contains("陪父母") && corpus.contains("旅游") {
            return allowed(["目的地", "预算", "行程规划", "父母身体情况"])
        }
        if corpus.contains("给父母过生日") || (corpus.contains("父母") && corpus.contains("生日")) {
            return allowed(["礼物", "陪伴", "聚餐", "表达感谢"])
        }
        if corpus.contains("父母") && corpus.contains("冷战") {
            return allowed(["主动沟通", "冲突暂停", "表达感受", "修复关系"])
        }
        if corpus.contains("父母") && corpus.contains("少操心") {
            return allowed(["收入稳定", "作息稳定", "计划清楚", "身体健康"])
        }
        if corpus.contains("异地恋") && !corpus.contains("结束") {
            return allowed(["沟通频率", "见面计划", "信任建设", "未来规划"])
        }
        if corpus.contains("结束异地") || (corpus.contains("异地恋") && corpus.contains("结束")) {
            return allowed(["同城计划", "换城市", "工作协调", "关系规划"])
        }
        if corpus.contains("感情更稳定") || (corpus.contains("感情") && corpus.contains("稳定")) {
            return allowed(["稳定沟通", "减少争吵", "明确未来", "增加陪伴"])
        }
        if corpus.contains("单恋") {
            return allowed(["减少幻想", "明确关系", "情绪恢复", "重新生活"])
        }
        if corpus.contains("上瘾") && corpus.contains("一个人") {
            return allowed(["减少联系", "注意力转移", "情绪稳定", "新生活重建"])
        }
        if corpus.contains("亲密关系") && corpus.contains("质量") {
            return allowed(["深度沟通", "信任提升", "冲突解决", "共同计划"])
        }
        if corpus.contains("准备婚礼") || (corpus.contains("婚礼") && !corpus.contains("预算")) {
            return allowed(["婚礼预算", "场地", "宾客", "行程规划"])
        }
        if corpus.contains("婚礼") && corpus.contains("预算") {
            return allowed(["预算上限", "项目优先级", "支出控制", "优先级"])
        }
        if corpus.contains("统一金钱观") || (corpus.contains("伴侣") && corpus.contains("金钱")) {
            return allowed(["消费观", "储蓄计划", "共同账户", "财务边界"])
        }
        if corpus.contains("婚后") && corpus.contains("钱") {
            return allowed(["共同预算", "支出规则", "财务透明", "冲突沟通"])
        }
        if corpus.contains("害怕结婚") {
            return allowed(["婚姻风险评估", "伴侣沟通", "经济准备", "安全感"])
        }
        if corpus.contains("适不适合单身") || (corpus.contains("单身") && corpus.contains("适合")) {
            return allowed(["独处能力", "亲密需求", "生活满意度", "长期规划"])
        }
        if corpus.contains("重新开始") && corpus.contains("关系") {
            return allowed(["情绪恢复", "认识新人", "关系筛选", "稳定相处"])
        }
        if corpus.contains("控制欲") || (corpus.contains("恋爱") && corpus.contains("控制欲")) {
            return allowed(["安全感", "信任练习", "边界意识", "情绪暂停"])
        }
        if corpus.contains("副业方向") || (corpus.contains("副业") && corpus.contains("方向")) {
            return allowed(["技能接单", "内容变现", "电商", "咨询服务"])
        }
        if corpus.contains("下班后赚钱") || (corpus.contains("下班") && corpus.contains("赚钱")) {
            return allowed(["接单", "内容收入", "兼职", "小生意"])
        }
        if corpus.contains("周末摆摊") {
            return allowed(["商品验证", "地点验证", "日营业额", "利润"])
        }
        if corpus.contains("手艺") && corpus.contains("赚") {
            return allowed(["手艺作品", "定价", "第一单", "稳定接单"])
        }
        if corpus.contains("兴趣变成收入") || (corpus.contains("兴趣") && corpus.contains("收入")) {
            return allowed(["付费服务", "作品销售", "内容变现", "课程/咨询"])
        }
        if corpus.contains("卖") && corpus.contains("作品") {
            return allowed(["作品定价", "销售渠道", "第一单", "客户反馈"])
        }
        if corpus.contains("手工店") {
            return allowed(["产品款式", "店铺渠道", "第一单", "稳定销量"])
        }
        if corpus.contains("开咖啡店") || (corpus.contains("咖啡") && corpus.contains("店")) {
            return allowed(["选址", "预算", "日客流", "盈利"])
        }
        if corpus.contains("开花店") || (corpus.contains("花店") && !corpus.contains("咖啡")) {
            return allowed(["选址", "供应链", "第一个顾客", "稳定营业额"])
        }
        if corpus.contains("开网店") || (corpus.contains("网店") && !corpus.contains("线下")) {
            return allowed(["第一单", "月销售额", "商品验证", "稳定成交"])
        }
        if corpus.contains("自由职业") {
            return allowed(["技能接单", "内容创作", "咨询服务", "远程工作"])
        }
        if corpus.contains("辞职") && corpus.contains("自由职业") {
            return allowed(["备用金", "客户验证", "收入稳定", "辞职时机"])
        }
        if corpus.contains("做咨询师") || (corpus.contains("咨询师") && !corpus.contains("心理")) {
            return allowed(["咨询方向", "资质能力", "第一个客户", "交付反馈"])
        }
        if corpus.contains("家教赚钱") || (corpus.contains("家教") && corpus.contains("赚")) {
            return allowed(["科目定位", "第一个学生", "课时费", "稳定排课"])
        }
        if corpus.contains("陪跑监督") {
            return allowed(["服务方向", "第一个客户", "收费标准", "交付标准"])
        }
        if corpus.contains("成为健身教练") {
            return allowed([
                "获得相关资格或认证",
                "具备训练指导能力",
                "获得实际带练经验",
                "获得健身房岗位或稳定客户",
            ])
        }
        if corpus.contains("成为心理咨询师") {
            return allowed(["专业学习", "资质路径", "实习督导", "职业发展"])
        }
        if corpus.contains("成为老师") {
            return allowed(["教师资格证", "教师编", "学校应聘", "教学能力"])
        }
        if corpus.contains("成为医生") {
            return allowed(["医学学习", "执业资格", "规培", "医院岗位"])
        }
        if corpus.contains("成为律师") {
            return allowed(["法考", "实习", "律所入职", "案件能力"])
        }
        if corpus.contains("信息焦虑") {
            return allowed(["减少刷资讯", "固定信息源", "信息筛选", "行动优先"])
        }
        if (corpus.contains("不再刷") || corpus.contains("停不下来")) && corpus.contains("短视频") {
            return allowed(["屏幕时间下降", "替代行动", "睡前不刷", "工作时不刷"])
        }
        if corpus.contains("负面新闻") {
            return allowed(["限制新闻时间", "固定信息源", "情绪稳定", "关注现实行动"])
        }
        if corpus.contains("网购时间") || (corpus.contains("网购") && corpus.contains("减少")) {
            return allowed(["网购时长减少", "购买计划", "延迟下单", "支出下降"])
        }
        if corpus.contains("刷朋友圈") || (corpus.contains("朋友圈") && corpus.contains("少")) {
            return allowed(["刷朋友圈次数下降", "减少比较", "固定查看时间", "注意力回收"])
        }
        if corpus.contains("朋友圈") && corpus.contains("心情") {
            return allowed(["比较减少", "屏蔽触发源", "自我标准", "情绪恢复"])
        }
        if corpus.contains("攀比") {
            return allowed(["比较次数减少", "自我目标", "记录个人进度", "情绪稳定"])
        }
        if corpus.contains("嫉妒朋友") || (corpus.contains("嫉妒") && corpus.contains("朋友")) {
            return allowed(["嫉妒触发记录", "自我目标", "关系修复", "情绪稳定"])
        }
        if corpus.contains("朋友的成功") || (corpus.contains("朋友") && corpus.contains("成功") && corpus.contains("开心")) {
            return allowed(["比较减少", "真诚祝福", "自我目标", "关系稳定"])
        }
        if corpus.contains("假想敌") {
            return allowed(["威胁感下降", "合作意识", "自我进度", "情绪稳定"])
        }
        if corpus.contains("不安全感") && corpus.contains("亲密") {
            return allowed(["触发点识别", "明确沟通", "自我安抚", "关系边界"])
        }
        if corpus.contains("查对象") || (corpus.contains("查") && corpus.contains("手机") && corpus.contains("对象")) {
            return allowed(["信任建设", "不安全感处理", "沟通规则", "边界尊重"])
        }
        if corpus.contains("试探对方") || (corpus.contains("试探") && corpus.contains("对方")) {
            return allowed(["直接表达需求", "减少试探", "明确关系", "情绪稳定"])
        }
        if corpus.contains("关系更坦诚") || (corpus.contains("关系") && corpus.contains("坦诚")) {
            return allowed(["真实表达", "信息透明", "冲突沟通", "信任提升"])
        }
        if corpus.contains("占有欲") {
            return allowed(["安全感", "信任练习", "独立生活", "边界意识"])
        }
        if corpus.contains("信任别人") && corpus.contains("学会") {
            return allowed(["小范围信任", "边界保护", "观察行为", "关系稳定"])
        }
        if corpus.contains("怀疑别人") {
            return allowed(["怀疑触发减少", "证据判断", "沟通确认", "情绪稳定"])
        }
        if corpus.contains("防备心") {
            return allowed(["安全关系", "小范围开放", "边界感", "情绪放松"])
        }
        if corpus.contains("害怕亲密") {
            return allowed(["亲密恐惧下降", "关系节奏", "情绪安全", "表达需求"])
        }
        if corpus.contains("依赖别人") && corpus.contains("学会") {
            return allowed(["适度求助", "选择可信对象", "表达需要", "保持边界"])
        }
        // Case941-1000 方向级/结果级
        if corpus.contains("换一个") && corpus.contains("城市") {
            return allowed(["职业机会型城市", "生活成本更低城市", "离家人更近城市", "更适合长期定居城市"])
        }
        if corpus.contains("痛苦") && corpus.contains("关系") {
            return allowed(["结束关系", "减少联系", "建立边界", "关系修复后再决定"])
        }
        if corpus.contains("别人评价") || corpus.contains("靠别人评价") {
            return allowed(["建立自我标准", "完成个人目标", "减少比较", "稳定自我评价"])
        }
        if corpus.contains("说到做到") {
            return allowed(["提高承诺完成率", "减少拖延", "稳定习惯", "完成一个长期目标"])
        }
        if corpus.contains("混乱") && corpus.contains("生活") {
            return allowed(["作息稳定", "财务稳定", "居住整洁", "任务有序"])
        }
        if corpus.contains("伴侣") && (corpus.contains("适合") || corpus.contains("找到")) {
            return allowed(["明确择偶标准", "进入稳定恋爱", "找到长期伴侣", "判断婚姻适配"])
        }
        if corpus.contains("更有价值") {
            return allowed(["作品价值", "职业价值", "家庭价值", "社会贡献"])
        }
        if corpus.contains("被动等待") {
            return allowed(["主动做选择", "主动推进目标", "主动建立关系", "主动争取机会"])
        }
        if corpus.contains("家人") && corpus.contains("依靠") {
            return allowed(["稳定收入", "照顾家人", "处理家庭事务", "情绪稳定"])
        }
        if corpus.contains("稳定的日常") || (corpus.contains("稳定") && corpus.contains("日常")) {
            return allowed(["稳定作息", "稳定工作", "稳定关系", "稳定健康习惯"])
        }
        if corpus.contains("内耗") && corpus.contains("生活") {
            return allowed(["减少纠结", "减少自责", "减少比较", "稳定行动"])
        }
        if corpus.contains("重新整理") && corpus.contains("生活") {
            return allowed(["居住整理", "财务整理", "时间整理", "关系整理"])
        }
        if corpus.contains("影响") && corpus.contains("决定") {
            return allowed(["自主决策", "建立判断标准", "减少外界干扰", "承担选择结果"])
        }
        if corpus.contains("安心") && corpus.contains("生活") {
            return allowed(["财务安全", "居住安全", "关系安全", "健康安全"])
        }
        if corpus.contains("过去") && corpus.contains("困") {
            return allowed(["减少反复回想", "建立新目标", "关系止损", "情绪恢复"])
        }
        if corpus.contains("确定感") {
            return allowed(["职业确定", "收入确定", "关系确定", "健康稳定"])
        }
        if corpus.contains("低谷") {
            return allowed(["恢复作息", "恢复工作学习", "恢复社交", "恢复目标推进"])
        }
        if corpus.contains("后悔") {
            return allowed(["做选择前评估", "做选择后回顾", "减少反复懊悔", "建立决策规则"])
        }
        if corpus.contains("人生节奏") || (corpus.contains("节奏") && corpus.contains("人生")) {
            return allowed(["工作节奏", "学习节奏", "关系节奏", "生活节奏"])
        }
        if corpus.contains("保护") && corpus.contains("自己") && !corpus.contains("边界") {
            return allowed(["经济保护", "情绪保护", "关系边界", "风险识别"])
        }
        if corpus.contains("逃避社交") {
            return allowed(["主动联系", "参加活动", "深度关系", "社交恐惧下降"])
        }
        if corpus.contains("想太多") {
            return allowed(["减少反复思考", "更快行动", "睡前平静", "决策更快"])
        }
        if corpus.contains("更勇敢") {
            return allowed(["表达勇敢", "选择勇敢", "尝试新事物", "面对失败"])
        }
        if corpus.contains("失控感") {
            return allowed(["时间可控", "财务可控", "情绪可控", "任务可控"])
        }
        if corpus.contains("越来越稳定") {
            return allowed(["情绪稳定", "收入稳定", "作息稳定", "关系稳定"])
        }
        if corpus.contains("努力有结果") {
            return allowed(["学业结果", "职业结果", "财富结果", "作品结果"])
        }
        if corpus.contains("长期主义") {
            return allowed(["长期事业", "长期学习", "长期健康", "长期关系"])
        }
        if corpus.contains("轻易放弃") {
            return allowed(["坚持一个习惯", "完成一个项目", "持续学习", "稳定健身"])
        }
        if corpus.contains("坚持的事") || (corpus.contains("坚持") && corpus.contains("愿意")) {
            return allowed(["兴趣方向", "职业方向", "创作方向", "事业方向"])
        }
        if corpus.contains("亲密关系") && corpus.contains("稳定") {
            return allowed(["稳定恋爱", "长期伴侣", "婚姻关系", "关系修复"])
        }
        if corpus.contains("漂着") || corpus.contains("不再漂") {
            return allowed(["稳定工作", "稳定居住", "稳定关系", "稳定收入"])
        }
        if corpus.contains("属于自己的家") || (corpus.contains("家") && corpus.contains("真正")) {
            return allowed(["自己的房子", "稳定租住", "婚姻家庭", "独立生活空间"])
        }
        if corpus.contains("骄傲") {
            return allowed(["完成作品", "建立事业", "学业成果", "帮助他人"])
        }
        if corpus.contains("消耗") && corpus.contains("生活方式") {
            return allowed(["减少熬夜", "减少无效社交", "减少刷手机", "减少拖延"])
        }
        if corpus.contains("慢慢变好") {
            return allowed(["财务改善", "健康改善", "关系改善", "居住改善"])
        }
        if corpus.contains("有底气") && (corpus.contains("成为") || corpus.contains("一个人")) {
            return allowed(["收入底气", "能力底气", "作品底气", "关系边界"])
        }
        if corpus.contains("被钱困") || (corpus.contains("钱") && corpus.contains("困住")) {
            return allowed(["增加收入", "降低支出", "建立备用金", "还清债务"])
        }
        if corpus.contains("依赖") && corpus.contains("安全感") {
            return allowed(["自我安抚", "经济独立", "关系边界", "稳定生活"])
        }
        if corpus.contains("更清醒") || corpus.contains("活得更清醒") {
            return allowed(["判断更清楚", "目标更明确", "关系更清楚", "消费更理性"])
        }
        if corpus.contains("脆弱") && corpus.contains("不再") {
            return allowed(["情绪恢复更快", "自我攻击减少", "承受挫折", "稳定行动"])
        }
        if corpus.contains("影响别人") {
            return allowed(["内容影响", "作品影响", "事业影响", "教育影响"])
        }
        if corpus.contains("帮助别人") && corpus.contains("能力") {
            return allowed(["专业能力", "经济能力", "情绪支持", "服务能力"])
        }
        if corpus.contains("靠得住") {
            return allowed(["情绪稳定", "经济准备", "解决问题能力", "承担责任"])
        }
        if corpus.contains("被动接受安排") {
            return allowed(["自主选择", "主动沟通", "设定边界", "争取机会"])
        }
        if corpus.contains("别人的期待") || corpus.contains("活在别人") {
            return allowed(["自主目标", "自我标准", "边界沟通", "减少讨好"])
        }
        if corpus.contains("独立") && corpus.contains("大人") {
            return allowed(["经济独立", "生活自理", "情绪独立", "决策独立"])
        }
        if corpus.contains("拧巴") {
            return allowed(["减少纠结", "表达真实需求", "做出选择", "稳定行动"])
        }
        if corpus.contains("值得奋斗") && corpus.contains("目标") {
            return allowed(["职业目标", "事业目标", "学习目标", "生活目标"])
        }
        if corpus.contains("幻想") && corpus.contains("生活") {
            return allowed(["现实行动", "小目标完成", "减少幻想逃避", "建立反馈"])
        }
        if corpus.contains("注意力") && corpus.contains("收回来") {
            return allowed(["减少刷手机", "减少内耗", "专注任务", "回到现实行动"])
        }
        if corpus.contains("羡慕别人") {
            return allowed(["比较减少", "自我目标", "个人进度", "情绪稳定"])
        }
        if corpus.contains("生活重心") || (corpus.contains("重心") && !corpus.contains("事业")) {
            return allowed(["事业重心", "家庭重心", "健康重心", "兴趣重心"])
        }
        if corpus.contains("拖垮") && corpus.contains("关系") {
            return allowed(["关系止损", "边界建立", "情绪恢复", "重新生活"])
        }
        if corpus.contains("背叛") {
            return allowed(["信任修复", "关系选择", "情绪恢复", "边界重建"])
        }
        if corpus.contains("害怕重新") || (corpus.contains("重新开始") && corpus.contains("害怕")) {
            return allowed(["小范围尝试", "新目标启动", "失败成本降低", "支持系统"])
        }
        if corpus.contains("方向感") {
            return allowed(["当前主线", "90天目标", "长期方向", "明确放弃"])
        }
        if corpus.contains("像个人样") {
            return allowed(["居住改善", "作息稳定", "收入稳定", "形象改善"])
        }
        if corpus.contains("没那么累") || (corpus.contains("累") && corpus.contains("活得")) {
            return allowed(["减少压力源", "调整工作节奏", "改善睡眠", "关系边界"])
        }
        if corpus.contains("给自己一个交代") {
            return allowed(["完成一个目标", "说清一段关系", "做出一个选择", "留下一个作品"])
        }
        if corpus.contains("握在自己") || corpus.contains("重新握") {
            return allowed(["财务掌控", "时间掌控", "情绪掌控", "目标掌控"])
        }
        // 抽象表达 / 方向级澄清
        if corpus.contains("成为厉害") || corpus.contains("厉害的人") {
            return allowed(["财富收入", "职业能力", "事业成果", "学习成果"])
        }
        if corpus.contains("被认可") || corpus.contains("刮目相看") {
            return allowed(["作品被认可", "职业被认可", "能力被认可", "关系被认可"])
        }
        if corpus.contains("有价值的人") || corpus.contains("有价值") && corpus.contains("成为") {
            return allowed(["作品价值", "职业价值", "关系价值", "社会价值"])
        }
        if corpus.contains("人生意义") || corpus.contains("为什么活着") || corpus.contains("活得有意义") {
            return allowed(["事业意义", "关系意义", "成长意义", "生活意义"])
        }
        if corpus.contains("不留遗憾") || corpus.contains("死而无憾") {
            return allowed(["完成重要目标", "说清重要关系", "留下代表作品", "活成理想样子"])
        }
        if corpus.contains("幸福人生") || corpus.contains("人生圆满") || corpus.contains("理想生活")
            || corpus.contains("活成自己喜欢") {
            return allowed(["家庭幸福", "事业满足", "健康稳定", "关系稳定"])
        }
        if corpus.contains("热爱的事") || corpus.contains("适合自己的路") {
            return allowed(["兴趣方向", "职业方向", "事业方向", "生活方向"])
        }
        if corpus.contains("想自由") && !corpus.contains("自由职业") {
            return allowed(["财富自由", "时间自由", "地点自由", "工作自由"])
        }
        if corpus.contains("提高英语") {
            return allowed(["英语考试", "英语口语", "英语阅读", "英语写作"])
        }
        if corpus.contains("成为学霸") || corpus.contains("学霸") {
            return allowed(["考试成绩提升", "稳定学习习惯", "专业排名提升", "学业成果"])
        }
        if corpus.contains("写论文") {
            return allowed(["论文选题确定", "论文初稿完成", "论文定稿", "论文答辩通过"])
        }
        if corpus.contains("考公") && !corpus.contains("考研") {
            return allowed(["国考录取", "省考录取", "事业编录取", "选调生录取"])
        }
        if corpus.contains("考研") && !corpus.contains("考公") {
            return allowed(["过国家线", "进入复试", "成功录取", "目标院校录取"])
        }
        if corpus.contains("健康") && !corpus.contains("减肥") {
            return allowed(["睡眠稳定", "精力恢复", "体检达标", "运动习惯"])
        }
        if corpus.contains("技能接单型") || corpus.contains("接单型") {
            return allowed(["技能接单型自由职业", "内容创作型自由职业", "咨询服务型自由职业", "远程工作型自由职业"])
        }
        if corpus.contains("内容创作型") {
            return allowed(["技能接单型自由职业", "内容创作型自由职业", "咨询服务型自由职业", "远程工作型自由职业"])
        }
        if corpus.contains("咨询服务型") {
            return allowed(["技能接单型自由职业", "内容创作型自由职业", "咨询服务型自由职业", "远程工作型自由职业"])
        }
        if corpus.contains("开线下店") {
            return allowed(["开线下店", "做线上生意", "做服务型创业", "做内容/个人IP创业"])
        }
        if corpus.contains("线上生意") || corpus.contains("做线上") {
            return allowed(["开线下店", "做线上生意", "做服务型创业", "做内容/个人IP创业"])
        }
        if corpus.contains("任务按时完成") {
            return allowed(["提高承诺完成率", "减少拖延", "稳定习惯", "完成一个长期目标"])
        }
        if corpus.contains("比较次数减少") {
            return allowed(["比较减少", "自我目标", "个人进度", "情绪稳定"])
        }
        if corpus.contains("自由职业接单") || (corpus.contains("接单") && corpus.contains("自由")) {
            return allowed(["技能接单型自由职业", "内容创作型自由职业", "咨询服务型自由职业", "远程工作型自由职业"])
        }
        if corpus.contains("英语考试") {
            return allowed(["英语四级", "英语六级", "雅思托福", "英语考试通过"])
        }
        if corpus.contains("不上班") || corpus.contains("不想上班") {
            return allowed(["副业收入稳定", "被动收入覆盖", "自由职业型", "财务储备足够"])
        }
        if corpus.contains("副业") && (corpus.contains("月入") || corpus.contains("收入")) {
            return allowed(["副业月收入3000", "副业月收入5000", "副业收入稳定", "连续3个月副业收入"])
        }
        if corpus.contains("具体是") {
            let tail = corpus.components(separatedBy: "具体是").last ?? corpus
            if tail.contains("英语考试") || tail.contains("四级") || tail.contains("雅思") {
                return allowed(["英语考试", "英语四级", "英语六级", "雅思托福"])
            }
            if tail.contains("英语口语") {
                return allowed(["英语口语", "英语阅读", "英语写作", "英语考试"])
            }
            if tail.contains("技能接单") || tail.contains("自由职业") {
                return allowed(["技能接单型自由职业", "内容创作型自由职业", "咨询服务型自由职业", "远程工作型自由职业"])
            }
            if tail.contains("副业") {
                return allowed(["副业收入稳定", "副业月入3000", "副业月入5000", "连续3个月副业收入"])
            }
        }
        return nil
    }

    static func topMeaningVariants(for category: Category, limit: Int, corpus: String = "") -> [String] {
        let options = category.options
        guard !options.isEmpty else { return [] }

        let recommended = corpus.isEmpty
            ? options[min(2, options.count - 1)]
            : pickRecommendedOption(category: category, corpus: corpus)

        var result: [String] = [recommended]
        let step = max(1, options.count / max(limit, 1))
        for index in stride(from: 0, to: options.count, by: step) {
            let option = options[index]
            if !result.contains(option) {
                result.append(option)
            }
            if result.count >= limit { break }
        }
        for option in options where result.count < limit && !result.contains(option) {
            result.append(option)
        }
        return Array(result.prefix(max(1, limit)))
    }

    private static func normalizedCorpus(userInput: String, history: [String]) -> String {
        ([userInput] + history)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    private static func keywordWeight(_ keyword: String) -> Int {
        max(2, min(keyword.count, 8))
    }

    // MARK: - Private · Recommendation

    private static func pickRecommendedOption(category: Category, corpus: String) -> String {
        let options = category.options
        guard !options.isEmpty else { return "" }

        switch category.id {
        case "wealth", "investment":
            if corpusContainsAny(corpus, ["创业", "做公司", "做事业", "产品", "app", "mvp", "公司", "事业", "盈利"]) {
                return firstMatching(options, ["完成第一笔非工资收入", "建立稳定现金流来源"]) ?? options[16]
            }
            if corpusContainsAny(corpus, ["投资", "理财", "被动", "股息", "基金", "股票"]) {
                return firstMatching(options, ["被动收入覆盖全部支出", "被动收入覆盖基本生活费"]) ?? options[10]
            }
            if corpusContainsAny(corpus, ["100万", "一百万"]) { return firstMatching(options, ["存款达到100万元"]) ?? options[2] }
            if corpusContainsAny(corpus, ["50万"]) { return firstMatching(options, ["存款达到50万元"]) ?? options[1] }
            if corpusContainsAny(corpus, ["存款", "储蓄", "攒钱", "存钱", "10万"]) {
                return firstMatching(options, ["存款达到10万元"]) ?? options[0]
            }
            if corpusContainsAny(corpus, ["副业"]) {
                if corpusContainsAny(corpus, ["1万", "一万", "10000"]) { return firstMatching(options, ["副业月收入达到1万元"]) ?? options[7] }
                return firstMatching(options, ["副业月收入达到3000元", "连续3个月副业收入超过1000元"]) ?? options[6]
            }
            if corpusContainsAny(corpus, ["月入", "月收入", "工资", "收入"]) {
                if corpusContainsAny(corpus, ["3万", "三万", "30000"]) { return firstMatching(options, ["月收入达到3万元"]) ?? options[5] }
                if corpusContainsAny(corpus, ["1万", "一万", "10000"]) { return firstMatching(options, ["月收入达到1万元"]) ?? options[4] }
                if corpusContainsAny(corpus, ["5000", "五千"]) { return firstMatching(options, ["月收入达到5000元"]) ?? options[3] }
                return options[3]
            }
            if corpusContainsAny(corpus, ["结余", "存钱"]) {
                return firstMatching(options, ["每月稳定结余3000元", "连续6个月收入大于支出"]) ?? options[15]
            }
            if corpusContainsAny(corpus, ["备用金", "应急"]) {
                return firstMatching(options, ["建立6个月生活备用金"]) ?? options[12]
            }
            if corpusContainsAny(corpus, ["债务", "还清"]) {
                return firstMatching(options, ["还清主要债务"]) ?? options[13]
            }
            return firstMatching(options, ["完成第一笔非工资收入", "建立稳定现金流来源"]) ?? options[16]

        case "career", "startup":
            if corpusContainsAny(corpus, ["交付", "服务"]) { return firstMatching(options, ["完成一次付费交付", "建立一个可持续交付流程"]) ?? options[5] }
            if corpusContainsAny(corpus, ["获客", "渠道", "线索"]) {
                return firstMatching(options, ["形成一条稳定获客渠道", "连续4周产生真实业务线索"]) ?? options[9]
            }
            if corpusContainsAny(corpus, ["3万", "三万"]) { return firstMatching(options, ["业务月收入达到3万元"]) ?? options[4] }
            if corpusContainsAny(corpus, ["月盈利", "月入", "月收入", "1万"]) { return firstMatching(options, ["业务月收入达到1万元"]) ?? options[3] }
            if corpusContainsAny(corpus, ["首笔", "第一笔", "收入", "赚钱", "盈利", "变现"]) {
                return firstMatching(options, ["获得第一笔业务收入"]) ?? options[1]
            }
            if corpusContainsAny(corpus, ["客户", "用户"]) { return firstMatching(options, ["获得第一个真实客户"]) ?? options[0] }
            if corpusContainsAny(corpus, ["验证", "试错", "商业模式"]) { return firstMatching(options, ["完成一次商业模式验证"]) ?? options[17] }
            if corpusContainsAny(corpus, ["闭环"]) { return firstMatching(options, ["完成一次从获客到交付闭环"]) ?? options[12] }
            if corpusContainsAny(corpus, ["复购", "转介绍"]) { return firstMatching(options, ["获得3位客户复购", "获得3位客户转介绍"]) ?? options[6] }
            return options[0]

        case "product":
            if corpusContainsAny(corpus, ["付费", "变现"]) {
                return firstMatching(options, ["验证用户是否愿意付费", "获得第一个付费用户"]) ?? options[6]
            }
            if corpusContainsAny(corpus, ["闭环"]) { return firstMatching(options, ["完成核心功能闭环"]) ?? options[1] }
            if corpusContainsAny(corpus, ["反馈", "试用", "体验"]) {
                return firstMatching(options, ["获得10份有效用户反馈", "完成一次完整用户体验流程"]) ?? options[5]
            }
            if corpusContainsAny(corpus, ["上线", "发布", "launch"]) { return firstMatching(options, ["完成产品上线"]) ?? options[2] }
            if corpusContainsAny(corpus, ["mvp", "最小", "原型"]) { return firstMatching(options, ["完成MVP版本"]) ?? options[0] }
            if corpusContainsAny(corpus, ["内测", "测试"]) { return firstMatching(options, ["完成首轮内测", "完成3个关键案例测试"]) ?? options[15] }
            return firstMatching(options, ["验证一个核心需求是否成立"]) ?? options[9]

        case "self_discipline":
            if corpusContainsAny(corpus, ["收入", "接单", "赚钱"]) { return firstMatching(options, ["获得第一单技能收入", "达到可接单标准"]) ?? options[5] }
            if corpusContainsAny(corpus, ["作品", "项目"]) { return firstMatching(options, ["完成一个技能作品", "独立完成一个项目"]) ?? options[1] }
            if corpusContainsAny(corpus, ["练习", "训练"]) { return firstMatching(options, ["完成10次刻意练习", "完成一套技能训练流程"]) ?? options[12] }
            return firstMatching(options, ["完成3个实战练习"]) ?? options[2]

        case "learning":
            if corpusContainsAny(corpus, ["项目", "实战"]) { return firstMatching(options, ["完成一个学习项目"]) ?? options[4] }
            if corpusContainsAny(corpus, ["文章", "写作", "输出"]) { return firstMatching(options, ["完成10篇学习笔记", "完成10次主题输出"]) ?? options[2] }
            if corpusContainsAny(corpus, ["体系", "知识框架", "知识地图"]) { return firstMatching(options, ["完成一份知识地图", "完成一个知识库搭建"]) ?? options[3] }
            if corpusContainsAny(corpus, ["100小时", "百小时"]) { return firstMatching(options, ["完成100小时学习"]) ?? options[1] }
            if corpusContainsAny(corpus, ["分享"]) { return firstMatching(options, ["完成一次公开分享"]) ?? options[6] }
            if corpusContainsAny(corpus, ["30天", "打卡"]) { return firstMatching(options, ["完成30天学习记录"]) ?? options[10] }
            if corpusContainsAny(corpus, ["方法论", "框架"]) { return firstMatching(options, ["完成一个可复用思考框架", "完成一个方法论文档"]) ?? options[19] }
            return options[0]

        case "english":
            if corpusContainsAny(corpus, ["雅思", "托福", "7分", "6.5", "6分"]) {
                return firstMatching(options, ["通过目标考试", "模拟考试达到目标分数"]) ?? options[7]
            }
            if corpusContainsAny(corpus, ["面试"]) { return firstMatching(options, ["进入面试环节", "完成一次面试模拟"]) ?? options[9] }
            if corpusContainsAny(corpus, ["证书"]) { return firstMatching(options, ["获得目标证书"]) ?? options[8] }
            if corpusContainsAny(corpus, ["刷题", "1000道"]) { return firstMatching(options, ["完成1000道练习题"]) ?? options[2] }
            return firstMatching(options, ["完成第一轮复习"]) ?? options[0]

        case "exam":
            if corpusContainsAny(corpus, ["保研"]) { return firstMatching(options, ["保研成功", "获得保研资格", "推免录取"]) ?? options[0] }
            if corpusContainsAny(corpus, ["考研上岸"]) { return firstMatching(options, ["考研成功录取", "成功录取"]) ?? options[0] }
            if corpusContainsAny(corpus, ["考研"]) { return firstMatching(options, ["考研成功录取", "考研目标院校录取"]) ?? options[0] }
            if corpusContainsAny(corpus, ["国考"]) { return firstMatching(options, ["国考成功录取", "国考进入面试"]) ?? options[0] }
            if corpusContainsAny(corpus, ["省考"]) { return firstMatching(options, ["省考成功录取", "省考进入面试"]) ?? options[0] }
            if corpusContainsAny(corpus, ["事业编"]) { return firstMatching(options, ["事业编成功录取"]) ?? options[0] }
            if corpusContainsAny(corpus, ["选调"]) { return firstMatching(options, ["选调生录取"]) ?? options[0] }
            if corpusContainsAny(corpus, ["考公"]) { return firstMatching(options, ["国考成功录取", "省考成功录取"]) ?? options[0] }
            if corpusContainsAny(corpus, ["cpa"]) { return firstMatching(options, ["CPA通过专业阶段", "CPA通过"]) ?? options[0] }
            if corpusContainsAny(corpus, ["法考"]) { return firstMatching(options, ["法考通过"]) ?? options[0] }
            if corpusContainsAny(corpus, ["教资", "教师资格证"]) { return firstMatching(options, ["教师资格证通过"]) ?? options[0] }
            if corpusContainsAny(corpus, ["普通话"]) { return firstMatching(options, ["普通话二甲"]) ?? options[0] }
            if corpusContainsAny(corpus, ["上岸", "录取", "考上"]) { return firstMatching(options, ["获得录取资格", "获得正式考试结果"]) ?? options[10] }
            if corpusContainsAny(corpus, ["通过", "及格"]) { return firstMatching(options, ["通过目标考试"]) ?? options[7] }
            if corpusContainsAny(corpus, ["面试"]) { return firstMatching(options, ["进入面试环节", "完成一次面试模拟"]) ?? options[9] }
            if corpusContainsAny(corpus, ["模拟", "模考", "目标分"]) { return firstMatching(options, ["模拟考试达到目标分数"]) ?? options[4] }
            if corpusContainsAny(corpus, ["刷题", "题库", "1000道"]) { return firstMatching(options, ["完成1000道练习题"]) ?? options[2] }
            if corpusContainsAny(corpus, ["证书", "资格"]) { return firstMatching(options, ["获得目标证书"]) ?? options[8] }
            return options[0]

        case "skill":
            if corpusContainsAny(corpus, ["收入", "接单", "赚钱"]) { return firstMatching(options, ["获得第一单技能收入", "达到可接单标准"]) ?? options[5] }
            if corpusContainsAny(corpus, ["作品", "项目"]) { return firstMatching(options, ["完成一个技能作品", "独立完成一个项目"]) ?? options[1] }
            if corpusContainsAny(corpus, ["交付", "模板"]) { return firstMatching(options, ["完成一个标准化交付模板", "完成一个可复用作品模板"]) ?? options[18] }
            if corpusContainsAny(corpus, ["练习", "训练"]) { return firstMatching(options, ["完成10次刻意练习", "完成一套技能训练流程"]) ?? options[12] }
            return options[0]

        case "weight_loss":
            if corpusContainsAny(corpus, ["尺码", "衣服"]) { return firstMatching(options, ["穿回目标尺码衣服"]) ?? options[14] }
            if corpusContainsAny(corpus, ["腰围", "10厘米", "10cm", "腹围"]) {
                return firstMatching(options, ["腰围减少10厘米", "腹围减少到目标数值"]) ?? options[6]
            }
            if corpusContainsAny(corpus, ["5厘米", "5cm"]) { return firstMatching(options, ["腰围减少5厘米"]) ?? options[5] }
            if corpusContainsAny(corpus, ["体脂", "5%"]) { return firstMatching(options, ["体脂率下降5%"]) ?? options[4] }
            if corpusContainsAny(corpus, ["3%"]) { return firstMatching(options, ["体脂率下降3%"]) ?? options[3] }
            if corpusContainsAny(corpus, ["20斤", "二十斤"]) { return firstMatching(options, ["减重20斤"]) ?? options[2] }
            if corpusContainsAny(corpus, ["10斤", "十斤"]) { return firstMatching(options, ["减重10斤"]) ?? options[1] }
            if corpusContainsAny(corpus, ["记录", "饮食", "运动"]) {
                return firstMatching(options, ["连续30天饮食记录", "连续30天运动记录"]) ?? options[7]
            }
            return options[0]

        case "health":
            if corpusContainsAny(corpus, ["体检", "指标"]) {
                return firstMatching(options, ["完成一次全面体检", "体检异常指标回到参考范围"]) ?? options[3]
            }
            if corpusContainsAny(corpus, ["精力", "精神", "疲劳"]) {
                return firstMatching(options, ["疲劳评分下降30%", "连续30天精力评分达到目标"]) ?? options[5]
            }
            if corpusContainsAny(corpus, ["睡眠", "7小时"]) { return firstMatching(options, ["连续30天睡眠达到7小时"]) ?? options[0] }
            if corpusContainsAny(corpus, ["运动", "体能"]) { return firstMatching(options, ["每周完成3次运动", "连续4周体能训练达标"]) ?? options[6] }
            if corpusContainsAny(corpus, ["熬夜"]) { return firstMatching(options, ["连续30天减少熬夜"]) ?? options[7] }
            return options[0]

        case "dating":
            if corpusContainsAny(corpus, ["稳定", "长期", "结婚"]) {
                return firstMatching(options, ["建立一段可持续相处关系", "确定一段恋爱关系"]) ?? options[4]
            }
            if corpusContainsAny(corpus, ["确定", "在一起", "表白"]) { return firstMatching(options, ["确定一段恋爱关系"]) ?? options[4] }
            if corpusContainsAny(corpus, ["约会", "见面"]) { return firstMatching(options, ["完成3次真实约会", "完成一次线下见面"]) ?? options[2] }
            if corpusContainsAny(corpus, ["联系", "聊天"]) { return firstMatching(options, ["建立一个稳定聊天对象"]) ?? options[3] }
            if corpusContainsAny(corpus, ["10位", "十个"]) { return firstMatching(options, ["认识10位潜在对象"]) ?? options[1] }
            return options[0]

        case "social":
            if corpusContainsAny(corpus, ["高质量", "人脉", "资源", "行业"]) {
                return firstMatching(options, ["建立一个行业联系人列表", "建立一个长期社群连接"]) ?? options[10]
            }
            if corpusContainsAny(corpus, ["圈子", "社群"]) { return firstMatching(options, ["加入一个高质量圈子", "建立一个互相支持的小圈子"]) ?? options[5] }
            if corpusContainsAny(corpus, ["活动", "聚会", "社交场合"]) { return firstMatching(options, ["每周参加一次社交活动"]) ?? options[3] }
            if corpusContainsAny(corpus, ["10位", "十个", "10个"]) { return firstMatching(options, ["认识10位新朋友"]) ?? options[1] }
            return options[0]

        case "family":
            if corpusContainsAny(corpus, ["修复", "和好", "误会"]) { return firstMatching(options, ["完成一次误会澄清"]) ?? options[6] }
            if corpusContainsAny(corpus, ["冲突", "吵架", "争吵"]) {
                return firstMatching(options, ["连续4周减少家庭争吵", "连续30天减少无效争吵"]) ?? options[1]
            }
            if corpusContainsAny(corpus, ["沟通", "聊天", "交流"]) { return firstMatching(options, ["每周和家人进行一次高质量沟通"]) ?? options[0] }
            if corpusContainsAny(corpus, ["父母"]) { return firstMatching(options, ["完成一次父母需求梳理", "让父母明确知道你的当前计划"]) ?? options[9] }
            if corpusContainsAny(corpus, ["陪伴"]) { return firstMatching(options, ["每周陪伴家人一次"]) ?? options[8] }
            return options[0]

        case "emotion":
            if corpusContainsAny(corpus, ["焦虑"]) { return firstMatching(options, ["焦虑频率下降30%", "睡前焦虑次数下降50%"]) ?? options[2] }
            if corpusContainsAny(corpus, ["内耗"]) { return firstMatching(options, ["内耗时间减少50%", "连续30天记录内耗时长"]) ?? options[3] }
            if corpusContainsAny(corpus, ["崩溃"]) { return firstMatching(options, ["崩溃次数减少50%"]) ?? options[5] }
            if corpusContainsAny(corpus, ["稳定", "30天"]) { return firstMatching(options, ["连续30天记录情绪", "连续30天情绪评分达到目标"]) ?? options[1] }
            if corpusContainsAny(corpus, ["转念", "认知"]) { return firstMatching(options, ["完成一次认知转念", "完成10次认知转念"]) ?? options[6] }
            return options[0]

        case "life_direction":
            if corpusContainsAny(corpus, ["蓝图", "规划", "人生计划"]) { return firstMatching(options, ["完成一份个人蓝图初版"]) ?? options[10] }
            if corpusContainsAny(corpus, ["事业", "长期事业", "职业"]) { return firstMatching(options, ["确定一个长期投入方向"]) ?? options[8] }
            if corpusContainsAny(corpus, ["90天", "三个月"]) { return firstMatching(options, ["完成一次90天方向验证", "确定未来90天推进方向"]) ?? options[4] }
            if corpusContainsAny(corpus, ["验证", "试错", "尝试"]) { return firstMatching(options, ["完成一次方向试验", "完成一次方向取舍"]) ?? options[1] }
            if corpusContainsAny(corpus, ["主线", "方向"]) { return firstMatching(options, ["确定一个当前主线"]) ?? options[0] }
            return options[0]

        case "honor":
            if corpusContainsAny(corpus, ["国奖", "国家奖学金"]) { return firstMatching(options, ["获得国家奖学金"]) ?? options[0] }
            if corpusContainsAny(corpus, ["一等奖学金"]) { return firstMatching(options, ["获得一等奖学金", "一等奖学金"]) ?? options[0] }
            if corpusContainsAny(corpus, ["优秀毕业生"]) { return firstMatching(options, ["获得优秀毕业生", "优秀毕业生"]) ?? options[0] }
            if corpusContainsAny(corpus, ["奖学金"]) { return firstMatching(options, ["获得一等奖学金", "获得国家奖学金"]) ?? options[0] }
            return options[0]

        case "content_creation":
            if corpusContainsAny(corpus, ["品牌", "ip", "个人ip"]) { return firstMatching(options, ["建立一个个人IP定位"]) ?? options[12] }
            if corpusContainsAny(corpus, ["收入", "变现", "赚钱"]) { return firstMatching(options, ["获得第一笔内容收入", "完成一次内容变现测试"]) ?? options[9] }
            if corpusContainsAny(corpus, ["10000", "万粉", "一万粉"]) { return firstMatching(options, ["获得1万位粉丝"]) ?? options[7] }
            if corpusContainsAny(corpus, ["1000", "千粉"]) { return firstMatching(options, ["获得1000位粉丝"]) ?? options[6] }
            if corpusContainsAny(corpus, ["100", "百粉"]) { return firstMatching(options, ["获得100位粉丝"]) ?? options[5] }
            if corpusContainsAny(corpus, ["50篇", "五十篇"]) { return firstMatching(options, ["发布50篇内容"]) ?? options[2] }
            if corpusContainsAny(corpus, ["短视频"]) { return firstMatching(options, ["发布10条短视频", "发布30条短视频"]) ?? options[3] }
            if corpusContainsAny(corpus, ["更新", "节奏"]) { return firstMatching(options, ["连续30天更新内容", "建立一个内容发布流程"]) ?? options[15] }
            return options[0]

        case "career_development":
            if corpusContainsAny(corpus, ["负责人", "管理", "模块"]) {
                return firstMatching(options, ["成为一个业务模块负责人", "负责一个核心项目"]) ?? options[14]
            }
            if corpusContainsAny(corpus, ["50%", "百分之五十"]) { return firstMatching(options, ["月薪提升50%"]) ?? options[3] }
            if corpusContainsAny(corpus, ["20%", "百分之二十", "加薪", "涨薪"]) { return firstMatching(options, ["月薪提升20%", "获得一次正式涨薪"]) ?? options[2] }
            if corpusContainsAny(corpus, ["升职", "晋升"]) { return firstMatching(options, ["完成一次内部晋升申请"]) ?? options[4] }
            if corpusContainsAny(corpus, ["转行", "换行", "行业"]) { return firstMatching(options, ["完成转行", "进入目标行业"]) ?? options[5] }
            if corpusContainsAny(corpus, ["offer", "录用"]) { return firstMatching(options, ["获得目标岗位offer"]) ?? options[1] }
            if corpusContainsAny(corpus, ["找工作", "求职", "面试"]) {
                return firstMatching(options, ["获得一次目标岗位面试", "获得3次面试邀约"]) ?? options[0]
            }
            if corpusContainsAny(corpus, ["作品集"]) { return firstMatching(options, ["建立一份职业作品集"]) ?? options[8] }
            return options[0]

        default:
            let index = min(2, options.count - 1)
            return options[index]
        }
    }

    private static func buildRecommendationReason(category: Category, option: String, corpus: String) -> String {
        if category.id == "wealth" || category.id == "investment" {
            if option.contains("非工资收入") || option.contains("稳定现金流") {
                return "因为你更强调建立能持续创造收入的能力，而不只是存一笔钱。"
            }
            if option.contains("被动收入") {
                return "因为你提到的重点更接近让钱为你工作，而不只是提高工资。"
            }
            if option.contains("存款") || option.contains("资产净值") {
                return "因为你当前语境更接近先建立可量化的财务里程碑。"
            }
            if option.contains("月收入") || option.contains("副业月收入") || option.contains("结余") {
                return "因为你表达的重点更接近提升可预期的现金流水平。"
            }
            if option.contains("备用金") {
                return "因为你更在意先建立应对不确定性的财务缓冲。"
            }
        }

        if !corpus.isEmpty {
            return "结合你刚才的表达，在\(category.primaryCategory)领域里，「\(option)」最能收成可验证的结果，适合进入下一步验证目标。"
        }
        return "这是\(category.displayName)里最容易验收、可进入验证目标的一种具体结果。"
    }

    private static func firstMatching(_ options: [String], _ candidates: [String]) -> String? {
        for candidate in candidates {
            if let match = options.first(where: { $0 == candidate }) {
                return match
            }
        }
        return nil
    }

    private static func corpusContainsAny(_ corpus: String, _ needles: [String]) -> Bool {
        needles.contains { corpus.contains($0.lowercased()) }
    }
}
