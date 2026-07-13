//
//  TerritoryPlanningActionResources.swift
//  mylifeos
//
//  7/7 设置时间资源 · 判断蓝图能不能落地
//

import Foundation

struct TerritoryPlanningResourceChoice: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String

    static func label(for id: String, in catalog: [TerritoryPlanningResourceChoice]) -> String? {
        catalog.first(where: { $0.id == id })?.title
    }

    static func resolvedLabel(
        optionId: String,
        customNote: String,
        catalog: [TerritoryPlanningResourceChoice]
    ) -> String {
        let trimmedCustom = customNote.trimmingCharacters(in: .whitespacesAndNewlines)
        if optionId == "custom" { return trimmedCustom }
        if let title = label(for: optionId, in: catalog), !title.isEmpty { return title }
        return trimmedCustom
    }
}

struct TerritoryPlanningActionResources: Equatable {
    var weeklyDaysOptionId: String = "4to5"
    var weeklyDaysNote: String = ""
    var budgetOptionId: String = ""
    var budgetNote: String = ""
    var helpOptionId: String = ""
    var helpNote: String = ""
    var assetsOptionId: String = ""
    var assetsNote: String = ""
    var deadlineNote: String = ""

    static let dailyTimeCatalog: [TerritoryPlanningResourceChoice] = [
        .init(id: "under30", title: "30 分钟以内", subtitle: "轻松启动"),
        .init(id: "30to60", title: "30 分钟 - 1 小时", subtitle: "稳步前进"),
        .init(id: "1to2", title: "1 - 2 小时", subtitle: "高效推进"),
        .init(id: "2plus", title: "2 小时以上", subtitle: "全力以赴"),
    ]

    static let weeklyDaysCatalog: [TerritoryPlanningResourceChoice] = [
        .init(id: "2to3", title: "每周 2-3 天", subtitle: "业余推进"),
        .init(id: "4to5", title: "每周 4-5 天", subtitle: "稳定节奏"),
        .init(id: "6to7", title: "每周 6-7 天", subtitle: "高强度"),
        .init(id: "custom", title: "自定义", subtitle: ""),
    ]

    static let budgetCatalog: [TerritoryPlanningResourceChoice] = [
        .init(id: "none", title: "几乎无预算", subtitle: "零成本优先"),
        .init(id: "limited", title: "预算有限", subtitle: "小步试错"),
        .init(id: "dedicated", title: "有专项预算", subtitle: "可投入工具/外包"),
        .init(id: "custom", title: "自定义", subtitle: ""),
    ]

    static let helpCatalog: [TerritoryPlanningResourceChoice] = [
        .init(id: "solo", title: "独立完成", subtitle: "自己推进"),
        .init(id: "occasional", title: "偶尔有人帮", subtitle: "零散支持"),
        .init(id: "partner", title: "有固定搭档", subtitle: "协作/外包"),
        .init(id: "custom", title: "自定义", subtitle: ""),
    ]

    static let assetsCatalog: [TerritoryPlanningResourceChoice] = [
        .init(id: "from_scratch", title: "从零开始", subtitle: "暂无现成素材"),
        .init(id: "partial", title: "有部分素材", subtitle: "文档/想法/片段"),
        .init(id: "rich_ui", title: "已有大量 UI", subtitle: "设计或界面资产"),
        .init(id: "custom", title: "自定义", subtitle: ""),
    ]

    func resolvedWeeklyDays() -> String {
        TerritoryPlanningResourceChoice.resolvedLabel(
            optionId: weeklyDaysOptionId,
            customNote: weeklyDaysNote,
            catalog: Self.weeklyDaysCatalog
        )
    }

    func resolvedBudget() -> String {
        TerritoryPlanningResourceChoice.resolvedLabel(
            optionId: budgetOptionId,
            customNote: budgetNote,
            catalog: Self.budgetCatalog
        )
    }

    func resolvedHelp() -> String {
        TerritoryPlanningResourceChoice.resolvedLabel(
            optionId: helpOptionId,
            customNote: helpNote,
            catalog: Self.helpCatalog
        )
    }

    func resolvedAssets() -> String {
        TerritoryPlanningResourceChoice.resolvedLabel(
            optionId: assetsOptionId,
            customNote: assetsNote,
            catalog: Self.assetsCatalog
        )
    }

    func contextLines(dailyTimeOptionId: String, dailyTime: String, customDailyTime: String) -> [String] {
        let daily = TerritoryPlanningResourceChoice.resolvedLabel(
            optionId: dailyTimeOptionId,
            customNote: customDailyTime,
            catalog: Self.dailyTimeCatalog
        )
        var lines: [String] = []
        if !daily.isEmpty { lines.append("每天投入：\(daily)") }

        let weekly = resolvedWeeklyDays()
        if !weekly.isEmpty { lines.append("每周投入：\(weekly)") }

        let budget = resolvedBudget()
        if !budget.isEmpty { lines.append("预算：\(budget)") }

        let help = resolvedHelp()
        if !help.isEmpty { lines.append("协作支持：\(help)") }

        let assets = resolvedAssets()
        if !assets.isEmpty { lines.append("现有素材：\(assets)") }

        let deadline = deadlineNote.trimmingCharacters(in: .whitespacesAndNewlines)
        if !deadline.isEmpty { lines.append("截止日期：\(deadline)") }

        return lines
    }
}
