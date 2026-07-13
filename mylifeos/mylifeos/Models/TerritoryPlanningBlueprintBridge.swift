//
//  TerritoryPlanningBlueprintBridge.swift
//  mylifeos
//
//  「AI 蓝图规划已生成」预览 ↔ 远征领地快照（pathMilestones / generatedLevels）
//

import Foundation

enum TerritoryPlanningBlueprintBridge {
    static func applyPreview(
        _ preview: TerritoryPlanningBlueprintPreview,
        ultimateGoal: String,
        to store: ExpeditionBlueprintStore,
        for source: TaskItemSource
    ) {
        let milestones = preview.expeditionPathMilestones()
        let levels = preview.expeditionGeneratedLevels()
        store.updatePlan(ultimateGoal: ultimateGoal, pathMilestones: milestones, for: source)
        if !levels.isEmpty {
            store.setGeneratedLevels(levels, for: source)
        }
    }

    static func hasSyncableBlueprint(_ preview: TerritoryPlanningBlueprintPreview) -> Bool {
        !preview.allStages.isEmpty || !preview.allLevels.isEmpty || !preview.allKeyActions.isEmpty
    }
}

extension TerritoryPlanningBlueprintPreview {
    func expeditionPathMilestones() -> [String] {
        allStages.map { stage in
            let title = stage.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let subtitle = stage.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
            if subtitle.isEmpty { return title }
            if title.isEmpty { return subtitle }
            return "\(title) — \(subtitle)"
        }
    }

    func expeditionGeneratedLevels(maxLevels: Int = 25) -> [ExpeditionGeneratedLevel] {
        if !allLevels.isEmpty {
            return Array(
                allLevels.enumerated().compactMap { index, level -> ExpeditionGeneratedLevel? in
                    let order = index + 1
                    let steps = keyActionTitles(forLevelOrder: order)
                    let title = Self.displayName(from: level.title, prefix: "关卡")
                    let detail = level.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !title.isEmpty || !detail.isEmpty else { return nil }
                    return ExpeditionGeneratedLevel(
                        order: order,
                        title: title.isEmpty ? "关卡 \(order)" : title,
                        detail: detail.isEmpty ? title : detail,
                        estimatedMinutes: max(15, steps.count * 15),
                        milestoneSteps: steps.isEmpty ? nil : steps
                    )
                }
                .prefix(maxLevels)
            )
        }

        return Array(
            allStages.enumerated().compactMap { index, stage -> ExpeditionGeneratedLevel? in
                let order = index + 1
                let steps = keyActionTitles(forStageOrder: order)
                let title = Self.displayName(from: stage.title, prefix: "阶段")
                let detail = stage.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty || !detail.isEmpty else { return nil }
                return ExpeditionGeneratedLevel(
                    order: order,
                    title: title.isEmpty ? "阶段 \(order)" : title,
                    detail: detail.isEmpty ? title : detail,
                    estimatedMinutes: max(30, steps.count * 15),
                    milestoneSteps: steps.isEmpty ? nil : steps
                )
            }
            .prefix(5)
        )
    }

    private func keyActionTitles(forLevelOrder levelOrder: Int) -> [String] {
        allKeyActions.compactMap { action in
            guard parsedLevelOrder(from: action) == levelOrder else { return nil }
            let name = Self.displayName(from: action.title, prefix: "关键动作")
            return name.isEmpty ? nil : name
        }
    }

    private func keyActionTitles(forStageOrder stageOrder: Int) -> [String] {
        let levelOrders = levelOrders(inStage: stageOrder)
        if levelOrders.isEmpty {
            return allKeyActions.prefix(3).compactMap {
                let name = Self.displayName(from: $0.title, prefix: "关键动作")
                return name.isEmpty ? nil : name
            }
        }
        return levelOrders.flatMap { keyActionTitles(forLevelOrder: $0) }
    }

    private func levelOrders(inStage stageOrder: Int) -> [Int] {
        allLevels.enumerated().compactMap { index, level in
            parsedStageOrder(from: level) == stageOrder ? (index + 1) : nil
        }
    }

    private func parsedLevelOrder(from action: DetailItem) -> Int? {
        if let parsed = parseInt(prefix: "所属关卡", in: action.subtitle) { return parsed }
        if let parsed = parseOrder(prefix: "关键动作", in: action.title) {
            return (parsed - 1) / 3 + 1
        }
        return nil
    }

    private func parsedStageOrder(from level: DetailItem) -> Int? {
        if let parsed = parseInt(prefix: "所属阶段", in: level.subtitle) { return parsed }
        if let parsed = parseOrder(prefix: "关卡", in: level.title) {
            return (parsed - 1) / 5 + 1
        }
        return nil
    }

    private func parseInt(prefix: String, in text: String) -> Int? {
        let pattern = "\(NSRegularExpression.escapedPattern(for: prefix))\\s*(\\d+)"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex ..< text.endIndex, in: text)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text),
              let value = Int(text[range]) else { return nil }
        return value
    }

    private func parseOrder(prefix: String, in text: String) -> Int? {
        let pattern = "^\(NSRegularExpression.escapedPattern(for: prefix))\\s+(\\d+)\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex ..< text.endIndex, in: text)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text),
              let value = Int(text[range]) else { return nil }
        return value
    }

    private static func displayName(from title: String, prefix: String) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        let pattern = "^\(NSRegularExpression.escapedPattern(for: prefix))\\s+\\d+\\s+"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return trimmed }
        let range = NSRange(trimmed.startIndex ..< trimmed.endIndex, in: trimmed)
        let stripped = regex.stringByReplacingMatches(in: trimmed, range: range, withTemplate: "")
        let result = stripped.trimmingCharacters(in: .whitespacesAndNewlines)
        return result.isEmpty ? trimmed : result
    }
}
