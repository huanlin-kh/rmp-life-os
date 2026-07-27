import Foundation

/// 单次专注局记录（普通专注 / 深渊契约分开统计）。
struct FocusRoundEvent: Codable, Equatable, Identifiable {
    let id: String
    let dayKey: String
    let startedAt: TimeInterval
    let isAbyssContract: Bool
    var settled: Bool
    var succeeded: Bool
    var taskTitle: String
    var plannedMinutes: Int

    init(
        id: String = UUID().uuidString,
        dayKey: String,
        startedAt: TimeInterval,
        isAbyssContract: Bool,
        settled: Bool = false,
        succeeded: Bool = false,
        taskTitle: String = "",
        plannedMinutes: Int = 0
    ) {
        self.id = id
        self.dayKey = dayKey
        self.startedAt = startedAt
        self.isAbyssContract = isAbyssContract
        self.settled = settled
        self.succeeded = succeeded
        self.taskTitle = taskTitle
        self.plannedMinutes = plannedMinutes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        dayKey = try container.decode(String.self, forKey: .dayKey)
        startedAt = try container.decode(TimeInterval.self, forKey: .startedAt)
        isAbyssContract = try container.decode(Bool.self, forKey: .isAbyssContract)
        settled = try container.decodeIfPresent(Bool.self, forKey: .settled) ?? false
        succeeded = try container.decodeIfPresent(Bool.self, forKey: .succeeded) ?? false
        taskTitle = try container.decodeIfPresent(String.self, forKey: .taskTitle) ?? ""
        plannedMinutes = try container.decodeIfPresent(Int.self, forKey: .plannedMinutes) ?? 0
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(dayKey, forKey: .dayKey)
        try container.encode(startedAt, forKey: .startedAt)
        try container.encode(isAbyssContract, forKey: .isAbyssContract)
        try container.encode(settled, forKey: .settled)
        try container.encode(succeeded, forKey: .succeeded)
        try container.encode(taskTitle, forKey: .taskTitle)
        try container.encode(plannedMinutes, forKey: .plannedMinutes)
    }

    private enum CodingKeys: String, CodingKey {
        case id, dayKey, startedAt, isAbyssContract, settled, succeeded, taskTitle, plannedMinutes
    }
}

/// 累计局数弹窗展示项。
struct FocusRoundHistoryItem: Codable, Equatable, Identifiable {
    let id: String
    let roundNumber: Int
    let taskTitle: String
    let plannedMinutes: Int
    let succeeded: Bool
    let settled: Bool
    let dayKey: String
    let dateLabel: String
    let isAbyssContract: Bool
    let startedAt: TimeInterval

    var statusLabel: String {
        guard settled else { return "进行中" }
        return succeeded ? "完成" : "未完成"
    }
}

/// 最高连续行动排行榜单项（按连续局数降序）。
struct FocusConsecutiveStreakRank: Equatable, Identifiable {
    let rank: Int
    let streakCount: Int

    var id: Int { rank }

    var medalEmoji: String? {
        switch rank {
        case 1: return "🥇"
        case 2: return "🥈"
        case 3: return "🥉"
        default: return nil
        }
    }

    var rankTitle: String {
        if let medal = medalEmoji {
            return "\(medal) 第\(rank)名"
        }
        return "第 \(rank) 名"
    }
}

/// 专注局结算结果（按时间顺序追加；`true` = 成功完成）。
enum FocusRoundStatsRules {
    /// 从最近一次结算向前，连续成功的局数。
    static func consecutiveSuccessfulRounds(from outcomes: [Bool]) -> Int {
        var count = 0
        for succeeded in outcomes.reversed() {
            guard succeeded else { break }
            count += 1
        }
        return count
    }

    /// 历史最高连续成功局数（按时间正序扫描）。
    static func highestConsecutiveSuccessfulRounds(from outcomes: [Bool]) -> Int {
        consecutiveStreakLengths(from: outcomes).first ?? 0
    }

    /// 每次打断后的连续成功段长度（不含 0）；按降序排列（可含相同长度多次出现）。
    static func consecutiveStreakLengths(from outcomes: [Bool]) -> [Int] {
        var streaks: [Int] = []
        var current = 0
        for succeeded in outcomes {
            if succeeded {
                current += 1
            } else if current > 0 {
                streaks.append(current)
                current = 0
            }
        }
        if current > 0 {
            streaks.append(current)
        }
        return streaks.sorted(by: >)
    }

    /// 排行榜用：同长度只保留一次（历史最佳按「连续局数」取不同成绩，避免 1 局占两名）。
    static func uniqueConsecutiveStreakLengths(from outcomes: [Bool]) -> [Int] {
        var seen = Set<Int>()
        var unique: [Int] = []
        for length in consecutiveStreakLengths(from: outcomes) {
            guard seen.insert(length).inserted else { continue }
            unique.append(length)
        }
        return unique
    }

    /// 最高连续行动排行：🥇 / 🥈 / 🥉 / 其余名次（按不同连续局数降序）。
    static func rankedConsecutiveStreaks(
        from outcomes: [Bool],
        limit: Int = 20
    ) -> [FocusConsecutiveStreakRank] {
        let capped = max(0, limit)
        return uniqueConsecutiveStreakLengths(from: outcomes)
            .prefix(capped)
            .enumerated()
            .map { index, streak in
                FocusConsecutiveStreakRank(rank: index + 1, streakCount: streak)
            }
    }

    static let missingTaskTitleFallback = "未记录任务名"

    static func displayTaskTitle(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return missingTaskTitleFallback }
        if trimmed == "当前任务" { return missingTaskTitleFallback }
        return trimmed
    }

    static func isMissingTaskTitle(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed == "当前任务" || trimmed == missingTaskTitleFallback
    }

    static func roundDateLabel(startedAt: TimeInterval, now: Date = Date()) -> String {
        let date = Date(timeIntervalSince1970: startedAt)
        var calendar = Calendar.current
        calendar.timeZone = TimeZone.current
        if calendar.isDate(date, inSameDayAs: now) {
            return "今天"
        }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "MM.dd"
        return formatter.string(from: date)
    }

    static func dayHeaderLabel(dayKey: String, now: Date = Date()) -> String {
        if dayKey == FocusRoundStatsRules.dayKey(for: now) { return "今天" }
        let parts = dayKey.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return dayKey }
        return String(format: "%02d.%02d", parts[1], parts[2])
    }

    static func roundHistory(from events: [FocusRoundEvent], now: Date = Date()) -> [FocusRoundHistoryItem] {
        events.enumerated().map { index, event in
            FocusRoundHistoryItem(
                id: event.id,
                roundNumber: index + 1,
                taskTitle: displayTaskTitle(event.taskTitle),
                plannedMinutes: max(0, event.plannedMinutes),
                succeeded: event.succeeded,
                settled: event.settled,
                dayKey: event.dayKey,
                dateLabel: roundDateLabel(startedAt: event.startedAt, now: now),
                isAbyssContract: event.isAbyssContract,
                startedAt: event.startedAt
            )
        }
        .reversed()
    }

    /// 指定自然日的局记录（新→旧）。
    static func roundHistory(
        forDayKey dayKey: String,
        from events: [FocusRoundEvent],
        now: Date = Date()
    ) -> [FocusRoundHistoryItem] {
        roundHistory(from: events, now: now).filter { $0.dayKey == dayKey }
    }

    static func daysWithRounds(from events: [FocusRoundEvent]) -> Set<String> {
        Set(events.map(\.dayKey))
    }

    static func winRatePercent(completedCount: Int, totalCount: Int) -> Int {
        guard totalCount > 0 else { return 0 }
        let raw = (Double(completedCount) / Double(totalCount) * 100).rounded()
        return min(100, max(0, Int(raw)))
    }

    static func summarize(events: [FocusRoundEvent], isAbyssContract: Bool) -> (completed: Int, total: Int, percent: Int) {
        let scoped = events.filter { $0.isAbyssContract == isAbyssContract }
        let total = scoped.count
        let completed = scoped.filter { $0.settled && $0.succeeded }.count
        return (completed, total, winRatePercent(completedCount: completed, totalCount: total))
    }

    static func dayKey(for date: Date) -> String {
        var calendar = Calendar.current
        calendar.timeZone = TimeZone.current
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 1970
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    static func windowStartDayKey(lastDays: Int, now: Date = Date()) -> String {
        var calendar = Calendar.current
        calendar.timeZone = TimeZone.current
        let start = calendar.date(byAdding: .day, value: -(max(1, lastDays) - 1), to: now) ?? now
        return dayKey(for: start)
    }

    /// 早于今天的未结算局记为失败。
    static func resolveExpiredUnsettled(_ events: inout [FocusRoundEvent], now: Date = Date()) {
        let today = dayKey(for: now)
        for idx in events.indices where !events[idx].settled && events[idx].dayKey < today {
            events[idx].settled = true
            events[idx].succeeded = false
        }
    }
}

/// 累计局数 / 连续行动 / 专注&契约胜率持久化。
enum FocusRoundStatsStore {
    static let totalStartedKey = "action_focus_round_total_started_v1"
    static let settlementOutcomesKey = "action_focus_round_settlement_outcomes_v1"
    static let eventsKey = "action_focus_round_events_v1"

    static func recordSessionStarted(
        taskTitle: String = "",
        plannedMinutes: Int = 0,
        isAbyssContract: Bool = false,
        in defaults: UserDefaults = .standard
    ) {
        let next = max(0, defaults.integer(forKey: totalStartedKey)) + 1
        defaults.set(next, forKey: totalStartedKey)

        let resolvedTitle = FocusRoundStatsRules.isMissingTaskTitle(taskTitle)
            ? ""
            : taskTitle.trimmingCharacters(in: .whitespacesAndNewlines)

        var events = loadEvents(from: defaults)
        events.append(
            FocusRoundEvent(
                dayKey: FocusRoundStatsRules.dayKey(for: Date()),
                startedAt: Date().timeIntervalSince1970,
                isAbyssContract: isAbyssContract,
                taskTitle: resolvedTitle,
                plannedMinutes: max(0, plannedMinutes)
            )
        )
        saveEvents(events, to: defaults)
    }

    /// 是否存在尚未结算的开局（用于避免孤儿结算污染连续行动）。
    static func hasOpenSession(in defaults: UserDefaults = .standard) -> Bool {
        loadEvents(from: defaults).contains { !$0.settled }
    }

    /// 结算最近一局开局。无未结算开局时返回 `false`，不写入连续行动结果。
    @discardableResult
    static func recordSessionSettlement(
        succeeded: Bool,
        taskTitle: String? = nil,
        plannedMinutes: Int? = nil,
        in defaults: UserDefaults = .standard
    ) -> Bool {
        var events = loadEvents(from: defaults)
        guard let idx = events.lastIndex(where: { !$0.settled }) else {
            return false
        }
        events[idx].settled = true
        events[idx].succeeded = succeeded
        if let taskTitle,
           FocusRoundStatsRules.isMissingTaskTitle(events[idx].taskTitle),
           !FocusRoundStatsRules.isMissingTaskTitle(taskTitle)
        {
            events[idx].taskTitle = taskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        // 结算时务必写回计划时长，避免开局分钟丢失导致成长值少记。
        if let plannedMinutes, plannedMinutes > 0 {
            events[idx].plannedMinutes = max(events[idx].plannedMinutes, plannedMinutes)
        }
        saveEvents(events, to: defaults)

        var outcomes = loadSettlementOutcomes(from: defaults)
        outcomes.append(succeeded)
        guard let data = try? JSONEncoder().encode(outcomes) else { return true }
        defaults.set(data, forKey: settlementOutcomesKey)
        return true
    }

    /// 补写最近一局缺失的任务名（开局时任务尚未就绪时用）。
    static func patchLatestSessionTaskTitle(
        _ taskTitle: String,
        plannedMinutes: Int? = nil,
        in defaults: UserDefaults = .standard
    ) {
        guard !FocusRoundStatsRules.isMissingTaskTitle(taskTitle) else { return }
        var events = loadEvents(from: defaults)
        guard let idx = events.indices.last else { return }
        var changed = false
        if FocusRoundStatsRules.isMissingTaskTitle(events[idx].taskTitle) {
            events[idx].taskTitle = taskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            changed = true
        }
        if let plannedMinutes, events[idx].plannedMinutes <= 0, plannedMinutes > 0 {
            events[idx].plannedMinutes = plannedMinutes
            changed = true
        }
        if changed {
            saveEvents(events, to: defaults)
        }
    }

    static func totalStartedCount(in defaults: UserDefaults = .standard) -> Int {
        max(0, defaults.integer(forKey: totalStartedKey))
    }

    static func consecutiveSuccessfulCount(in defaults: UserDefaults = .standard) -> Int {
        FocusRoundStatsRules.consecutiveSuccessfulRounds(
            from: settledOutcomes(in: defaults, persistExpiry: true)
        )
    }

    static func highestConsecutiveSuccessfulCount(in defaults: UserDefaults = .standard) -> Int {
        FocusRoundStatsRules.highestConsecutiveSuccessfulRounds(
            from: settledOutcomes(in: defaults, persistExpiry: true)
        )
    }

    static func rankedConsecutiveStreaks(
        limit: Int = 20,
        in defaults: UserDefaults = .standard
    ) -> [FocusConsecutiveStreakRank] {
        FocusRoundStatsRules.rankedConsecutiveStreaks(
            from: settledOutcomes(in: defaults, persistExpiry: true),
            limit: limit
        )
    }

    /// UI 只读路径：不过期写入，避免 `@AppStorage` 订阅下 body 重入死循环。
    static func consecutiveSuccessfulCountForDisplay(in defaults: UserDefaults = .standard) -> Int {
        FocusRoundStatsRules.consecutiveSuccessfulRounds(
            from: settledOutcomes(in: defaults, persistExpiry: false)
        )
    }

    static func highestConsecutiveSuccessfulCountForDisplay(in defaults: UserDefaults = .standard) -> Int {
        FocusRoundStatsRules.highestConsecutiveSuccessfulRounds(
            from: settledOutcomes(in: defaults, persistExpiry: false)
        )
    }

    static func rankedConsecutiveStreaksForDisplay(
        limit: Int = 20,
        in defaults: UserDefaults = .standard
    ) -> [FocusConsecutiveStreakRank] {
        FocusRoundStatsRules.rankedConsecutiveStreaks(
            from: settledOutcomes(in: defaults, persistExpiry: false),
            limit: limit
        )
    }

    static func roundHistoryForDisplay(now: Date = Date(), in defaults: UserDefaults = .standard) -> [FocusRoundHistoryItem] {
        var events = loadEvents(from: defaults)
        FocusRoundStatsRules.resolveExpiredUnsettled(&events, now: now)
        return FocusRoundStatsRules.roundHistory(from: events, now: now)
    }

    static func daysWithRoundsForDisplay(now: Date = Date(), in defaults: UserDefaults = .standard) -> Set<String> {
        var events = loadEvents(from: defaults)
        FocusRoundStatsRules.resolveExpiredUnsettled(&events, now: now)
        return FocusRoundStatsRules.daysWithRounds(from: events)
    }

    /// 连续行动以事件库结算结果为准；旧版 outcomes 仅作空库兜底。
    private static func settledOutcomes(in defaults: UserDefaults, persistExpiry: Bool) -> [Bool] {
        var events = loadEvents(from: defaults)
        FocusRoundStatsRules.resolveExpiredUnsettled(&events, now: Date())
        if persistExpiry {
            saveEvents(events, to: defaults)
        }
        let fromEvents = events.filter(\.settled).map(\.succeeded)
        if !fromEvents.isEmpty {
            return fromEvents
        }
        return loadSettlementOutcomes(from: defaults)
    }

    static func roundHistory(now: Date = Date(), in defaults: UserDefaults = .standard) -> [FocusRoundHistoryItem] {
        var events = loadEvents(from: defaults)
        FocusRoundStatsRules.resolveExpiredUnsettled(&events, now: now)
        saveEvents(events, to: defaults)
        return FocusRoundStatsRules.roundHistory(from: events, now: now)
    }

    static func roundHistory(
        forDayKey dayKey: String,
        now: Date = Date(),
        in defaults: UserDefaults = .standard
    ) -> [FocusRoundHistoryItem] {
        var events = loadEvents(from: defaults)
        FocusRoundStatsRules.resolveExpiredUnsettled(&events, now: now)
        saveEvents(events, to: defaults)
        return FocusRoundStatsRules.roundHistory(forDayKey: dayKey, from: events, now: now)
    }

    static func daysWithRounds(now: Date = Date(), in defaults: UserDefaults = .standard) -> Set<String> {
        var events = loadEvents(from: defaults)
        FocusRoundStatsRules.resolveExpiredUnsettled(&events, now: now)
        saveEvents(events, to: defaults)
        return FocusRoundStatsRules.daysWithRounds(from: events)
    }

    static func summarize(
        lastDays: Int = GrowthWinRateSummary.defaultWindowDays,
        isAbyssContract: Bool,
        now: Date = Date(),
        in defaults: UserDefaults = .standard
    ) -> (completed: Int, total: Int, percent: Int) {
        var events = loadEvents(from: defaults)
        FocusRoundStatsRules.resolveExpiredUnsettled(&events, now: now)

        let startKey = FocusRoundStatsRules.windowStartDayKey(lastDays: lastDays, now: now)
        let windowed = events.filter { $0.dayKey >= startKey }
        return FocusRoundStatsRules.summarize(events: windowed, isAbyssContract: isAbyssContract)
    }

    /// 全部历史专注 / 契约胜率汇总（胜率详情「总共」）。
    static func summarizeAllTime(
        isAbyssContract: Bool,
        now: Date = Date(),
        in defaults: UserDefaults = .standard
    ) -> (completed: Int, total: Int, percent: Int) {
        var events = loadEvents(from: defaults)
        FocusRoundStatsRules.resolveExpiredUnsettled(&events, now: now)
        return FocusRoundStatsRules.summarize(events: events, isAbyssContract: isAbyssContract)
    }

    static func loadSettlementOutcomes(from defaults: UserDefaults = .standard) -> [Bool] {
        guard let data = defaults.data(forKey: settlementOutcomesKey),
              let decoded = try? JSONDecoder().decode([Bool].self, from: data)
        else { return [] }
        return decoded
    }

    static func loadEvents(from defaults: UserDefaults = .standard) -> [FocusRoundEvent] {
        guard let data = defaults.data(forKey: eventsKey),
              let decoded = try? JSONDecoder().decode([FocusRoundEvent].self, from: data)
        else { return [] }
        return decoded
    }

    private static func saveEvents(_ events: [FocusRoundEvent], to defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(events) else { return }
        defaults.set(data, forKey: eventsKey)
    }
}
