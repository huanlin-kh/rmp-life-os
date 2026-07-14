import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

@main
enum FocusRoundDayViewRulesTest {
    static func main() {
        require(FocusRoundDayViewRules.inferCategory(title: "准备提薪证据") == .career, "career")
        require(FocusRoundDayViewRules.inferCategory(title: "陪孩子写作业") == .family, "family")
        require(FocusRoundDayViewRules.inferCategory(title: "和伴侣沟通一次") == .emotion, "emotion")
        require(FocusRoundDayViewRules.inferCategory(title: "跑步30分钟") == .health, "health")
        require(FocusRoundDayViewRules.inferCategory(title: "清理一个阻塞项") == .custom, "custom")

        struct Item { let id: String; let startedAt: TimeInterval }
        let sorted = FocusRoundDayViewRules.timelineSorted([
            Item(id: "b", startedAt: 200),
            Item(id: "a", startedAt: 100),
        ]) { $0.startedAt }
        require(sorted.map(\.id) == ["a", "b"], "timeline ascending")

        require(FocusRoundDayViewRules.formatHeatmapHours(plannedMinutes: 0) == "", "empty hours")
        require(FocusRoundDayViewRules.formatHeatmapHours(plannedMinutes: 60) == "1h", "1h")
        require(FocusRoundDayViewRules.formatHeatmapHours(plannedMinutes: 156) == "2.6h", "2.6h")

        let minutes = FocusRoundDayViewRules.minutesByDayKey(events: [
            (dayKey: "2026-07-14", plannedMinutes: 60),
            (dayKey: "2026-07-14", plannedMinutes: 30),
            (dayKey: "2026-07-13", plannedMinutes: 90),
        ])
        require(minutes["2026-07-14"] == 90, "day 14 minutes")
        require(minutes["2026-07-13"] == 90, "day 13 minutes")

        let summary = FocusRoundDayViewRules.summarizeCategory(
            items: [
                (taskTitle: "跑步", plannedMinutes: 30, settled: true, succeeded: true),
                (taskTitle: "跑步", plannedMinutes: 20, settled: true, succeeded: false),
                (taskTitle: "开会", plannedMinutes: 60, settled: false, succeeded: false),
            ],
            category: .health
        )
        require(summary.completedCount == 1, "health completed")
        require(summary.incompleteCount == 1, "health incomplete")
        require(summary.inProgressCount == 0, "health in progress")
        require(summary.totalPlannedMinutes == 50, "health minutes")
        require(summary.itemCount == 2, "health item count")

        print("PASS focus round day-view rules")
    }
}
