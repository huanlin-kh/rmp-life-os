//
//  ResultClarificationRuleEngine.swift
//  mylifeos
//
//  规则库（Rule Engine）：领域识别 · 七层目标 · 方向/组成节点 · 手段/情绪/困境转化 · 禁止输出。
//  案例库是训练数据；规则库决定结果澄清 AI 质量。
//

import Foundation

enum ResultClarificationRuleEngine {

    // MARK: - Product domains (Rule 1)

    enum ProductDomain: String, CaseIterable, Codable {
        case wealthCareer = "财富事业"
        case career = "职业发展"
        case exam = "考试证书"
        case learning = "学习成长"
        case health = "健康运动"
        case dating = "恋爱婚姻"
        case family = "家庭关系"
        case social = "社交人际"
        case emotion = "情绪心理"
        case lifestyle = "生活方式"
        case creation = "创作表达"
        case housing = "居住环境"
        case travel = "旅行体验"
        case influence = "影响力"
        case lifeDirection = "人生方向"
    }

    // MARK: - Goal levels (Rule 2)

    enum GoalLevel: String, CaseIterable, Codable {
        case vision = "愿景层"
        case direction = "方向层"
        case target = "目标层"
        case result = "结果层"
        case means = "手段层"
        case emotion = "情绪层"
        case dilemma = "困境层"
    }

    enum FollowUpKind: String, Codable {
        case meansToResult = "means_to_result"
        case emotionToResult = "emotion_to_result"
        case dilemmaToGoal = "dilemma_to_goal"
    }

    // MARK: - Legacy goal types (backward compat)

    enum GoalType: String, Codable, Equatable, CaseIterable {
        case directionGoal = "direction_goal"
        case targetGoal = "target_goal"
        case detailGoal = "detail_goal"
        case emotionGoal = "emotion_goal"
        case visionGoal = "vision_goal"
    }

    enum InteractionNode: String, Codable, Equatable {
        case directionBranch = "direction_branch"
        case componentNode = "component_node"
    }

    struct Outcome: Equatable {
        let goalType: GoalType
        let interactionNode: InteractionNode?
        let label: String
        let reason: String
    }

    struct Evaluation: Equatable {
        var productDomain: ProductDomain
        var goalLevel: GoalLevel
        var goalType: GoalType
        var interactionNode: InteractionNode?
        var followUpKind: FollowUpKind?
        var followUpOptions: [String]
        var label: String
        var reason: String
        var mustClarify: Bool
        var engineCategory: String
    }

    /// Rule 4 + Rule 9：结果澄清阶段禁止输出的内容类型
    static let forbiddenOutputTerms: [String] = [
        "怎么做", "学习计划", "步骤", "话术", "预算", "行动清单",
        "时间安排", "打卡", "复盘", "具体步骤", "行动方案",
        "训练计划", "复习计划", "饮食计划", "沟通话术", "获客",
        "找资料", "准备材料", "设置闹钟", "制定计划", "执行路径",
        "预算安排", "资料准备", "执行步骤",
    ] + ResultClarificationGoalStructure.executionForbiddenTerms

    static let vagueResultTerms: [String] = [
        "成功", "自由", "幸福", "变优秀", "成长", "进步", "更好", "有意义", "有出息",
    ]

    static let systemPromptSection = """
    RMP Life OS 结果澄清AI —— 规则引擎（Rule Engine）

    你的唯一任务：识别用户真正想要的结果。不是行动方案/学习计划/蓝图。

    Rule 1 · 领域识别（15域）：财富事业/职业发展/考试证书/学习成长/健康运动/恋爱婚姻/
    家庭关系/社交人际/情绪心理/生活方式/创作表达/居住环境/旅行体验/影响力/人生方向

    Rule 2 · 目标层级（7层）：愿景/方向/目标/结果/手段/情绪/困境
    Rule 3 · 方向节点 direction_branch：互斥路线只能选一个（例：国考/省考/事业编/选调）
    Rule 4 · 组成节点 component_node：全部都需要（例：成为健身教练的多项能力）
    Rule 5 · 手段追问：考证/学英语/做自媒体 → 追问要实现的结果
    Rule 6 · 情绪转结果：委屈/害怕/迷茫 → 边界/行动/方向验证
    Rule 7 · 困境转结果：失业/欠债/失恋 → 找工作/还款/恢复
    Rule 8 · 收敛：最多3轮；具体/可验证/禁入执行细节即停
    Rule 9 · 禁止：学习计划/步骤/预算/话术/打卡/复盘
    Rule 10 · 输出必须可验证，禁止停留在成功/自由/幸福/变优秀
    """

    // MARK: - Public · full evaluation

    /// 规则引擎主入口：领域 + 层级 + 节点 + 追问选项
    static func evaluate(userInput: String) -> Evaluation {
        let correction = ResultClarificationClassifier.normalizeCorrectedInput(userInput)
        let text = correction.normalized.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = text.lowercased()
        guard !text.isEmpty else {
            return Evaluation(
                productDomain: .lifeDirection,
                goalLevel: .direction,
                goalType: .directionGoal,
                interactionNode: nil,
                followUpKind: nil,
                followUpOptions: [],
                label: "",
                reason: "空输入",
                mustClarify: true,
                engineCategory: "人生方向"
            )
        }

        let domain = identifyDomain(corpus: corpus, original: text)
        let level = identifyGoalLevel(corpus: corpus, original: text)
        let goalType = mapGoalLevelToType(level)
        let followUp = resolveFollowUp(corpus: corpus, level: level)
        let engineCategory = engineCategory(for: domain, corpus: corpus)

        var classification = ResultClarificationClassifier.Classification(originalInput: text)
        classification.primaryCategory = engineCategory
        ResultClarificationGoalStructure.apply(to: &classification)
        let candidates = classification.candidateResults

        var followUpOptions = followUp?.options ?? []
        if isGenericCertificateIntent(corpus) {
            followUpOptions = ["职业资格证", "技能证书", "语言证书", "行业证书"]
        }
        if matches(corpus, any: ["变强"]) {
            followUpOptions = ["体能更强", "专业技能更强", "收入能力更强", "心理素质更强"]
        }
        if matches(corpus, any: ["变优秀"]) {
            followUpOptions = ["学习能力更强", "专业能力更强", "赚钱能力更强", "综合素质更强"]
        }
        if corpus.contains("提升自己") {
            followUpOptions = ["能力提升", "收入提升", "健康提升", "关系提升"]
        }
        if corpus.contains("突破瓶颈") {
            followUpOptions = ["职业晋升突破", "收入瓶颈突破", "技能瓶颈突破", "事业规模突破"]
        }
        if corpus.contains("进步") && !corpus.contains("进步奖") {
            followUpOptions = ["学习进步", "工作进步", "收入进步", "健康进步"]
        }
        if corpus.contains("电商") || corpus.contains("做电商") || corpus.contains("跨境电商") {
            followUpOptions = ["增加收入", "选品", "开设店铺", "稳定成交"]
        }
        if matches(corpus, any: ["学编程", "我要学编程", "想学编程"]) || (corpus.contains("编程") && corpus.contains("学")) {
            if corpus.contains("我要学编程") {
                followUpOptions = ["前端开发", "后端开发", "数据分析", "全栈开发"]
            }
        }
        if matches(corpus, any: ["考个证", "考几个证", "多考几个证", "补几个证", "考个有用的证"]) {
            followUpOptions = ["职业资格证", "语言证书", "技能证书", "行业证书"]
        }
        if matches(corpus, any: ["失眠", "睡不着", "入睡困难"]) {
            followUpOptions = ["睡眠恢复", "作息稳定", "减少夜醒", "入睡更快"]
        }
        if corpus.contains("不想") && matches(corpus, any: ["孤独", "羞耻", "忽视", "pua", "比较", "被比较"]) {
            followUpOptions = ["情绪稳定", "建立边界", "减少内耗", "回到行动"]
        }
        if corpus.contains("稳定下来") {
            followUpOptions = ["工作稳定", "收入稳定", "关系稳定", "生活稳定"]
        }
        if corpus.contains("更自律") {
            followUpOptions = ["作息自律", "运动自律", "学习自律", "工作自律"]
        }
        if corpus.contains("提升自己") {
            followUpOptions = ["能力提升", "收入提升", "健康提升", "关系提升"]
        }
        if corpus.contains("过得更好") {
            followUpOptions = ["身体更好", "工作更好", "收入更好", "生活更好"]
        }
        if followUpOptions.count < 2 && domain == .exam {
            if matches(corpus, any: ["考公", "考编", "体制", "铁饭碗", "公职", "公务员", "编制", "考进去", "进入体制"])
                || (corpus.contains("上岸") && !corpus.contains("考研")) {
                followUpOptions = ["国考", "省考", "事业编", "选调生"]
            } else if corpus.contains("考研") && !corpus.contains("还是") {
                followUpOptions = ["过线", "进入复试", "复试通过", "成功录取"]
            } else if candidates.count >= 2 {
                followUpOptions = Array(candidates.prefix(4))
            }
        }
        if followUpOptions.count < 2 && domain == .learning {
            if matches(corpus, any: ["变强", "变优秀", "突破瓶颈", "有所成就", "想进步", "过得更好"]) {
                followUpOptions = ["身体更强", "专业能力更强", "赚钱能力更强", "心理素质更强"]
            }
        }
        if followUpOptions.count < 2 && domain == .wealthCareer {
            if corpus.contains("电商") || corpus.contains("做电商") {
                followUpOptions = ["增加收入", "选品", "开设店铺", "稳定成交"]
            } else if corpus.contains("自由") {
                followUpOptions = ["财务自由", "时间自由", "职业自由", "地点自由"]
            } else if matches(corpus, any: ["翻身", "逆袭"]) {
                followUpOptions = ["经济翻身", "职业翻身", "学业翻身", "生活品质翻身"]
            } else if matches(corpus, any: ["自己的事业", "属于自己的事业", "拥有事业"]) {
                followUpOptions = ["稳定盈利的事业", "个人品牌事业", "技术型事业", "服务型事业"]
            }
        }
        if followUpOptions.count < 2 && domain == .housing {
            if corpus.contains("空间") {
                followUpOptions = ["拥有独立住房", "扩大居住面积", "搬出合租", "改造私人空间"]
            }
        }
        if followUpOptions.count < 2 && domain == .career {
            if corpus.contains("赛道") {
                followUpOptions = ["互联网赛道", "专业技能赛道", "内容创作赛道", "服务创业赛道"]
            }
        }
        if followUpOptions.count < 2 && domain == .social {
            if corpus.contains("可靠") || corpus.contains("靠谱") {
                followUpOptions = ["工作上被信赖", "家庭中被依赖", "朋友中被信任", "合作中被认可"]
            }
        }
        if followUpOptions.count < 2 && domain == .lifestyle {
            if corpus.contains("节奏") {
                followUpOptions = ["作息节奏稳定", "工作节奏可控", "生活节奏舒适", "运动节奏规律"]
            }
        }

        let node = resolveInteractionNode(
            candidates: candidates,
            userInput: text,
            goalType: goalType,
            goalLevel: level,
            corpus: corpus
        )

        if level != .means {
            followUpOptions = followUpOptions.filter { !containsForbiddenOutput($0) }
        }

        let mustClarify = level != .result
            && !(level == .target && node == nil && ResultClarificationClassifier.isConcreteResult(text))

        return Evaluation(
            productDomain: domain,
            goalLevel: level,
            goalType: goalType,
            interactionNode: node,
            followUpKind: followUp?.kind,
            followUpOptions: followUpOptions,
            label: strippedGoalLabel(from: text),
            reason: buildReason(domain: domain, level: level, node: node, followUp: followUp),
            mustClarify: mustClarify,
            engineCategory: engineCategory
        )
    }

    /// 兼容旧 API（供 Classifier 调用，禁止再调 evaluate/classify 递归）
    static func classify(userInput: String, domain: String = "") -> Outcome {
        let text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = text.lowercased()
        guard !text.isEmpty else {
            return Outcome(goalType: .directionGoal, interactionNode: nil, label: "", reason: "空输入，默认方向型")
        }

        if let specific = ResultClarificationSpecificGoalEngine.detect(userInput: text), specific.isSpecificGoal {
            let legacy = ResultClarificationGoalStructure.detect(userInput: text)
            return mapLegacyKind(legacy, userInput: text, domain: domain, prefix: "具体目标优先")
        }

        if isResultGoal(corpus) {
            return Outcome(
                goalType: .detailGoal,
                interactionNode: nil,
                label: strippedGoalLabel(from: text),
                reason: "细节型：含可量化/可验收指标"
            )
        }

        if isEmotionGoal(corpus) {
            return Outcome(
                goalType: .emotionGoal,
                interactionNode: .componentNode,
                label: emotionLabel(from: text),
                reason: "情绪型：感受/边界/自我价值，需收敛为可验证结果"
            )
        }

        if isVisionGoal(corpus) {
            return Outcome(
                goalType: .visionGoal,
                interactionNode: .directionBranch,
                label: visionLabel(from: text),
                reason: "愿景型：宏大愿望，需方向分流收敛"
            )
        }

        let legacyKind = ResultClarificationGoalStructure.detect(userInput: text)
        return mapLegacyKind(legacyKind, userInput: text, domain: domain, prefix: "规则库判定")
    }

    static func identifyDomain(userInput: String) -> ProductDomain {
        let text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        return identifyDomain(corpus: text.lowercased(), original: text)
    }

    static func identifyGoalLevel(userInput: String) -> GoalLevel {
        let text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        return identifyGoalLevel(corpus: text.lowercased(), original: text)
    }

    static func productDomain(fromEngineCategory category: String) -> ProductDomain {
        let mapped = ResultClarificationConvergence.productDomain(for: category)
        return ProductDomain(rawValue: mapped) ?? .lifeDirection
    }

    static func engineCategory(for domain: ProductDomain, corpus: String = "") -> String {
        let c = corpus.lowercased()
        if matches(c, any: ["学编程", "编程", "写代码", "学代码", "前端", "后端", "学ai", "练口语",
                            "学画画", "学钢琴", "学游泳", "学做饭", "学外语", "学日语"]) {
            return "技能"
        }
        if matches(c, any: ["变强"]) { return "技能" }
        if matches(c, any: ["变优秀", "进步", "提升自己"]) { return "学习" }
        if matches(c, any: ["突破瓶颈"]) { return "职业" }
        if matches(c, any: ["考个证", "考几个证", "多考几个证", "补几个证", "拿证", "考证", "考证书"]) {
            return "考试"
        }
        if matches(c, any: ["电商", "跨境电商", "做电商"]) {
            return "事业"
        }
        if matches(c, any: ["咨询顾问", "做咨询", "咨询服务"]) {
            return "事业"
        }
        switch domain {
        case .wealthCareer: return "财富"
        case .career: return "职业"
        case .exam: return "考试"
        case .learning: return "学习"
        case .health: return "健康"
        case .dating: return "恋爱"
        case .family: return "家庭"
        case .social: return "社交"
        case .emotion: return "情绪"
        case .lifestyle: return "健康"
        case .creation: return "内容创作"
        case .housing: return "财富"
        case .travel: return "财富"
        case .influence: return "内容创作"
        case .lifeDirection: return "人生方向"
        }
    }

    static func isDirectionBranch(candidates: [String], userInput: String) -> Bool {
        ResultClarificationGoalStructure.isDirectionBranch(candidates: candidates, userInput: userInput)
    }

    static func isComponentNode(candidates: [String], userInput: String) -> Bool {
        guard candidates.count >= 2 else { return false }
        return !isDirectionBranch(candidates: candidates, userInput: userInput)
    }

    static func resolveInteractionNode(
        candidates: [String],
        userInput: String,
        goalType: GoalType
    ) -> InteractionNode? {
        resolveInteractionNode(
            candidates: candidates,
            userInput: userInput,
            goalType: goalType,
            goalLevel: mapGoalTypeToLevel(goalType),
            corpus: userInput.lowercased()
        )
    }

    static func containsForbiddenOutput(_ text: String) -> Bool {
        let lower = text.lowercased()
        return forbiddenOutputTerms.contains { lower.localizedCaseInsensitiveContains($0.lowercased()) }
    }

    static func containsVagueResult(_ text: String) -> Bool {
        let lower = text.lowercased()
        return vagueResultTerms.contains { lower == $0 || lower.hasSuffix($0) }
    }

    static func sanitizeReply(_ reply: String) -> String {
        guard containsForbiddenOutput(reply) else { return reply }
        return "请从当前选项继续选择，把愿望收敛成可验证的结果。"
    }

    /// Rule 5/6/7：获取追问选项（手段/情绪/困境）
    static func followUpOptions(for userInput: String) -> [String] {
        evaluate(userInput: userInput).followUpOptions
    }

    // MARK: - Rule 1 · Domain identification

    private static func identifyDomain(corpus: String, original: String) -> ProductDomain {
        if isMixedGoal(corpus) {
            if corpus.contains("创业") && corpus.contains("害怕") { return .emotion }
            if corpus.contains("创业") || corpus.contains("赚钱") { return .wealthCareer }
            if corpus.contains("考研") || corpus.contains("考公") || corpus.contains("考编") { return .exam }
            if corpus.contains("结婚") || corpus.contains("恋爱") { return .dating }
            if corpus.contains("辞职") { return .career }
            if corpus.contains("读博") && corpus.contains("工作") { return .learning }
            if corpus.contains("出国") || corpus.contains("留学") { return .learning }
            if corpus.contains("父母") || corpus.contains("陪") { return .family }
            return .emotion
        }
        if matches(corpus, any: ["国奖", "国家奖学金", "奖学金", "保研", "论文", "读书", "学历", "学习"]) {
            return .learning
        }
        if matches(corpus, any: ["脱单", "找对象", "相亲", "恋爱", "结婚", "对象", "脱单", "伴侣", "改善关系"]) {
            return .dating
        }
        if matches(corpus, any: ["买房", "购房", "拥有自己的房子", "租房", "搬家", "装修", "居住环境",
                                   "自己的空间", "独立空间", "属于自己的空间"]) {
            return .housing
        }
        if matches(corpus, any: ["移民", "绿卡", "换国籍", "加拿大", "澳洲移民"]) && !corpus.contains("旅游") {
            return .lifeDirection
        }
        if matches(corpus, any: ["百万粉", "万粉", "粉丝", "博主", "网红", "个人品牌", "影响力", "ip"]) {
            return .influence
        }
        if matches(corpus, any: ["健身", "减肥", "减到", "瘦到", "运动", "睡眠", "健康", "kg", "体重",
                                   "失眠", "睡不着", "入睡困难"]) {
            return .health
        }
        if matches(corpus, any: ["cpa", "教资", "法考", "雅思", "托福", "四六级", "考证", "考公", "考研", "考编", "国考", "省考", "证书", "上岸",
                                   "考个证", "考几个证", "多考几个证", "补几个证", "拿证",
                                   "体制", "铁饭碗", "体制内", "公职", "公务员", "编制", "考进去", "进体制", "进入体制", "成功录取", "录取"]) {
            return .exam
        }
        if matches(corpus, any: ["变强"]) { return .learning }
        if matches(corpus, any: ["变优秀", "进步", "提升自己", "突破瓶颈"]) { return .learning }
        if matches(corpus, any: ["学编程", "编程", "写代码", "学代码", "前端", "后端", "数据分析"]) {
            return .learning
        }
        if matches(corpus, any: ["财务自由", "财富自由", "经济自由", "职业自由", "时间自由", "人身自由"]) {
            return .wealthCareer
        }
        if matches(corpus, any: ["副业", "创业", "做生意", "开店", "搞钱", "电商", "跨境电商", "做电商", "创业成功"]) {
            return .wealthCareer
        }
        if matches(corpus, any: ["咨询顾问", "做咨询", "咨询服务", "自由摄影师", "自由撰稿人", "做跨境"]) {
            return .career
        }
        if corpus.contains("成为") && matches(corpus, any: ["教师", "律师", "医生", "教练", "程序员", "摄影师", "心理咨询师"]) {
            return .career
        }
        if matches(corpus, any: ["写作", "内容", "视频", "短视频", "自媒体", "出版", "小红书", "抖音", "b站"]) {
            return .creation
        }
        if matches(corpus, any: ["赚钱", "存款", "存到", "月入", "年入"]) {
            return .wealthCareer
        }
        if matches(corpus, any: ["落户", "户口", "积分落户"]) {
            return .housing
        }
        if matches(corpus, any: ["父母", "孩子", "亲子", "家庭", "家人", "婆媳"]) {
            return .family
        }
        if matches(corpus, any: ["社恐", "人脉", "朋友", "社交", "人情世故"]) {
            return .social
        }
        if matches(corpus, any: ["为钱发愁", "钱发愁", "不再为钱", "发愁"]) && corpus.contains("钱") {
            return .wealthCareer
        }
        if matches(corpus, any: ["有资格选择", "选择权", "掌控人生", "停止漂泊", "活得像个人", "被认真对待"]) {
            return .wealthCareer
        }
        if matches(corpus, any: ["焦虑", "内耗", "委屈", "情绪", "边界", "害怕", "迷茫", "抑郁", "崩溃",
                                   "安全感", "失望", "压力", "压力大", "压力很大", "不够好", "一无是处", "被看见",
                                   "讨好", "自我怀疑", "被比较", "稳定的内核", "内核", "说不", "被尊重", "值得被尊重",
                                   "有尊严", "活得有尊严", "不再害怕", "让父母放心", "让父母",
                                   "孤独", "羞耻", "被忽视", "被pua", "pua"]) {
            return .emotion
        }
        if corpus.contains("不想") && matches(corpus, any: ["失眠", "孤独", "羞耻", "忽视", "pua", "比较", "被比较", "被忽视"]) {
            return .emotion
        }
        if matches(corpus, any: ["底气", "尊严", "看得起", "被看得起", "证明自己", "父母放心"]) {
            return .emotion
        }
        if matches(corpus, any: ["自己的事业", "属于自己的事业", "拥有事业"]) {
            return .wealthCareer
        }
        if matches(corpus, any: ["骄傲", "不想像", "不像这样"]) {
            return .emotion
        }
        if matches(corpus, any: ["翻身", "逆袭"]) {
            return .wealthCareer
        }
        if matches(corpus, any: ["不再平庸", "不平庸"]) {
            return .lifeDirection
        }
        if matches(corpus, any: ["有所成就", "做点什么"]) {
            return .wealthCareer
        }
        if matches(corpus, any: ["变强", "变优秀", "过得更好", "想进步", "突破瓶颈"]) {
            return .lifeDirection
        }
        if matches(corpus, any: ["稳定下来", "更自律", "提升自己"]) {
            return .lifeDirection
        }
        if matches(corpus, any: ["撰稿", "自由撰稿", "自由写作"]) {
            return .creation
        }
        if matches(corpus, any: ["后悔", "反复后悔"]) {
            return .emotion
        }
        if matches(corpus, any: ["作息", "自律", "生活规律", "精致生活", "生活更规律", "生活方式", "节奏", "自己的节奏"]) {
            return .lifestyle
        }
        if matches(corpus, any: ["旅行", "旅游", "环游", "极光", "出国玩"]) {
            return .travel
        }
        if matches(corpus, any: ["工作", "升职", "转行", "职业", "上班", "失业", "产品经理", "程序员", "律师", "医生", "赛道"]) {
            return .career
        }
        if corpus.contains("成为") && matches(corpus, any: ["可靠", "靠谱", "自律", "厉害", "优秀", "温柔"]) {
            return .social
        }
        if matches(corpus, any: ["我想自由", "想要自由", "更自由", "活得更自由"]) {
            return .wealthCareer
        }
        if matches(corpus, any: ["迷茫", "不知道", "人生方向", "命运", "有意义"]) {
            return .lifeDirection
        }
        if corpus.contains("成功") && !corpus.contains("怕") && !corpus.contains("又怕")
            && !corpus.contains("国考") && !corpus.contains("省考") && !corpus.contains("考研") && !corpus.contains("录取") {
            return .wealthCareer
        }
        if corpus.contains("自由") && !corpus.contains("财务") && !corpus.contains("财富") {
            return .wealthCareer
        }

        if let anchor = ResultClarificationSemanticAnchor.resolve(userInput: original) {
            return ProductDomain(rawValue: anchor.domain)
                ?? productDomain(fromEngineCategory: anchor.engineCategory)
        }
        return .lifeDirection
    }

    // MARK: - Rule 2 · Goal level

    private static func identifyGoalLevel(corpus: String, original: String) -> GoalLevel {
        if isMixedGoal(corpus) { return .dilemma }
        if isDilemmaGoal(corpus) { return .dilemma }
        if isVisionGoal(corpus) { return .vision }
        if isEmotionGoal(corpus) { return .emotion }
        if isMeansGoal(corpus) { return .means }
        if isTargetGoal(corpus) { return .target }
        if isGenericCertificateIntent(corpus) { return .direction }
        if isResultGoal(corpus) { return .result }
        if isDirectionGoal(corpus) { return .direction }

        let legacy = ResultClarificationGoalStructure.detect(userInput: original)
        switch legacy {
        case .detail: return .result
        case .target: return .target
        case .direction: return .direction
        }
    }

    private static func isDilemmaGoal(_ corpus: String) -> Bool {
        if isMixedGoal(corpus) { return true }
        let markers = ["失业", "欠债", "负债", "失恋", "被裁", "破产", "离婚", "分手", "没钱了", "走投无路"]
        return markers.contains { corpus.contains($0) }
    }

    private static func isMixedGoal(_ corpus: String) -> Bool {
        if corpus.contains("出国") && (corpus.contains("父母") || corpus.contains("陪")) { return true }
        if corpus.contains("读博") && corpus.contains("工作") { return true }
        if corpus.contains("赚钱") && corpus.contains("考研") { return true }
        if corpus.contains("结婚") && corpus.contains("不想") && corpus.contains("恋爱") { return true }
        if corpus.contains("辞职") && (corpus.contains("不知道") || corpus.contains("干嘛") || corpus.contains("干啥")) {
            return true
        }
        if corpus.contains("创业") && corpus.contains("害怕") { return true }
        if corpus.contains("成功") && (corpus.contains("怕") || corpus.contains("又怕")) { return true }
        if corpus.contains("认可") && corpus.contains("不想") && corpus.contains("迎合") { return true }
        if corpus.contains("努力") && corpus.contains("躺平") { return true }
        if corpus.contains("但是") || corpus.contains("但又") || corpus.contains("又怕") || corpus.contains("又想") {
            let goals = ["赚钱", "考研", "考公", "结婚", "恋爱", "辞职", "创业", "成功", "努力", "认可"]
            let hit = goals.filter { corpus.contains($0) }.count
            if hit >= 1 && (corpus.contains("怕") || corpus.contains("不想") || corpus.contains("躺平") || corpus.contains("迎合")) {
                return true
            }
            if hit >= 2 { return true }
        }
        return false
    }

    private static func isEmotionGoal(_ corpus: String) -> Bool {
        let markers = [
            "委屈", "焦虑", "内耗", "情绪", "边界", "自信", "不开心", "抑郁", "压力", "自卑",
            "讨好", "不敢拒绝", "总是忍", "心累", "崩溃", "缺乏安全感", "被忽视", "自我怀疑",
            "玻璃心", "敏感", "不想总是", "不想再", "讨厌自己", "害怕失败", "害怕", "迷茫",
            "比较", "内耗", "底气", "尊严", "看得起", "被看得起", "有资格", "父母放心",
            "让父母", "不再焦虑", "害怕未来", "证明自己", "选择权", "活得有尊严", "活得有",
            "不像这样", "不想这样", "被尊重", "安全感", "不够好", "失望", "压力大", "一无是处", "被看见",
            "失眠", "孤独", "羞耻", "pua", "被pua", "后悔", "反复后悔",
        ]
        guard markers.contains(where: { corpus.contains($0) }) else { return false }
        if corpus.contains("选择") && corpus.contains("人生") { return false }
        if corpus.contains("真正的选择权") || (corpus.contains("选择权") && corpus.contains("真正")) { return false }
        if corpus.contains("活得有意义") || (corpus.contains("有意义") && corpus.contains("活")) { return false }
        if corpus.range(of: #"\d+"#, options: .regularExpression) != nil { return false }
        let concrete = ["成为", "考上", "减到", "存到", "达到", "获得", "完成", "万", "kg"]
        if concrete.contains(where: { corpus.contains($0) }) && !corpus.contains("迷茫") { return false }
        return true
    }

    private static func isMeansGoal(_ corpus: String) -> Bool {
        if corpus.contains("创业成功") || corpus.contains("做咨询顾问") || corpus.contains("做跨境电商") {
            return false
        }
        if corpus.contains("我要学编程") { return false }
        let markers = [
            "考证", "考个证", "考证书", "学英语", "学编程", "做自媒体", "练口语", "写内容", "做咨询",
            "做电商", "学外语", "做短视频", "做内容", "写东西",
        ]
        if markers.contains(where: { corpus.contains($0) }) { return true }
        if corpus.contains("自媒体") && corpus.contains("赚") { return true }
        if corpus.contains("副业") && !corpus.contains("月入") && corpus.range(of: #"\d+"#, options: .regularExpression) == nil {
            return corpus.contains("做") || corpus.contains("想")
        }
        return false
    }

    private static func isResultGoal(_ corpus: String) -> Bool {
        if ResultClarificationGoalStructure.detect(userInput: corpus) == .detail { return true }
        let markers = ["减到", "存到", "存够", "达到", "雅思", "托福", "分到", "万", "kg", "公斤", "上岸"]
        if markers.contains(where: { corpus.contains($0) }) { return true }
        if corpus.range(of: #"\d+"#, options: .regularExpression) != nil {
            return corpus.contains("分") || corpus.contains("万") || corpus.contains("kg")
                || corpus.contains("公斤") || corpus.contains("雅思") || corpus.contains("到")
        }
        return false
    }

    private static func isVisionGoal(_ corpus: String) -> Bool {
        if corpus.contains("创业成功") { return false }
        if matches(corpus, any: ["财务自由", "财富自由", "实现财务自由", "实现财富自由"]) {
            return false
        }
        let markers = [
            "改变命运", "改变人生", "逆袭", "活出精彩", "理想人生", "有意义",
            "人生赢家", "光宗耀祖", "衣锦还乡", "影响世界", "伟大", "自由",
            "活得有意义", "有出息", "被认可", "找到方向", "不知道怎么办",
            "翻身", "骄傲", "自己的事业", "拥有事业", "不想像", "不像这样",
            "掌控人生", "停止漂泊", "拥有选择权", "有资格选择", "有底气",
            "证明自己", "活得有尊严", "不再害怕未来",
        ]
        guard markers.contains(where: { corpus.contains($0) }) else {
            if corpus == "成功" || (corpus.contains("成功") && corpus.count <= 8) {
                return !ResultClarificationGoalLadder.isDirectionExpression(corpus)
                    && !ResultClarificationGoalLadder.isResultExpression(corpus)
            }
            return false
        }
        if isEmotionGoal(corpus) && corpus.contains("迷茫") { return false }
        let concrete = ["成为", "考上", "减到", "存到", "万", "kg", "7分"]
        if concrete.contains(where: { corpus.contains($0) }) { return false }
        return true
    }

    private static func isDirectionGoal(_ corpus: String) -> Bool {
        let markers = [
            "赚钱", "创业", "做副业", "自由职业", "做生意", "搞钱", "财务自由",
            "财富自由", "副业", "开店", "我要学编程", "考个证", "考几个证",
        ]
        return markers.contains { corpus.contains($0) }
    }

    private static func isTargetGoal(_ corpus: String) -> Bool {
        let markers = [
            "考公", "考研", "考编", "买房", "结婚", "成为", "拿国奖", "国奖",
            "上岸", "脱单", "移民", "出版", "考cpa", "考教资",
            "财务自由", "财富自由", "实现财务自由", "创业成功",
            "咨询顾问", "跨境电商", "自由摄影", "自由撰稿", "短视频博主",
            "开咖啡店", "开花店",
        ]
        if markers.contains(where: { corpus.contains($0) }) { return true }
        if corpus.contains("成为") || corpus.contains("想当") || corpus.contains("想做") {
            return !isMeansGoal(corpus)
        }
        return false
    }

    private static func isGenericCertificateIntent(_ corpus: String) -> Bool {
        let markers = [
            "考证", "考个证", "拿证", "考证书", "多考几个证", "补几个证", "考几个证",
            "先把证考", "该考的证", "有用的证", "职业资格证", "技能证书", "语言证书",
            "考编制", "考个有用的证", "系统考证", "防身", "先考证", "把该考的证",
        ]
        guard markers.contains(where: { corpus.contains($0) }) else { return false }
        let specific = ["教资", "法考", "cpa", "雅思", "托福", "四级", "六级", "考研", "国考"]
        return !specific.contains(where: { corpus.contains($0) })
    }

    // MARK: - Rule 3/4 · Interaction nodes

    private static func resolveInteractionNode(
        candidates: [String],
        userInput: String,
        goalType: GoalType,
        goalLevel: GoalLevel,
        corpus: String
    ) -> InteractionNode? {
        if goalLevel == .means || goalLevel == .emotion || goalLevel == .dilemma {
            return nil
        }

        if matches(corpus, any: ["考公", "考编"]) {
            return .directionBranch
        }
        if matches(corpus, any: ["考研"]) && !corpus.contains("还是") {
            return .directionBranch
        }
        if matches(corpus, any: ["创业", "自由职业", "做短视频", "做自媒体"]) && goalLevel != .result {
            return .directionBranch
        }
        if matches(corpus, any: ["成为"]) && matches(corpus, any: ["教练", "律师", "医生", "程序员", "教师", "健身"]) {
            return .componentNode
        }

        switch goalType {
        case .emotionGoal:
            return .componentNode
        case .visionGoal, .directionGoal:
            return candidates.count >= 2 && isDirectionBranch(candidates: candidates, userInput: userInput)
                ? .directionBranch : nil
        case .targetGoal:
            return isDirectionBranch(candidates: candidates, userInput: userInput)
                ? .directionBranch : .componentNode
        case .detailGoal:
            return nil
        }
    }

    // MARK: - Rule 5/6/7 · Follow-ups

    private struct FollowUp {
        let kind: FollowUpKind
        let options: [String]
    }

    private static func resolveFollowUp(corpus: String, level: GoalLevel) -> FollowUp? {
        if isMixedGoal(corpus) {
            return resolveMixedFollowUp(corpus: corpus)
        }

        switch level {
        case .means:
            if corpus.contains("考证") || corpus.contains("考证书") || corpus.contains("考个证") {
                return FollowUp(kind: .meansToResult, options: ["求职", "升职", "转行", "持证上岗"])
            }
            if corpus.contains("英语") || corpus.contains("口语") {
                return FollowUp(kind: .meansToResult, options: ["考试", "工作", "出国", "日常交流"])
            }
            if corpus.contains("自媒体") || corpus.contains("短视频") || corpus.contains("写内容") || corpus.contains("写东西") {
                return FollowUp(kind: .meansToResult, options: ["赚钱", "打造品牌", "获得影响力", "兴趣分享"])
            }
            if corpus.contains("编程") {
                return FollowUp(kind: .meansToResult, options: ["转行", "副业", "工作", "做产品"])
            }
            if corpus.contains("副业") {
                return FollowUp(kind: .meansToResult, options: ["增加收入", "验证方向", "转全职", "积累客户"])
            }
            if corpus.contains("电商") {
                return FollowUp(kind: .meansToResult, options: ["增加收入", "开店", "选品", "稳定成交", "店铺运营"])
            }
            if corpus.contains("咨询") {
                return FollowUp(kind: .meansToResult, options: ["获得收入", "第一个客户", "专业口碑", "建立口碑"])
            }
            return FollowUp(kind: .meansToResult, options: ["求职", "升职", "转行", "获得收入"])

        case .emotion:
            if corpus.contains("底气") {
                return FollowUp(kind: .emotionToResult, options: ["经济上的底气", "能力上的底气", "社交上的底气", "情感上的底气"])
            }
            if corpus.contains("尊严") || corpus.contains("活得有尊严") {
                return FollowUp(kind: .emotionToResult, options: ["经济独立带来的尊严", "能力成长带来的尊严", "关系地位带来的尊严", "自我认可带来的尊严"])
            }
            if corpus.contains("看得起") || corpus.contains("被看得起") || corpus.contains("被尊重") {
                return FollowUp(kind: .emotionToResult, options: ["经济成就被认可", "专业能力被认可", "社会地位被认可", "自我价值被认可"])
            }
            if corpus.contains("翻身") || corpus.contains("逆袭") {
                return FollowUp(kind: .emotionToResult, options: ["经济翻身", "职业翻身", "学业翻身", "生活品质翻身"])
            }
            if corpus.contains("选择权") {
                return FollowUp(kind: .emotionToResult, options: ["经济选择权", "职业选择权", "生活地点选择权", "时间自主权"])
            }
            if corpus.contains("证明自己") {
                return FollowUp(kind: .emotionToResult, options: ["用成绩证明", "用收入证明", "用能力证明", "用作品证明"])
            }
            if corpus.contains("有资格拒绝") || corpus.contains("拒绝别人") {
                return FollowUp(kind: .emotionToResult, options: ["工作关系中能拒绝", "家庭关系中能拒绝", "社交关系中能拒绝", "建立清晰边界"])
            }
            if corpus.contains("父母放心") || corpus.contains("让父母") || corpus.contains("父母骄傲") {
                return FollowUp(kind: .emotionToResult, options: ["稳定收入让父母放心", "健康生活让父母放心", "稳定关系让父母放心", "明确方向让父母放心"])
            }
            if corpus.contains("不再焦虑") || corpus.contains("不焦虑") {
                return FollowUp(kind: .emotionToResult, options: ["焦虑明显减少", "重大事项前不焦虑", "日常决策不焦虑", "经济层面不焦虑"])
            }
            if corpus.contains("害怕未来") || corpus.contains("不再害怕") {
                return FollowUp(kind: .emotionToResult, options: ["有稳定收入来源", "有明确职业路径", "有应急储备", "有可行Plan B"])
            }
            if corpus.contains("不想") && (corpus.contains("这样") || corpus.contains("像这样")) {
                return FollowUp(kind: .emotionToResult, options: ["改变工作状态", "改变生活状态", "改变关系状态", "改变财务状态"])
            }
            if corpus.contains("委屈") || corpus.contains("讨好") {
                return FollowUp(kind: .emotionToResult, options: ["能表达需求", "能拒绝别人", "建立边界", "减少讨好"])
            }
            if corpus.contains("害怕") || corpus.contains("失败") {
                return FollowUp(kind: .emotionToResult, options: ["提高行动力", "提高尝试次数", "减少回避", "完成小目标"])
            }
            if corpus.contains("迷茫") || corpus.contains("不知道") {
                return FollowUp(kind: .emotionToResult, options: ["缩小选择范围", "明确一个主目标", "完成一次小验证", "重新描述目标"])
            }
            if corpus.contains("总在比较") {
                return FollowUp(kind: .emotionToResult, options: ["减少比较", "专注自我目标", "关注个人进度", "情绪更稳定"])
            }
            if corpus.contains("内耗") || corpus.contains("比较") {
                return FollowUp(kind: .emotionToResult, options: ["减少反刍", "情绪稳定", "建立边界", "回到行动"])
            }
            if corpus.contains("不稳定") {
                return FollowUp(kind: .emotionToResult, options: ["情绪更稳定", "建立情绪记录", "恢复日常节奏", "恢复情绪状态"])
            }
            if corpus.contains("焦虑") {
                return FollowUp(kind: .emotionToResult, options: ["焦虑明显下降", "情绪更稳定", "恢复日常节奏", "回到行动"])
            }
            if corpus.contains("自信") || corpus.contains("自卑") {
                return FollowUp(kind: .emotionToResult, options: ["提升自信", "自我接纳", "完成小目标", "主动表达"])
            }
            if corpus.contains("安全感") || corpus.contains("没有安全感") {
                return FollowUp(kind: .emotionToResult, options: ["经济安全感", "关系安全感", "健康安全感", "情绪安全感"])
            }
            if corpus.contains("不够好") || corpus.contains("一无是处") {
                return FollowUp(kind: .emotionToResult, options: ["能力被证明", "收入被证明", "关系被认可", "自我接纳提升"])
            }
            if corpus.contains("失望") {
                return FollowUp(kind: .emotionToResult, options: ["重建自我期待", "完成一个小目标", "获得外界认可", "调整比较标准"])
            }
            if corpus.contains("压力大") || corpus.contains("压力很") {
                return FollowUp(kind: .emotionToResult, options: ["压力明显下降", "工作压强可控", "生活节奏可控", "经济压力可控"])
            }
            if corpus.contains("被看见") {
                return FollowUp(kind: .emotionToResult, options: ["作品被看见", "能力被看见", "成绩被看见", "价值被看见"])
            }
            if corpus.contains("讨好") || corpus.contains("讨好型") {
                return FollowUp(kind: .emotionToResult, options: ["能表达需求", "能拒绝别人", "建立边界", "减少讨好"])
            }
            if corpus.contains("自我怀疑") {
                return FollowUp(kind: .emotionToResult, options: ["减少自我否定", "完成小目标验证", "获得外界反馈", "建立自我认可"])
            }
            if corpus.contains("比较") || corpus.contains("被比较") {
                return FollowUp(kind: .emotionToResult, options: ["减少比较", "专注自我目标", "情绪稳定", "回到个人节奏"])
            }
            if corpus.contains("稳定的内核") || corpus.contains("内核") {
                return FollowUp(kind: .emotionToResult, options: ["情绪更稳定", "决策更坚定", "边界更清晰", "自我认可更强"])
            }
            if corpus.contains("说不") || corpus.contains("拒绝") {
                return FollowUp(kind: .emotionToResult, options: ["工作关系中能拒绝", "家庭关系中能拒绝", "社交关系中能拒绝", "建立清晰边界"])
            }
            return FollowUp(kind: .emotionToResult, options: ["情绪稳定", "建立边界", "回到行动", "完成小目标"])

        case .direction:
            if corpus.contains("我要学编程") {
                return FollowUp(kind: .meansToResult, options: ["前端开发", "后端开发", "数据分析", "全栈开发"])
            }
            if matches(corpus, any: ["考个证", "考几个证", "多考几个证", "补几个证"]) {
                return FollowUp(kind: .meansToResult, options: ["职业资格证", "语言证书", "技能证书", "行业证书"])
            }
            if corpus.contains("变强") || corpus.contains("变优秀") || corpus.contains("突破瓶颈") {
                return FollowUp(kind: .meansToResult, options: ["身体更强", "专业能力更强", "赚钱能力更强", "心理素质更强"])
            }
            if corpus.contains("自由") {
                return FollowUp(kind: .meansToResult, options: ["财务自由", "时间自由", "职业自由", "地点自由"])
            }
            if corpus.contains("成功") && !ResultClarificationGoalLadder.isDirectionExpression(corpus)
                && !ResultClarificationGoalLadder.isResultExpression(corpus) {
                return FollowUp(kind: .meansToResult, options: ResultClarificationGoalLadder.visionToDirectionOptions)
            }
            if matches(corpus, any: ["翻身", "逆袭"]) {
                return FollowUp(kind: .meansToResult, options: ResultClarificationGoalLadder.visionToDirectionOptions)
            }
            if isMoneyDirectionConfusion(corpus) {
                return FollowUp(kind: .meansToResult, options: moneyDirectionOptions)
            }
            if corpus.contains("搞钱") || corpus.contains("赚钱") {
                return FollowUp(kind: .meansToResult, options: ["副业收入", "主业涨薪", "创业收入", "稳定现金流"])
            }
            if corpus.contains("落户") || corpus.contains("户口") {
                return FollowUp(kind: .meansToResult, options: ["工作落户", "积分落户", "购房落户", "人才引进落户"])
            }
            return nil

        case .dilemma:
            if corpus.contains("失业") || corpus.contains("被裁") {
                return FollowUp(kind: .dilemmaToGoal, options: ["找到工作", "获得收入", "转行", "提升技能"])
            }
            if corpus.contains("欠债") || corpus.contains("负债") {
                return FollowUp(kind: .dilemmaToGoal, options: ["还清债务", "增加收入", "减少支出", "协商还款"])
            }
            if corpus.contains("失恋") || corpus.contains("分手") {
                return FollowUp(kind: .dilemmaToGoal, options: ["情绪恢复", "重建生活", "认识新对象", "明确择偶标准"])
            }
            return FollowUp(kind: .dilemmaToGoal, options: ["恢复稳定", "获得收入", "明确下一步", "重建生活"])

        case .vision:
            if corpus.contains("底气") {
                return FollowUp(kind: .emotionToResult, options: ["经济上的底气", "能力上的底气", "社交上的底气", "情感上的底气"])
            }
            if corpus.contains("自己的事业") || corpus.contains("拥有事业") {
                return FollowUp(kind: .emotionToResult, options: ["稳定盈利的事业", "个人品牌事业", "技术型事业", "服务型事业"])
            }
            return FollowUp(kind: .emotionToResult, options: ResultClarificationGoalLadder.visionToDirectionOptions)

        default:
            return nil
        }
    }

    private static func resolveMixedFollowUp(corpus: String) -> FollowUp {
        if corpus.contains("读博") && corpus.contains("工作") {
            return FollowUp(kind: .dilemmaToGoal, options: ["先完成读博", "先稳定工作", "边工作边读博", "重新选择主路径"])
        }
        if corpus.contains("赚钱") && corpus.contains("考研") {
            return FollowUp(kind: .dilemmaToGoal, options: ["先确定近一年主目标", "以考研为主收入补充", "以赚钱为主考研暂缓", "分阶段推进两件事"])
        }
        if corpus.contains("结婚") && corpus.contains("不想") && corpus.contains("恋爱") {
            return FollowUp(kind: .dilemmaToGoal, options: ["进入婚姻关系", "改善恋爱关系", "明确择偶后再决定", "暂时放下感情目标"])
        }
        if corpus.contains("辞职") && (corpus.contains("不知道") || corpus.contains("干嘛") || corpus.contains("干啥")) {
            return FollowUp(kind: .dilemmaToGoal, options: ["找到下一份工作", "先确定转行方向", "过渡收入方案", "休息调整后再找"])
        }
        if corpus.contains("创业") && corpus.contains("害怕") {
            return FollowUp(kind: .dilemmaToGoal, options: ["先小规模验证创业", "先保住主业再创业", "暂停创业先积累", "重新定义创业目标"])
        }
        if corpus.contains("成功") && (corpus.contains("怕") || corpus.contains("又怕")) {
            return FollowUp(kind: .dilemmaToGoal, options: ["低调达成目标", "公开获得认可", "先小范围验证", "重新定义成功标准"])
        }
        if corpus.contains("认可") && corpus.contains("不想") && corpus.contains("迎合") {
            return FollowUp(kind: .dilemmaToGoal, options: ["保持真实被认可", "适度调整获得认可", "换圈子获得认可", "先自我认可"])
        }
        if corpus.contains("努力") && corpus.contains("躺平") {
            return FollowUp(kind: .dilemmaToGoal, options: ["设定可持续节奏", "先休息再冲刺", "降低目标强度", "重新定义努力标准"])
        }
        if corpus.contains("读博") && corpus.contains("工作") {
            return FollowUp(kind: .dilemmaToGoal, options: ["以读博为主暂缓工作", "以工作为主在职读博", "先工作再读博", "先读博再工作"])
        }
        return FollowUp(kind: .dilemmaToGoal, options: ["确定当前更优先的目标", "拆分两个目标顺序", "放弃其一", "重新描述目标"])
    }

    // MARK: - Mapping helpers (continued below)

    private static let moneyDirectionOptions = [
        "主业提收方向",
        "低风险副业方向",
        "技能变现方向",
        "小生意/产品方向",
    ]

    private static func isMoneyDirectionConfusion(_ corpus: String) -> Bool {
        let c = corpus.lowercased()
        let hasMoneyIntent = c.contains("赚钱") || c.contains("搞钱") || c.contains("挣钱") || c.contains("赚到钱")
            || c.contains("副业") || c.contains("收入") || c.contains("提收") || c.contains("涨薪")
            || c.contains("月入") || c.contains("月薪") || c.contains("变现")
        let hasDirectionGap = c.contains("不知道") || c.contains("没方向") || c.contains("没有方向")
            || c.contains("不知道做什么") || c.contains("不知道干什么") || c.contains("不知道做啥")
            || c.contains("不知做什么") || c.contains("不知做啥") || c.contains("没思路")
            || c.contains("不知道选") || c.contains("选什么方向") || c.contains("不会选")
        return hasMoneyIntent && hasDirectionGap
    }

    private static func mapGoalLevelToType(_ level: GoalLevel) -> GoalType {
        switch level {
        case .vision: return .visionGoal
        case .direction, .means, .dilemma: return .directionGoal
        case .target: return .targetGoal
        case .result: return .detailGoal
        case .emotion: return .emotionGoal
        }
    }

    private static func mapGoalTypeToLevel(_ type: GoalType) -> GoalLevel {
        switch type {
        case .visionGoal: return .vision
        case .directionGoal: return .direction
        case .targetGoal: return .target
        case .detailGoal: return .result
        case .emotionGoal: return .emotion
        }
    }

    /// 公开：剥离「我想/我要」后的目标短语
    static func strippedLabel(from input: String) -> String {
        strippedGoalLabel(from: input)
    }

    /// 抽象/情绪/愿景表达（案例库未必覆盖）
    static func containsAbstractExpression(_ input: String) -> Bool {
        let corpus = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let markers = [
            "底气", "尊严", "翻身", "看得起", "被看得起", "选择权", "证明自己",
            "有资格", "父母骄傲", "让父母", "父母放心", "不再焦虑", "害怕未来",
            "不想这样", "不像这样", "自己的事业", "活得有", "有出息", "被认可",
            "活得有意义", "活出", "逆袭", "光宗耀祖", "安全感", "不够好", "失望",
            "压力大", "一无是处", "被看见", "变强", "突破瓶颈", "有所成就", "变优秀",
            "提升自己", "过得更好", "更自律", "稳定下来", "反复后悔", "不想再后悔",
        ]
        return markers.contains { corpus.contains($0) }
    }

    private static func strippedGoalLabel(from input: String) -> String {
        var s = input.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望", "目标是", "计划"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s.isEmpty ? input : s
    }

    private static func buildReason(
        domain: ProductDomain,
        level: GoalLevel,
        node: InteractionNode?,
        followUp: FollowUp?
    ) -> String {
        var parts = ["Rule1 领域=\(domain.rawValue)", "Rule2 层级=\(level.rawValue)"]
        if let node { parts.append("Rule3/4 节点=\(node.rawValue)") }
        if let followUp { parts.append("Rule5-7 追问=\(followUp.kind.rawValue)") }
        return parts.joined(separator: " · ")
    }

    private static func matches(_ corpus: String, any terms: [String]) -> Bool {
        terms.contains { corpus.contains($0.lowercased()) }
    }

    private static func mapLegacyKind(
        _ kind: ResultClarificationGoalStructure.Kind,
        userInput: String,
        domain: String,
        prefix: String
    ) -> Outcome {
        let label = strippedGoalLabel(from: userInput)
        var classification = ResultClarificationClassifier.Classification(originalInput: userInput)
        if !domain.isEmpty {
            classification.primaryCategory = domain
        }
        ResultClarificationGoalStructure.apply(to: &classification)
        let candidates = classification.candidateResults

        switch kind {
        case .detail:
            return Outcome(
                goalType: .detailGoal,
                interactionNode: nil,
                label: label,
                reason: "\(prefix)：细节型"
            )
        case .target:
            let node = resolveInteractionNode(
                candidates: candidates,
                userInput: userInput,
                goalType: .targetGoal,
                goalLevel: .target,
                corpus: userInput.lowercased()
            )
            return Outcome(
                goalType: .targetGoal,
                interactionNode: node,
                label: label,
                reason: "\(prefix)：目标型"
            )
        case .direction:
            let node = resolveInteractionNode(
                candidates: candidates,
                userInput: userInput,
                goalType: .directionGoal,
                goalLevel: .direction,
                corpus: userInput.lowercased()
            )
            return Outcome(
                goalType: .directionGoal,
                interactionNode: node,
                label: label,
                reason: "\(prefix)：方向型"
            )
        }
    }

    private static func emotionLabel(from text: String) -> String {
        let corpus = text.lowercased()
        if corpus.contains("边界") || corpus.contains("委屈") || corpus.contains("不敢拒绝") {
            return "建立健康边界"
        }
        if corpus.contains("自信") || corpus.contains("自卑") || corpus.contains("自我怀疑") {
            return "提升自信与自我接纳"
        }
        if corpus.contains("情绪") || corpus.contains("稳定") || corpus.contains("内耗") {
            return "情绪稳定与自我接纳"
        }
        return strippedGoalLabel(from: text)
    }

    private static func visionLabel(from text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count <= 12 { return trimmed }
        return String(trimmed.prefix(12)) + "…"
    }
}
