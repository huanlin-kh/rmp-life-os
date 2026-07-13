//
//  ResultClarificationSemanticAnchor.swift
//  mylifeos
//
//  第二代 · 案例库 = 语义锚点库（只输出 domain + goalType，不参与对话决策）
//

import Foundation

enum ResultClarificationSemanticAnchor {

    /// 锚点来源
    enum Source: String, Codable {
        case caseLibrary
        case specificGoalWhitelist
        case semiSpecificPattern
    }

    /// 案例库唯一输出：领域 + 目标类型（产品层）
    struct Anchor: Equatable, Codable {
        var domain: String
        var goalType: String
        /// 引擎内部 primaryCategory（追问树路由用）
        var engineCategory: String
        var matchedKey: String?
        var source: Source
        var confidence: Int

        static func example(domain: String, goalType: String, engine: String = "") -> Anchor {
            Anchor(
                domain: domain,
                goalType: goalType,
                engineCategory: engine.isEmpty
                    ? ResultClarificationSemanticAnchor.engineCategory(forProductDomain: domain)
                    : engine,
                matchedKey: nil,
                source: .caseLibrary,
                confidence: 80
            )
        }
    }

    // MARK: - Public

    /// 从用户输入解析语义锚点。案例库作用到此为止。
    static func resolve(userInput: String) -> Anchor? {
        let correction = ResultClarificationClassifier.normalizeCorrectedInput(userInput)
        let text = correction.normalized.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let corpus = text.lowercased()

        if let specific = resolveFromSpecificGoalEngine(text) {
            return specific
        }
        if let semi = resolveFromSemiSpecific(corpus: corpus, original: text) {
            return semi
        }
        if let abstract = resolveFromCaseLibrary(text) {
            return abstract
        }
        return nil
    }

    /// 产品域 → 引擎 primaryCategory（取主路由）
    static func engineCategory(forProductDomain domain: String) -> String {
        switch domain {
        case "财富事业": return "财富"
        case "职业发展": return "职业"
        case "考试证书": return "考试"
        case "学习成长": return "学习"
        case "健康运动": return "健康"
        case "恋爱婚姻": return "恋爱"
        case "家庭关系": return "家庭"
        case "社交人际": return "社交"
        case "情绪心理": return "情绪"
        case "创作表达", "影响力": return "内容创作"
        case "人生方向": return "人生方向"
        case "生活方式": return "健康"
        case "居住环境": return "家庭"
        case "旅行体验": return "财富"
        default: return domain
        }
    }

    static func productDomain(forEngineCategory category: String) -> String {
        ResultClarificationConvergence.productDomain(for: category)
    }

    // MARK: - Private resolvers

    private static func resolveFromSpecificGoalEngine(_ text: String) -> Anchor? {
        guard let hit = ResultClarificationSpecificGoalEngine.detect(userInput: text) else { return nil }
        let engine = hit.category.isEmpty
            ? ResultClarificationClassifier.classify(userInput: text).primaryCategory
            : hit.category
        let product = productDomain(forEngineCategory: engine)
        let goalType: String
        if hit.isSpecificGoal {
            goalType = ResultClarificationGoalStructure.detect(userInput: text) == .detail
                ? "detail_goal" : "target_goal"
        } else {
            goalType = "target_goal"
        }
        return Anchor(
            domain: product,
            goalType: goalType,
            engineCategory: engine,
            matchedKey: hit.matchedTarget,
            source: .specificGoalWhitelist,
            confidence: 95
        )
    }

    private static func resolveFromSemiSpecific(corpus: String, original: String) -> Anchor? {
        let patterns: [(markers: [String], engine: String, goalType: String)] = [
            (["考公", "国考", "省考", "事业编", "选调"], "考试", "direction_goal"),
            (["进入体制", "进体制", "铁饭碗", "编制", "体制内"], "考试", "direction_goal"),
            (["搞钱", "财务自由", "为钱发愁", "不再为钱"], "财富", "direction_goal"),
            (["有底气", "活得有尊严", "活得像个人", "停止漂泊", "掌控人生", "翻身", "逆袭"], "财富", "vision_goal"),
            (["选择权", "有资格选择"], "财富", "vision_goal"),
            (["被尊重", "被认真对待", "证明自己"], "事业", "direction_goal"),
            (["稳定的内核", "一无是处", "压力很大"], "情绪", "emotion_goal"),
            (["考研", "保研", "推免"], "考试", "target_goal"),
            (["国奖", "国家奖学金", "奖学金"], "学习", "target_goal"),
            (["自由职业", "freelance"], "职业", "direction_goal"),
            (["创业", "开店", "做生意"], "事业", "direction_goal"),
            (["雅思", "托福", "四六级", "cpa", "教资", "法考"], "考试", "target_goal"),
            (["减肥", "减到", "瘦到"], "健康", "detail_goal"),
            (["存款", "存到", "月入", "年入"], "财富", "detail_goal"),
        ]
        for pattern in patterns {
            if pattern.markers.contains(where: { corpus.contains($0.lowercased()) }) {
                return Anchor(
                    domain: productDomain(forEngineCategory: pattern.engine),
                    goalType: pattern.goalType,
                    engineCategory: pattern.engine,
                    matchedKey: original,
                    source: .semiSpecificPattern,
                    confidence: 88
                )
            }
        }
        return nil
    }

    private static func resolveFromCaseLibrary(_ text: String) -> Anchor? {
        guard let match = ResultClarificationCaseLibrary.matchCategory(userInput: text) else { return nil }
        let engine = match.category.primaryCategory
        let product = productDomain(forEngineCategory: engine)
        let goalType = inferGoalType(from: text, engineCategory: engine, matchedExpression: match.matchedExpression)
        return Anchor(
            domain: product,
            goalType: goalType,
            engineCategory: engine,
            matchedKey: match.matchedExpression ?? text,
            source: .caseLibrary,
            confidence: min(100, max(60, match.score * 10))
        )
    }

    private static func inferGoalType(from text: String, engineCategory: String, matchedExpression: String?) -> String {
        let corpus = text.lowercased()
        if ResultClarificationGoalStructure.detect(userInput: text) == .detail {
            return "detail_goal"
        }
        let visionMarkers = [
            "改变命运", "翻身", "人生方向", "不知道做什么", "找方向", "北极星",
            "人生规划", "人生愿景", "活出价值", "证明自己",
        ]
        if visionMarkers.contains(where: { corpus.contains($0) }) {
            return "vision_goal"
        }
        let directionMarkers = [
            "赚钱", "想有钱", "创业", "自由职业", "考公", "考证", "副业", "不知道选",
        ]
        if directionMarkers.contains(where: { corpus.contains($0) }) {
            return "direction_goal"
        }
        if engineCategory == "人生方向" {
            return "vision_goal"
        }
        if matchedExpression != nil, ResultClarificationGoalStructure.detect(userInput: text) == .target {
            return "target_goal"
        }
        switch ResultClarificationGoalStructure.detect(userInput: text) {
        case .direction: return "direction_goal"
        case .target: return "target_goal"
        case .detail: return "detail_goal"
        }
    }
}
