import Foundation

/// 成长卡片展示的三种胜率（默认近 7 天）。
struct GrowthWinRateSnapshot: Equatable, Sendable {
    var windowDays: Int
    var actionWinRatePercent: Int
    var focusWinRatePercent: Int
    var contractWinRatePercent: Int
    var actionCompleted: Int
    var actionTotal: Int
    var focusCompleted: Int
    var focusTotal: Int
    var contractCompleted: Int
    var contractTotal: Int
}

/// 主页「我的成长」胜率汇总（行动 / 专注 / 契约）。
enum GrowthWinRateSummary {
    static let defaultWindowDays = 7

    static func snapshot(
        lastDays: Int = defaultWindowDays,
        now: Date = Date(),
        defaults: UserDefaults = .standard
    ) -> GrowthWinRateSnapshot {
        let action = CommittedActionStore.summarize(lastDays: lastDays, now: now, in: defaults)
        let focus = FocusRoundStatsStore.summarize(
            lastDays: lastDays,
            isAbyssContract: false,
            now: now,
            in: defaults
        )
        let contract = FocusRoundStatsStore.summarize(
            lastDays: lastDays,
            isAbyssContract: true,
            now: now,
            in: defaults
        )

        return GrowthWinRateSnapshot(
            windowDays: max(1, lastDays),
            actionWinRatePercent: action.percent,
            focusWinRatePercent: focus.percent,
            contractWinRatePercent: contract.percent,
            actionCompleted: action.completed,
            actionTotal: action.total,
            focusCompleted: focus.completed,
            focusTotal: focus.total,
            contractCompleted: contract.completed,
            contractTotal: contract.total
        )
    }

    /// 全部历史胜率汇总（胜率详情「总共」三项）。
    static func allTimeSnapshot(
        now: Date = Date(),
        defaults: UserDefaults = .standard
    ) -> GrowthWinRateSnapshot {
        let action = CommittedActionStore.summarizeAllTime(now: now, in: defaults)
        let focus = FocusRoundStatsStore.summarizeAllTime(
            isAbyssContract: false,
            now: now,
            in: defaults
        )
        let contract = FocusRoundStatsStore.summarizeAllTime(
            isAbyssContract: true,
            now: now,
            in: defaults
        )

        return GrowthWinRateSnapshot(
            windowDays: 0,
            actionWinRatePercent: action.percent,
            focusWinRatePercent: focus.percent,
            contractWinRatePercent: contract.percent,
            actionCompleted: action.completed,
            actionTotal: action.total,
            focusCompleted: focus.completed,
            focusTotal: focus.total,
            contractCompleted: contract.completed,
            contractTotal: contract.total
        )
    }
}
