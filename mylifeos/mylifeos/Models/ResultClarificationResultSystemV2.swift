//
//  ResultClarificationResultSystemV2.swift
//  mylifeos
//
//  RMP 结果系统 V2：表达层（无限）→ 语义归一层（8 类）→ 结果层（20 个标准结果）
//  核心护城河：表达覆盖层 —— 把混乱人类表达稳定映射到 V1 的 20 个可执行结果。
//

import Foundation

enum ResultClarificationResultSystemV2 {

    // MARK: - Types

    typealias IntentDomain = ResultClarificationResultLibraryV1.IntentDomain
    typealias StandardResult = ResultClarificationResultLibraryV1.StandardResult

    /// 表达覆盖：多表达 → 语义域 + 主结果
    struct ExpressionCoverage: Equatable {
        let patterns: [String]
        let domain: IntentDomain
        let primaryResultId: String
        let priority: Int
    }

    /// 完整流水线输出
    struct Pipeline: Equatable {
        let rawExpression: String
        let normalizedExpression: String
        let semanticDomain: IntentDomain
        let primaryResult: StandardResult?
        let matchedCoveragePattern: String?
        let candidateResults: [String]
        let matchReason: String

        var canPresentCandidates: Bool { !candidateResults.isEmpty }
    }

    struct CandidatePlan: Equatable {
        let pipeline: Pipeline
        let gapLabel: String
        let questionLead: String
        let options: [String]
        let nextAction: String
        let patternId: String
    }

    // MARK: - Expression coverage layer

    static let expressionCoverage: [ExpressionCoverage] = [
        // 财富收入
        ExpressionCoverage(
            patterns: ["暴富", "发财", "第一桶金", "一夜暴富"],
            domain: .wealthIncome,
            primaryResultId: "wealth.first_pot",
            priority: 90
        ),
        ExpressionCoverage(
            patterns: ["财务自由", "财富自由", "不为钱发愁", "不用为钱", "经济独立", "不缺钱", "生活费不用愁"],
            domain: .wealthIncome,
            primaryResultId: "wealth.stable_cashflow",
            priority: 85
        ),
        ExpressionCoverage(
            patterns: ["月入", "年入", "涨薪", "加薪", "提高收入", "增加收入", "多赚", "月入十万"],
            domain: .wealthIncome,
            primaryResultId: "wealth.monthly_raise",
            priority: 80
        ),
        ExpressionCoverage(
            patterns: ["副业", "多一份收入", "不靠工资", "被动收入", "睡后收入", "副业赚钱"],
            domain: .wealthIncome,
            primaryResultId: "wealth.side_income",
            priority: 80
        ),
        ExpressionCoverage(
            patterns: ["赚钱", "搞钱", "想赚", "挣更多", "改善生活", "手头紧", "缺钱", "想赚钱"],
            domain: .wealthIncome,
            primaryResultId: "wealth.side_income",
            priority: 70
        ),

        // 形象提升
        ExpressionCoverage(
            patterns: ["变美", "变好看", "变漂亮", "颜值", "好看一点", "颜值提升", "医美", "吸脂", "抽脂"],
            domain: .appearance,
            primaryResultId: "appearance.body_fat",
            priority: 85
        ),
        ExpressionCoverage(
            patterns: ["皮肤", "护肤", "痘痘", "肤质"],
            domain: .appearance,
            primaryResultId: "appearance.skin",
            priority: 80
        ),
        ExpressionCoverage(
            patterns: ["穿搭", "穿衣", "衣品", "造型", "形象评分"],
            domain: .appearance,
            primaryResultId: "appearance.overall_score",
            priority: 80
        ),

        // 求职就业
        ExpressionCoverage(
            patterns: ["offer", "录用", "入职", "找到工作", "找工作"],
            domain: .jobHunting,
            primaryResultId: "job.offer",
            priority: 90
        ),
        ExpressionCoverage(
            patterns: ["面试", "投简历", "笔试"],
            domain: .jobHunting,
            primaryResultId: "job.interview",
            priority: 85
        ),
        ExpressionCoverage(
            patterns: ["转行", "换行业", "跳槽", "转岗", "考公", "上岸", "考编"],
            domain: .jobHunting,
            primaryResultId: "job.career_switch",
            priority: 80
        ),

        // 创业事业
        ExpressionCoverage(
            patterns: ["第一位付费", "第一个付费", "首个付费", "付费用户"],
            domain: .startupCareer,
            primaryResultId: "startup.first_paid_user",
            priority: 90
        ),
        ExpressionCoverage(
            patterns: ["100用户", "一百用户", "100位用户", "100个用户"],
            domain: .startupCareer,
            primaryResultId: "startup.hundred_users",
            priority: 85
        ),
        ExpressionCoverage(
            patterns: ["创业", "开公司", "开店", "做生意", "产品上线", "mvp"],
            domain: .startupCareer,
            primaryResultId: "startup.first_product",
            priority: 70
        ),

        // 健康管理
        ExpressionCoverage(
            patterns: ["减重5", "瘦5", "减5kg", "减5公斤", "瘦五斤"],
            domain: .healthManagement,
            primaryResultId: "health.lose_5kg",
            priority: 90
        ),
        ExpressionCoverage(
            patterns: ["减重10", "瘦10", "减10kg", "减10公斤", "瘦十斤", "减肥", "减重", "瘦身"],
            domain: .healthManagement,
            primaryResultId: "health.lose_10kg",
            priority: 85
        ),
        ExpressionCoverage(
            patterns: ["运动习惯", "坚持运动", "养成运动", "规律运动", "健身"],
            domain: .healthManagement,
            primaryResultId: "health.exercise_habit",
            priority: 80
        ),

        // 关系
        ExpressionCoverage(
            patterns: ["脱单", "找对象", "单身", "没对象", "谈恋爱"],
            domain: .relationship,
            primaryResultId: "relationship.single",
            priority: 90
        ),
        ExpressionCoverage(
            patterns: ["稳定关系", "长期关系", "亲密关系", "在一起", "稳定恋爱"],
            domain: .relationship,
            primaryResultId: "relationship.stable",
            priority: 85
        ),

        // 自律执行
        ExpressionCoverage(
            patterns: ["连续30天", "坚持30天", "打卡30天", "30天挑战", "连续执行"],
            domain: .discipline,
            primaryResultId: "discipline.execute_30d",
            priority: 90
        ),
        ExpressionCoverage(
            patterns: ["拖延", "执行力", "自律", "坚持不下去", "内耗"],
            domain: .discipline,
            primaryResultId: "discipline.execute_30d",
            priority: 75
        ),

        // 人生方向
        ExpressionCoverage(
            patterns: ["没方向", "不知道做什么", "不知道干什么", "迷茫", "人生方向"],
            domain: .lifeDirection,
            primaryResultId: "life.direction",
            priority: 85
        ),
        ExpressionCoverage(
            patterns: ["改变命运", "逆袭", "翻身", "证明自己", "成功"],
            domain: .lifeDirection,
            primaryResultId: "life.direction",
            priority: 80
        ),

        // 自媒体 → 创业事业域
        ExpressionCoverage(
            patterns: ["自媒体", "短视频", "起号", "涨粉", "做自媒体"],
            domain: .startupCareer,
            primaryResultId: "startup.first_paid_user",
            priority: 75
        ),
    ]

    static var standardResultCount: Int { ResultClarificationResultLibraryV1.resultCount }
    static var semanticDomainCount: Int { IntentDomain.allCases.count }

    // MARK: - Public API

    /// Step 1–4：表达 → 语义归一 → 结果映射 → 多候选
    static func process(userInput: String, alternateSet: Int = 0) -> Pipeline {
        let raw = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = normalizeExpression(raw)
        let expression = normalized.isEmpty ? raw : normalized
        let domain = resolveSemanticDomain(expression: expression)
        let coverage = matchCoverage(expression: expression)
        let primary = coverage.flatMap { standardResult(byId: $0.primaryResultId) }
        let candidates = buildCandidateResults(
            expression: expression,
            domain: domain,
            primaryResult: primary,
            alternateSet: alternateSet
        )
        let reason: String
        if let coverage, let primary {
            reason = "表达覆盖：\(coverage.matchedPattern) → \(domain.displayName) → \(primary.text)"
        } else {
            reason = "语义归一：\(domain.displayName)"
        }
        return Pipeline(
            rawExpression: raw,
            normalizedExpression: expression,
            semanticDomain: domain,
            primaryResult: primary,
            matchedCoveragePattern: coverage?.matchedPattern,
            candidateResults: candidates,
            matchReason: reason
        )
    }

    /// 表达层归一
    static func normalizeExpression(_ input: String) -> String {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return text }

        let prefixes = [
            "我想", "我要", "我希望", "我打算", "我计划", "最近想", "今年想", "接下来想",
            "帮我", "能不能", "可以", "想要", "需要",
        ]
        for prefix in prefixes {
            if text.hasPrefix(prefix) {
                text = String(text.dropFirst(prefix.count))
                break
            }
        }

        let suffixes = ["怎么办", "该怎么做", "如何做", "有没有办法", "可以吗"]
        for suffix in suffixes {
            if text.hasSuffix(suffix) {
                text = String(text.dropLast(suffix.count))
                break
            }
        }

        return text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters))
    }

    /// 语义归一层：压缩到 8 类 IntentDomain
    static func resolveSemanticDomain(expression: String) -> IntentDomain {
        if let coverage = matchCoverage(expression: expression) {
            return coverage.domain
        }
        return ResultClarificationResultLibraryV1.resolveIntentDomain(userInput: expression)
    }

    /// 表达 → 主结果映射
    static func mapPrimaryResult(expression: String) -> StandardResult? {
        guard let coverage = matchCoverage(expression: expression) else { return nil }
        return standardResult(byId: coverage.primaryResultId)
    }

    /// 语义域下的多候选（主结果置顶 + 同域 siblings）
    static func candidateResults(
        expression: String,
        domain: IntentDomain,
        alternateSet: Int = 0
    ) -> [String] {
        let primary = mapPrimaryResult(expression: expression)
        return buildCandidateResults(
            expression: expression,
            domain: domain,
            primaryResult: primary,
            alternateSet: alternateSet
        )
    }

    /// 生成候选计划（接入 PrimaryDomainLibrary / Orchestrator）
    static func plan(userInput: String, alternateSet: Int = 0) -> CandidatePlan? {
        let pipeline = process(userInput: userInput, alternateSet: alternateSet)
        guard pipeline.canPresentCandidates else { return nil }

        let options = ResultClarificationResultLibraryV1.sanitizeOptions(
            pipeline.candidateResults,
            lockedDomain: pipeline.semanticDomain
        )
        guard !options.isEmpty else { return nil }

        let gapLabel: String
        let patternId: String
        if ResultClarificationResultLibraryV1.isVisionInput(pipeline.normalizedExpression) {
            gapLabel = "愿景需落到结果层"
            patternId = "v2_vision_coverage"
        } else if ResultClarificationResultLibraryV1.methodAnchor(in: pipeline.normalizedExpression) != nil {
            gapLabel = "手段需落到结果层"
            patternId = "v2_method_coverage"
        } else {
            gapLabel = "表达覆盖 → 标准结果候选"
            patternId = "v2_expression_coverage"
        }

        return CandidatePlan(
            pipeline: pipeline,
            gapLabel: gapLabel,
            questionLead: questionLead(for: pipeline),
            options: options,
            nextAction: "V2 表达覆盖 → V1 结果库",
            patternId: patternId
        )
    }

    /// 供 FiveLayerOrchestrator 语义首轮路由
    static func semanticRoute(for expression: String) -> (category: String, options: [String], reason: String)? {
        let pipeline = process(userInput: expression)
        guard pipeline.canPresentCandidates else { return nil }
        let options = ResultClarificationResultLibraryV1.sanitizeOptions(
            Array(pipeline.candidateResults.prefix(4)),
            lockedDomain: pipeline.semanticDomain
        )
        guard !options.isEmpty else { return nil }
        return (
            category: pipeline.semanticDomain.legacyEngineCategory,
            options: options,
            reason: pipeline.matchReason
        )
    }

    static func expressionsCovering(resultId: String) -> [String] {
        expressionCoverage
            .filter { $0.primaryResultId == resultId }
            .flatMap(\.patterns)
    }

    static func standardResult(byId id: String) -> StandardResult? {
        ResultClarificationResultLibraryV1.allResults.first { $0.id == id }
    }

    static var promptSection: String {
        """
        # 结果系统 V2（表达覆盖层）

        架构：
        用户表达（无限）→ 语义归一（\(semanticDomainCount) 类）→ 标准结果（\(standardResultCount) 个）→ 验证目标

        表达覆盖示例：
        赚钱/搞钱/暴富/财务自由 → 财富收入 → 获得副业收入 / 获得第一桶金 / …
        变美/变好看/颜值提升 → 形象提升 → 提升体脂/减脂成功 / …

        禁止：无限扩结果库 · 愿景/手段直接收敛 · 跨域候选
        """
    }

    // MARK: - Private

    private struct CoverageMatch {
        let domain: IntentDomain
        let primaryResultId: String
        let matchedPattern: String
        let priority: Int
    }

    private static func matchCoverage(expression: String) -> CoverageMatch? {
        let corpus = expression.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !corpus.isEmpty else { return nil }

        var best: CoverageMatch?
        for entry in expressionCoverage {
            for pattern in entry.patterns {
                let needle = pattern.lowercased()
                guard corpus.contains(needle) else { continue }
                let candidate = CoverageMatch(
                    domain: entry.domain,
                    primaryResultId: entry.primaryResultId,
                    matchedPattern: pattern,
                    priority: entry.priority + needle.count
                )
                if candidate.priority > (best?.priority ?? 0) {
                    best = candidate
                }
            }
        }
        return best
    }

    private static func buildCandidateResults(
        expression: String,
        domain: IntentDomain,
        primaryResult: StandardResult?,
        alternateSet: Int
    ) -> [String] {
        var pool = ResultClarificationResultLibraryV1.results(for: domain).map(\.text)
        guard !pool.isEmpty else { return [] }

        if let primary = primaryResult?.text, let idx = pool.firstIndex(of: primary) {
            pool.remove(at: idx)
            pool.insert(primary, at: 0)
        }

        let set = max(0, alternateSet)
        if set > 0, pool.count > 4 {
            let offset = (set * 4) % pool.count
            pool = Array(pool[offset...]) + Array(pool[..<offset])
        }

        return Array(pool.prefix(4))
    }

    private static func isVisionExpression(_ corpus: String) -> Bool {
        let markers = ["成功", "改变命运", "自由", "优秀", "幸福", "证明自己", "被认可",
                       "翻身", "逆袭", "掌控人生", "有底气", "人生赢家"]
        return markers.contains { corpus.contains($0.lowercased()) }
    }

    private static func detectMethodAnchor(_ corpus: String) -> String? {
        for anchor in ResultClarificationResultLibraryV1.methodAnchors {
            if anchor.keywords.contains(where: { corpus.contains($0.lowercased()) }) {
                return anchor.label
            }
        }
        return nil
    }

    private static func questionLead(for pipeline: Pipeline) -> String {
        let label = pipeline.normalizedExpression
        switch pipeline.semanticDomain {
        case .wealthIncome:
            return label.isEmpty
                ? "你说的赚钱/财富目标，具体更想先得到哪种结果？"
                : "「\(label)」更接近哪种财富结果？"
        case .appearance:
            return "你想变美/变帅，主要想先具体改善哪一类结果？"
        case .jobHunting:
            return "你说的求职目标，具体更想先拿到哪种结果？"
        case .startupCareer:
            return "你希望通过创业/项目获得哪种结果？"
        case .healthManagement:
            return "你说的健康目标，具体更想先改善哪项结果？"
        case .relationship:
            return "你说的关系目标，具体更想先达成哪种结果？"
        case .socialConnection:
            return "你说的朋友/社交目标，具体更想先达成哪种结果？"
        case .discipline:
            return "你说的自律/执行目标，具体更想先达成哪种结果？"
        case .lifeDirection:
            return label.isEmpty
                ? "你现在最缺的是哪种可验证的人生方向结果？"
                : "「\(label)」具体更想先落到哪种可验证结果？"
        }
    }
}
