//
//  InsightGoalBlueprintBridge.swift
//  mylifeos
//
//  「我有目标想做」结果页 ↔ 蓝图领地：创建/同步与跨 Tab 跳转约定。
//

import Foundation

enum GoalBlueprintNavigation: Equatable {
    case fullMap
    case levelDetail(order: Int = 1)
    case keyActions(order: Int = 1)
}

enum InsightGoalBlueprintBridge {
    static let createdSourcesStorageKey = "blueprint_created_sources_v1"
    static let pendingTerritoryOpenKey = "pending_blueprint_goal_territory_open_v1"
    static let pendingLevelOrderKey = "pending_blueprint_territory_resume_level_order_v1"
    static let pendingLevelRouteTabKey = "pending_blueprint_level_route_tab_v1"

    private static let slotSources: [TaskItemSource] = [
        .expedition, .cognitionBreakdown, .taskBreakdown, .reframe,
    ]

    /// 确保目标领地在蓝图页存在，并写入阶段/关卡/关键动作快照。
    @discardableResult
    static func ensureGoalTerritory(goalText: String, expectedGoal: String = "") -> TaskItemSource {
        let store = ExpeditionBlueprintStore.shared
        let trimmedGoal = goalText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedExpected = expectedGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let ultimate = trimmedExpected.isEmpty
            ? (trimmedGoal.isEmpty ? "设定你的目标" : trimmedGoal)
            : trimmedExpected
        let displayName = territoryDisplayName(from: trimmedGoal.isEmpty ? ultimate : trimmedGoal)

        let source = resolveSource(store: store, displayName: displayName)
        markTerritoryCreated(source)
        store.updateDisplayName(displayName, for: source)
        store.updatePlan(
            ultimateGoal: ultimate,
            pathMilestones: genericPathMilestones(),
            for: source
        )
        store.setGeneratedLevels(genericStarterLevels(), for: source)
        return source
    }

    static func openNavigationPayload(
        for destination: GoalBlueprintNavigation,
        goalText: String,
        expectedGoal: String = ""
    ) -> [String: Any] {
        let source = ensureGoalTerritory(goalText: goalText, expectedGoal: expectedGoal)
        var payload: [String: Any] = ["sourceRaw": source.rawValue]
        switch destination {
        case .fullMap:
            break
        case .levelDetail(let order):
            payload["levelOrder"] = max(1, order)
            payload["routeTab"] = 0
        case .keyActions(let order):
            payload["levelOrder"] = max(1, order)
            payload["routeTab"] = 1
        }
        return payload
    }

    static func persistPendingOpen(from payload: [String: Any]) {
        let raw = (payload["sourceRaw"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !raw.isEmpty else { return }
        UserDefaults.standard.set(raw, forKey: pendingTerritoryOpenKey)
        if let order = payload["levelOrder"] as? Int {
            UserDefaults.standard.set(max(1, order), forKey: pendingLevelOrderKey)
        } else {
            UserDefaults.standard.removeObject(forKey: pendingLevelOrderKey)
        }
        if let tab = payload["routeTab"] as? Int {
            UserDefaults.standard.set(tab, forKey: pendingLevelRouteTabKey)
        } else {
            UserDefaults.standard.removeObject(forKey: pendingLevelRouteTabKey)
        }
    }

    static func consumePendingTerritorySourceRaw() -> String? {
        let raw = UserDefaults.standard.string(forKey: pendingTerritoryOpenKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !raw.isEmpty else { return nil }
        UserDefaults.standard.removeObject(forKey: pendingTerritoryOpenKey)
        return raw
    }

    // MARK: - Private

    private static func territoryDisplayName(from goal: String) -> String {
        let trimmed = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "新领地" }
        if trimmed.count <= 20 { return trimmed }
        return String(trimmed.prefix(18)) + "…"
    }

    private static func resolveSource(store: ExpeditionBlueprintStore, displayName: String) -> TaskItemSource {
        for source in slotSources {
            let name = store.displayName(for: source).trimmingCharacters(in: .whitespacesAndNewlines)
            if name == displayName {
                return source
            }
        }
        let created = createdSources()
        if let empty = slotSources.first(where: { !created.contains($0) }) {
            return empty
        }
        return slotSources.first(where: { created.contains($0) }) ?? .expedition
    }

    private static func createdSources() -> [TaskItemSource] {
        let raw = UserDefaults.standard.string(forKey: createdSourcesStorageKey) ?? ""
        return BlueprintStrategyAdvisor.createdSources(from: raw)
    }

    private static func markTerritoryCreated(_ source: TaskItemSource) {
        var list = createdSources()
        guard !list.contains(source) else { return }
        list.append(source)
        UserDefaults.standard.set(list.map(\.rawValue).joined(separator: ","), forKey: createdSourcesStorageKey)
    }

    private static func genericPathMilestones() -> [String] {
        [
            "阶段 1 · 现状梳理 (1-2周)",
            "阶段 2 · 关键突破 (1-3月)",
            "阶段 3 · 稳定推进 (3-6月)",
            "阶段 4 · 达成目标",
        ]
    }

    private static func genericStarterLevels() -> [ExpeditionGeneratedLevel] {
        let level1Steps = [
            "梳理现状与核心差距",
            "拆解第一个可执行里程碑",
            "设定本周可验证的小目标",
            "执行并记录第一次推进",
            "复盘并调整下一步",
        ]
        let level1Detail = (
            "关卡目标：明确当前进展与差距；列出第一个最小行动；设定本周可验证的小目标。" +
            "关键动作：" + level1Steps.joined(separator: "。") + "。"
        )
        return [
            ExpeditionGeneratedLevel(
                order: 1,
                title: "梳理现状，明确差距",
                detail: level1Detail,
                estimatedMinutes: 80,
                milestoneSteps: level1Steps
            ),
            ExpeditionGeneratedLevel(
                order: 2,
                title: "关键突破",
                detail: "完成标准：完成第一个里程碑的关键动作，并记录可验证的推进结果。",
                estimatedMinutes: 120
            ),
            ExpeditionGeneratedLevel(
                order: 3,
                title: "稳定推进",
                detail: "完成标准：连续两周保持推进节奏，并完成一次阶段复盘。",
                estimatedMinutes: 150
            ),
            ExpeditionGeneratedLevel(
                order: 4,
                title: "达成目标",
                detail: "完成标准：对照期望目标完成最终验收与复盘。",
                estimatedMinutes: 180
            ),
        ]
    }
}
