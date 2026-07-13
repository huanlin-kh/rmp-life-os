//
//  ResultClarificationSemanticEngine.swift
//  mylifeos
//
//  第一代质量层 · 目标语义引擎：理解用户真正在表达什么（案例库未覆盖时仍有效）
//

import Foundation

enum ResultClarificationSemanticEngine {

    /// 用户输入表达的语义层
    enum ExpressLayer: String, Codable, Equatable {
        case result = "result"
        case direction = "direction"
        case means = "means"
        case emotion = "emotion"
        case dilemma = "dilemma"
        case vision = "vision"
    }

    struct Interpretation: Equatable, Codable {
        /// 推断的真实结果意图（如「财富独立」「职业自主」）
        var inferredResults: [String]
        /// 领域提示（产品层）
        var domainHints: [String]
        /// 语义层：结果/方向/手段/情绪/困境/愿景
        var expressLayer: ExpressLayer
        /// 若含手段，手段是什么
        var detectedMeans: String?
        /// 若含情绪，情绪标记
        var emotionMarker: String?
        var summary: String

        var primaryInferredResult: String? { inferredResults.first }
    }

    // MARK: - Public

    /// 解析用户输入的语义（不依赖案例库候选列表）
    static func interpret(userInput: String) -> Interpretation {
        let text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = text.lowercased()
        guard !text.isEmpty else {
            return Interpretation(
                inferredResults: [],
                domainHints: [],
                expressLayer: .result,
                detectedMeans: nil,
                emotionMarker: nil,
                summary: "空输入"
            )
        }

        if let dilemma = matchDilemma(corpus) {
            return dilemma
        }
        if let vision = matchVision(corpus, original: text) {
            return vision
        }
        if let emotion = matchEmotion(corpus, original: text) {
            return emotion
        }
        if let means = matchMeansResultPair(corpus, original: text) {
            return means
        }
        if let anchor = ResultClarificationSemanticAnchor.resolve(userInput: text) {
            return Interpretation(
                inferredResults: [text],
                domainHints: [anchor.domain],
                expressLayer: layer(from: anchor.goalType),
                detectedMeans: nil,
                emotionMarker: nil,
                summary: "锚点命中：\(anchor.domain) / \(anchor.goalType)"
            )
        }

        return Interpretation(
            inferredResults: [extractDesiredResult(from: text)],
            domainHints: domainHintsFromCorpus(corpus),
            expressLayer: .result,
            detectedMeans: detectMeansKeyword(corpus),
            emotionMarker: nil,
            summary: "默认结果语义解析"
        )
    }

    // MARK: - Dilemma patterns

    private static let dilemmaPatterns: [(triggers: [String], inferences: [String], domains: [String])] = [
        (
            ["不想一辈子打工", "不想打工", "不想上班", "不想被绑死", "不想996"],
            ["财富独立", "职业自主"],
            ["财富事业", "职业发展"]
        ),
        (
            ["没钱", "很穷", "穷得", "经济压力", "财务焦虑"],
            ["财务安全", "收入稳定"],
            ["财富事业"]
        ),
        (
            ["很迷茫", "不知道怎么办", "走投无路", "没有出路"],
            ["明确可验证的近期结果"],
            ["人生方向", "情绪心理"]
        ),
        (
            ["总是被否定", "不被认可", "没有价值感"],
            ["建立可验证的能力成果", "获得外部认可"],
            ["情绪心理", "职业发展"]
        ),
    ]

    private static func matchDilemma(_ corpus: String) -> Interpretation? {
        for pattern in dilemmaPatterns {
            if pattern.triggers.contains(where: { corpus.contains($0.lowercased()) }) {
                return Interpretation(
                    inferredResults: pattern.inferences,
                    domainHints: pattern.domains,
                    expressLayer: .dilemma,
                    detectedMeans: nil,
                    emotionMarker: "困境表达",
                    summary: "困境语义：\(pattern.inferences.joined(separator: " / "))"
                )
            }
        }
        return nil
    }

    private static func matchVision(_ corpus: String, original: String) -> Interpretation? {
        let markers = [
            "改变命运", "翻身", "人生方向", "人生愿景", "找方向", "北极星",
            "不知道做什么", "人生规划", "活出价值", "成为更好的人",
        ]
        guard markers.contains(where: { corpus.contains($0) }) else { return nil }
        return Interpretation(
            inferredResults: ["明确未来90天可验证结果"],
            domainHints: ["人生方向"],
            expressLayer: .vision,
            detectedMeans: nil,
            emotionMarker: nil,
            summary: "愿景/方向探索：\(original)"
        )
    }

    private static func matchEmotion(_ corpus: String, original: String) -> Interpretation? {
        let markers = [
            ("焦虑", "焦虑"), ("内耗", "内耗"), ("崩溃", "崩溃"), ("抑郁", "抑郁"),
            ("烦", "烦躁"), ("累", "疲惫"), ("孤独", "孤独"), ("自卑", "自卑"),
        ]
        for (trigger, label) in markers {
            if corpus.contains(trigger) {
                let results = emotionToResult(corpus)
                return Interpretation(
                    inferredResults: results,
                    domainHints: ["情绪心理"],
                    expressLayer: .emotion,
                    detectedMeans: nil,
                    emotionMarker: label,
                    summary: "情绪表达，需收敛为可验证结果：\(original)"
                )
            }
        }
        return nil
    }

    private static func emotionToResult(_ corpus: String) -> [String] {
        if corpus.contains("恋") || corpus.contains("孤独") {
            return ["建立稳定陪伴关系"]
        }
        if corpus.contains("工作") || corpus.contains("职业") {
            return ["恢复稳定工作状态"]
        }
        return ["恢复稳定情绪状态"]
    }

    private static func matchMeansResultPair(_ corpus: String, original: String) -> Interpretation? {
        let meansKeywords = [
            ("靠内容", "内容创作"), ("靠短视频", "内容创作"), ("靠写作", "内容创作"),
            ("靠app", "产品"), ("靠产品", "产品"), ("靠副业", "事业"),
            ("靠跳槽", "职业"), ("靠考证", "考试证书"),
        ]
        for (trigger, means) in meansKeywords {
            if corpus.contains(trigger.lowercased()) {
                let results = ["获得稳定收入", "达成可验证成果"]
                return Interpretation(
                    inferredResults: results,
                    domainHints: ["财富事业"],
                    expressLayer: .means,
                    detectedMeans: means,
                    emotionMarker: nil,
                    summary: "手段+结果：手段=\(means)，优先按结果归类"
                )
            }
        }
        return nil
    }

    private static func extractDesiredResult(from text: String) -> String {
        var s = text
        for prefix in ["我要", "我想", "想要", "希望", "目标是"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s.isEmpty ? text : s
    }

    private static func detectMeansKeyword(_ corpus: String) -> String? {
        let map = ["内容": "内容创作", "短视频": "内容创作", "app": "产品", "副业": "事业", "跳槽": "职业"]
        for (k, v) in map where corpus.contains(k) { return v }
        return nil
    }

    private static func domainHintsFromCorpus(_ corpus: String) -> [String] {
        var hints: [String] = []
        let rules: [(String, String)] = [
            ("考", "考试证书"), ("证", "考试证书"), ("学", "学习成长"),
            ("钱", "财富事业"), ("赚", "财富事业"), ("恋", "恋爱婚姻"),
            ("工作", "职业发展"), ("职", "职业发展"), ("健", "健康运动"),
        ]
        for (k, d) in rules where corpus.contains(k) && !hints.contains(d) {
            hints.append(d)
        }
        return hints
    }

    private static func layer(from goalType: String) -> ExpressLayer {
        switch goalType {
        case "direction_goal", "direction_branch": return .direction
        case "vision_goal": return .vision
        case "detail_goal": return .result
        default: return .result
        }
    }
}
