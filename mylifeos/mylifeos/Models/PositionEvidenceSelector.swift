//
//  PositionEvidenceSelector.swift
//  mylifeos
//
//  RMP 当前位置 V3 · 证据校正选择器（禁止自由输入）
//

import Foundation

enum PositionEvidenceSelector {
    struct Option: Identifiable, Hashable, Equatable {
        let id: String
        let label: String
        let evidenceFact: String
    }

    static func options(for stageMap: PositionStageMap) -> [Option] {
        var seen: Set<String> = []
        var result: [Option] = []

        for stage in stageMap.stages.sorted(by: { $0.order < $1.order }) {
            for requirement in stage.evidenceRequirements {
                let label = userFacingLabel(for: requirement.description)
                let key = PositionEngineFingerprint.normalize(label)
                guard !key.isEmpty, !seen.contains(key) else { continue }
                seen.insert(key)
                result.append(
                    Option(
                        id: requirement.id,
                        label: label,
                        evidenceFact: completedFact(for: requirement.description)
                    )
                )
            }
        }

        for fallback in fallbackOptions(for: stageMap.verificationGoal) {
            let key = PositionEngineFingerprint.normalize(fallback.label)
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            result.append(fallback)
        }

        return result
    }

    static func evidence(from selectedIDs: Set<String>, options: [Option]) -> [PositionEvidence] {
        options
            .filter { selectedIDs.contains($0.id) }
            .map { option in
                PositionEvidence(
                    fact: option.evidenceFact,
                    kind: PositionEvidenceCollector.classifyKind(for: option.evidenceFact),
                    source: .userStatement,
                    confidence: 0.92
                )
            }
    }

    // MARK: - Labels

    private static func userFacingLabel(for requirement: String) -> String {
        let trimmed = requirement.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "已完成一项关键进展" }

        let replacements: [(String, String)] = [
            ("已有", "已有"),
            ("已", "已"),
            ("完成", "已完成"),
        ]
        for (needle, prefix) in replacements where trimmed.hasPrefix(needle) {
            return trimmed
        }

        if trimmed.contains("产品") { return "已有产品" }
        if trimmed.contains("用户") || trimmed.contains("客户") { return "已有体验用户" }
        if trimmed.contains("付费") || trimmed.contains("付款") || trimmed.contains("收入") {
            return "已获得付费用户或收入"
        }
        if trimmed.contains("订单") { return "已产生订单" }
        if trimmed.contains("方向") || trimmed.contains("目标") { return "已明确方向" }

        return "已\(trimmed)"
    }

    private static func completedFact(for requirement: String) -> String {
        let label = userFacingLabel(for: requirement)
        if label.hasPrefix("已") { return label }
        return "已完成：\(requirement)"
    }

    private static func fallbackOptions(for verificationGoal: String) -> [Option] {
        let goal = verificationGoal.lowercased()
        var options: [Option] = []

        func append(_ id: String, _ label: String) {
            options.append(Option(id: "fallback-\(id)", label: label, evidenceFact: label))
        }

        if containsAny(goal, ["订单", "付费", "收入", "赚钱", "副业", "变现"]) {
            append("direction", "已明确赚钱方向")
            append("product", "已有产品")
            append("trial_users", "已有体验用户")
            append("paying_users", "已获得付费用户")
            append("orders", "已产生订单")
            append("stable_income", "已有稳定收入")
        } else if containsAny(goal, ["offer", "程序员", "求职", "面试"]) {
            append("skills", "已掌握基础技能")
            append("portfolio", "已有项目作品")
            append("applications", "已投递简历")
            append("interviews", "已进入面试")
        } else if containsAny(goal, ["减", "体重", "健身"]) {
            append("started", "已开始训练或饮食调整")
            append("habit", "已形成稳定习惯")
            append("progress", "体重已持续下降")
        } else {
            append("direction", "已明确方向")
            append("artifact", "已有可展示成果")
            append("validation", "已获得外部验证")
        }

        return options
    }

    private static func containsAny(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.localizedCaseInsensitiveContains($0) }
    }
}
