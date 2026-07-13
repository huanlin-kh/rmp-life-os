//
//  BlueprintPlanLocalBuilder.swift
//  mylifeos
//
//  本地蓝图生成：委托 EvidenceBlueprintEngine 产出证据驱动路线（AI 超时/失败时的可靠底座）。
//

import Foundation

enum BlueprintPlanLocalBuilder {
    private static let devLeakFragments = [
        "territory 字段",
        "currentPosition",
        "选择领地页面",
        "数据保存",
        "数据持久化",
        "蓝图生成 API",
        "埋点",
        "单元测试",
        "跑通蓝图闭环",
        "UI 组件",
        "蓝图系统",
        "页面保存",
    ]

    struct UserContext: Equatable {
        let territory: String
        let goal: String
        let position: String
        let obstacle: String
        let dailyTime: String
        let dailyMinutes: Int
        let pastFailure: String
        let extraNotes: String
    }

    static func build(input: BlueprintPlanInput) -> BlueprintPlanPayload {
        EvidenceBlueprintEngine.buildPlan(from: input)
    }

    static func makeUserContext(from input: BlueprintPlanInput) -> UserContext {
        let notes = input.actionPreference.trimmingCharacters(in: .whitespacesAndNewlines)
        let pastFailure = extractLabeledValue(from: notes, label: "过往放弃/失败经验")
        let dailyTime = input.dailyTime.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("每天 20 分钟")
        return UserContext(
            territory: input.territory.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("专属领地"),
            goal: input.finalGoal.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("完成当前目标"),
            position: sanitizePosition(input.currentPosition),
            obstacle: input.mainObstacle.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("还不清楚下一步具体做什么"),
            dailyTime: dailyTime,
            dailyMinutes: parseDailyMinutes(dailyTime),
            pastFailure: pastFailure,
            extraNotes: notes
        )
    }

    static func containsDevLeak(_ text: String) -> Bool {
        let lowered = text.lowercased()
        return devLeakFragments.contains { lowered.contains($0.lowercased()) }
    }

    static func isGenericStandard(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        let genericFragments = [
            "做完了，并且能说出你具体做了什么",
            "做完了，留个记录就行",
            "本阶段几件事都做完了",
            "完成本阶段验收",
            "（为了「",
        ]
        if genericFragments.contains(where: { trimmed.contains($0) }) { return true }
        if trimmed.hasPrefix("「"), trimmed.contains("」做完了") { return true }
        return false
    }

    static func hasRepetitiveStandards(_ plan: BlueprintPlanPayload) -> Bool {
        var seen = Set<String>()
        for stage in plan.stages {
            let stageStd = stage.passStandard.trimmingCharacters(in: .whitespacesAndNewlines)
            if isGenericStandard(stageStd) { return true }
            if !seen.insert(normKey(stageStd)).inserted { return true }
            for level in stage.levels {
                let levelStd = level.passStandard.trimmingCharacters(in: .whitespacesAndNewlines)
                if isGenericStandard(levelStd) { return true }
                if !seen.insert(normKey(levelStd)).inserted { return true }
                for action in level.keyActions {
                    let actionStd = action.doneStandard.trimmingCharacters(in: .whitespacesAndNewlines)
                    if isGenericStandard(actionStd) { return true }
                    if !action.doneStandard.contains("证据") { return true }
                    if !seen.insert(normKey(actionStd)).inserted { return true }
                }
            }
        }
        let todayStd = plan.todayFirstFlag.doneStandard.trimmingCharacters(in: .whitespacesAndNewlines)
        return isGenericStandard(todayStd) || !todayStd.contains("证据")
    }

    static func enrichStandards(in plan: BlueprintPlanPayload, input: BlueprintPlanInput) -> BlueprintPlanPayload {
        let evidenceFailures = EvidenceBlueprintValidator.validatePlanPayload(plan)
        if evidenceFailures.isEmpty { return plan }
        return build(input: input)
    }

    // MARK: - Private helpers

    private static func sanitizePosition(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return "刚开始，还没形成稳定节奏" }

        let metaPatterns = [
            "围绕「[^」]+」拆解[^。]*",
            "目标：围绕「[^」]+」[^。]*",
            "让用户能够生成[^。]*",
        ]
        for pattern in metaPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern) {
                let range = NSRange(text.startIndex ..< text.endIndex, in: text)
                text = regex.stringByReplacingMatches(in: text, range: range, withTemplate: "")
            }
        }

        if let dot = text.firstIndex(of: "·") {
            let head = String(text[..<dot]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !head.isEmpty { text = head }
        }
        text = text.replacingOccurrences(of: "阶段\\d+：", with: "", options: .regularExpression)

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "刚开始，还没形成稳定节奏" : trimmed
    }

    private static func extractLabeledValue(from text: String, label: String) -> String {
        let prefix = "\(label)："
        guard let range = text.range(of: prefix) else { return "" }
        let tail = text[range.upperBound...]
        if let nextBreak = tail.firstIndex(of: "\n") {
            return String(tail[..<nextBreak]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return String(tail).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func normKey(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
    }

    private static func parseDailyMinutes(_ dailyTime: String) -> Int {
        let pattern = "(\\d+)\\s*分钟"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(
                in: dailyTime,
                range: NSRange(dailyTime.startIndex ..< dailyTime.endIndex, in: dailyTime)
              ),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: dailyTime),
              let value = Int(dailyTime[range])
        else { return 15 }
        return value
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }
}
