//
//  ResultClarificationGoalSimilarity.swift
//  mylifeos
//
//  目标相似度三档：继续 / 软确认 / 切换（V2 设计 §四）。
//

import Foundation

enum GoalSimilarityBand: Equatable {
    case continueCurrent
    case softConfirm
    case switchGoal

    static let continueThreshold = 0.70
    static let switchThreshold = 0.30
}

struct GoalSimilarityReport: Equatable {
    let score: Double
    let band: GoalSimilarityBand
    let inputDomain: ResultDomain?
    let anchorDomain: ResultDomain?
    let reasons: [String]
}

enum ResultClarificationGoalSimilarity {

    static func compute(input: String, anchors: [String]) -> GoalSimilarityReport {
        let normalizedInput = ResultClarificationDomainClassifierV2.normalize(input)
        let trimmedAnchors = anchors
            .map { ResultClarificationDomainClassifierV2.normalize($0) }
            .filter { !$0.isEmpty }

        guard !normalizedInput.isEmpty else {
            return report(score: 0, input: normalizedInput, anchor: "", reasons: ["empty_input"])
        }

        if trimmedAnchors.isEmpty {
            return report(score: 0, input: normalizedInput, anchor: "", reasons: ["no_anchor"])
        }

        var bestScore = 0.0
        var bestAnchor = ""
        var reasons: [String] = []

        for anchor in trimmedAnchors {
            let pairScore = pairScore(input: normalizedInput, anchor: anchor)
            if pairScore > bestScore {
                bestScore = pairScore
                bestAnchor = anchor
                reasons = ["best_anchor:\(anchor)"]
            }
        }

        let inputDomain = ResultClarificationDomainClassifierV2.classifyLocally(input).primary
        let anchorDomain = ResultClarificationDomainClassifierV2.classifyLocally(bestAnchor).primary

        if let inputDomain, let anchorDomain, inputDomain != anchorDomain {
            bestScore = min(bestScore, GoalSimilarityBand.switchThreshold)
            reasons.append("cross_domain_cap")
        }

        if hasNumericRefinement(input: normalizedInput, anchor: bestAnchor) {
            bestScore = max(bestScore, GoalSimilarityBand.continueThreshold)
            reasons.append("numeric_refinement")
        }

        return report(
            score: bestScore,
            input: normalizedInput,
            anchor: bestAnchor,
            reasons: reasons,
            inputDomain: inputDomain,
            anchorDomain: anchorDomain
        )
    }

    static func band(for score: Double) -> GoalSimilarityBand {
        if score >= GoalSimilarityBand.continueThreshold { return .continueCurrent }
        if score <= GoalSimilarityBand.switchThreshold { return .switchGoal }
        return .softConfirm
    }

    private static func pairScore(input: String, anchor: String) -> Double {
        let a = input.lowercased()
        let b = anchor.lowercased()
        if a == b { return 1.0 }
        if a.contains(b) || b.contains(a) { return 0.85 }

        let distance = levenshtein(a, b)
        let maxLen = max(a.count, b.count)
        if maxLen > 0 {
            let ratio = 1.0 - Double(distance) / Double(maxLen)
            if ratio >= 0.80 { return ratio }
        }

        let aTokens = themeTokens(a)
        let bTokens = themeTokens(b)
        if !aTokens.isEmpty, !bTokens.isEmpty {
            let intersection = aTokens.intersection(bTokens)
            if !intersection.isEmpty {
                return 0.75 + 0.05 * Double(intersection.count)
            }
        }

        return 0.0
    }

    private static func themeTokens(_ text: String) -> Set<String> {
        let themes = [
            "家庭", "和睦", "合睦", "夫妻", "亲子", "赚钱", "收入", "财富",
            "考试", "证书", "教资", "减肥", "体重", "变美", "工作", "offer",
        ]
        return Set(themes.filter { text.contains($0) })
    }

    private static func hasNumericRefinement(input: String, anchor: String) -> Bool {
        let hasDigit = input.range(of: #"\d+"#, options: .regularExpression) != nil
            || ["万", "元", "斤", "公斤", "kg", "%"].contains { input.localizedCaseInsensitiveContains($0) }
        guard hasDigit else { return false }

        let inputClass = ResultClarificationDomainClassifierV2.classifyLocally(input)
        let anchorClass = ResultClarificationDomainClassifierV2.classifyLocally(anchor)
        return inputClass.primary == anchorClass.primary
    }

    private static func levenshtein(_ lhs: String, _ rhs: String) -> Int {
        let a = Array(lhs)
        let b = Array(rhs)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }

        var matrix = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { matrix[i][0] = i }
        for j in 0...b.count { matrix[0][j] = j }

        for i in 1...a.count {
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                matrix[i][j] = min(
                    matrix[i - 1][j] + 1,
                    matrix[i][j - 1] + 1,
                    matrix[i - 1][j - 1] + cost
                )
            }
        }
        return matrix[a.count][b.count]
    }

    private static func report(
        score: Double,
        input: String,
        anchor: String,
        reasons: [String],
        inputDomain: ResultDomain? = nil,
        anchorDomain: ResultDomain? = nil
    ) -> GoalSimilarityReport {
        GoalSimilarityReport(
            score: score,
            band: band(for: score),
            inputDomain: inputDomain ?? ResultClarificationDomainClassifierV2.classifyLocally(input).primary,
            anchorDomain: anchorDomain ?? (anchor.isEmpty ? nil : ResultClarificationDomainClassifierV2.classifyLocally(anchor).primary),
            reasons: reasons
        )
    }
}
