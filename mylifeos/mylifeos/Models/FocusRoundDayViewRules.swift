import Foundation

enum FocusRoundTaskCategory: String, CaseIterable, Equatable {
    case career = "事业"
    case family = "家庭"
    case emotion = "情感"
    case health = "健康"
    case custom = "自定义"
}

enum FocusRoundDayViewRules {
    private static let keywords: [FocusRoundTaskCategory: [String]] = [
        .career: ["事业", "工作", "提薪", "职场", "项目", "客户", "开会", "方案", "目标"],
        .family: ["家庭", "家人", "父母", "孩子", "家务"],
        .emotion: ["情感", "恋爱", "伴侣", "关系", "沟通"],
        .health: ["健康", "跑步", "健身", "运动", "睡眠", "减脂"],
    ]

    static func inferCategory(title: String) -> FocusRoundTaskCategory {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        for cat in [FocusRoundTaskCategory.career, .family, .emotion, .health] {
            if (keywords[cat] ?? []).contains(where: { t.contains($0) }) { return cat }
        }
        return .custom
    }

    static func timelineSorted<T>(_ items: [T], startedAt: (T) -> TimeInterval) -> [T] {
        items.sorted { startedAt($0) < startedAt($1) }
    }

    static func formatHeatmapHours(plannedMinutes: Int) -> String {
        let m = max(0, plannedMinutes)
        guard m > 0 else { return "" }
        let hours = Double(m) / 60.0
        let rounded = (hours * 10).rounded() / 10
        if rounded == Double(Int(rounded)) { return "\(Int(rounded))h" }
        return String(format: "%.1fh", rounded)
    }

    static func minutesByDayKey(events: [(dayKey: String, plannedMinutes: Int)]) -> [String: Int] {
        var out: [String: Int] = [:]
        for e in events {
            out[e.dayKey, default: 0] += max(0, e.plannedMinutes)
        }
        return out
    }

    /// 热力图只累计「已结算且成功」的专注分钟，未完成/进行中不计入格子。
    static func completedFocusMinutesByDayKey(
        events: [(dayKey: String, plannedMinutes: Int, settled: Bool, succeeded: Bool)]
    ) -> [String: Int] {
        minutesByDayKey(
            events: events
                .filter { $0.settled && $0.succeeded }
                .map { ($0.dayKey, $0.plannedMinutes) }
        )
    }

    /// 当日专注时长来源仅展示已完成局。
    static func completedFocusSources<T>(
        _ items: [T],
        settled: (T) -> Bool,
        succeeded: (T) -> Bool
    ) -> [T] {
        items.filter { settled($0) && succeeded($0) }
    }

    struct CategorySummary: Equatable {
        let category: FocusRoundTaskCategory
        let completedCount: Int
        let incompleteCount: Int
        let inProgressCount: Int
        let totalPlannedMinutes: Int
        let itemCount: Int
    }

    static func summarizeCategory(
        items: [(taskTitle: String, plannedMinutes: Int, settled: Bool, succeeded: Bool)],
        category: FocusRoundTaskCategory
    ) -> CategorySummary {
        let scoped = items.filter { inferCategory(title: $0.taskTitle) == category }
        var completed = 0
        var incomplete = 0
        var inProgress = 0
        var minutes = 0
        for i in scoped {
            minutes += max(0, i.plannedMinutes)
            if !i.settled {
                inProgress += 1
            } else if i.succeeded {
                completed += 1
            } else {
                incomplete += 1
            }
        }
        return CategorySummary(
            category: category,
            completedCount: completed,
            incompleteCount: incomplete,
            inProgressCount: inProgress,
            totalPlannedMinutes: minutes,
            itemCount: scoped.count
        )
    }
}
