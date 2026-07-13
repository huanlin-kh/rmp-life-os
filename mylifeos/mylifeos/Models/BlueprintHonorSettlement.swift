//
//  BlueprintHonorSettlement.swift
//  mylifeos
//
//  行动页完成专注后：荣耀结算式蓝图推进文案（本周领域数、恢复推进、连续推进天数）。
//

import Foundation

enum BlueprintHonorSettlement {
    private static let storageKey = "honor_blueprint_push_state_v1"

    private struct Persisted: Codable, Equatable {
        /// `Calendar` ISO 周序号，如 2026-W19
        var weekId: String
        /// 本周至少完成过 1 次任务的领域桶（`TaskItemSource.rawValue` 主四源合并 P2）
        var weeklyBucketKeys: [String]
        /// 各领域桶上次产生「计为连续天」的日历日 tag（yyyy-MM-dd）
        var lastStreakDay: [String: String]
        /// 以 `lastStreakDay` 为结束日的连续推进天数
        var streakByBucket: [String: Int]
    }

    private static let empty = Persisted(
        weekId: "",
        weeklyBucketKeys: [],
        lastStreakDay: [:],
        streakByBucket: [:]
    )

    private static func load() -> Persisted {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let d = try? JSONDecoder().decode(Persisted.self, from: data) else {
            return empty
        }
        return d
    }

    private static func save(_ p: Persisted) {
        guard let data = try? JSONEncoder().encode(p) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    /// 荣耀页承接：本周已推进的领域展示名（顺序与解锁顺序一致）。
    static func weeklyProgressDomainTitles(displayName: (TaskItemSource) -> String) -> [String] {
        let p = load()
        return p.weeklyBucketKeys.compactMap { raw in
            guard let src = TaskItemSource(rawValue: raw) else { return nil }
            let t = displayName(src).trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? src.blueprintDefaultDisplayName : t
        }
    }

    static var weeklyDistinctDomainCount: Int {
        load().weeklyBucketKeys.count
    }

    private static func calendarDayTag(for date: Date = Date()) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    private static func previousCalendarDayTag(from day: String) -> String? {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: day) else { return nil }
        guard let prev = Calendar.current.date(byAdding: .day, value: -1, to: d) else { return nil }
        return f.string(from: prev)
    }

    private static func isoWeekId(for date: Date = Date()) -> String {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = TimeZone.current
        let y = cal.component(.yearForWeekOfYear, from: date)
        let w = cal.component(.weekOfYear, from: date)
        return String(format: "%d-W%02d", y, w)
    }

    /// 与蓝图四块领地一致；P2 与主源合并为同一领域桶。
    static func domainBucket(for source: TaskItemSource) -> TaskItemSource? {
        switch source {
        case .expedition, .expeditionP2: return .expedition
        case .cognitionBreakdown, .cognitionBreakdownP2: return .cognitionBreakdown
        case .taskBreakdown, .taskBreakdownP2: return .taskBreakdown
        case .reframe, .reframeP2: return .reframe
        }
    }

    /// 完成前：同领域桶上一条已完成任务距今天数（不含当前将完成项）。
    static func daysSinceLastCompletedSameBucket(
        bucket: TaskItemSource,
        excludingTaskId: String,
        tasks: [TaskItem]
    ) -> Int? {
        let doneDates = tasks
            .filter { $0.id != excludingTaskId }
            .filter { domainBucket(for: $0.source) == bucket }
            .filter { $0.status == .completed }
            .compactMap(\.completedAtTimeInterval)
        guard let latest = doneDates.max() else { return nil }
        return max(0, Int((Date().timeIntervalSince1970 - latest) / 86_400))
    }

    /// 返回展示行（顺序：本周领域数 → 恢复推进 → 连续天）。非蓝图领域桶返回空。
    static func linesAfterCompletingTask(
        completedTask: TaskItem,
        allTasksBeforeMarkingComplete: [TaskItem],
        territoryDisplayName: (TaskItemSource) -> String
    ) -> [String] {
        guard let bucket = domainBucket(for: completedTask.source) else { return [] }

        let bucketKey = bucket.rawValue
        let today = calendarDayTag()
        var p = load()

        let weekNow = isoWeekId()
        if p.weekId != weekNow {
            p.weekId = weekNow
            p.weeklyBucketKeys = []
        }

        if !p.weeklyBucketKeys.contains(bucketKey) {
            p.weeklyBucketKeys.append(bucketKey)
        }

        let priorDays = daysSinceLastCompletedSameBucket(
            bucket: bucket,
            excludingTaskId: completedTask.id,
            tasks: allTasksBeforeMarkingComplete
        )
        let wasLongStall = (priorDays ?? 0) >= 5

        let lastDay = p.lastStreakDay[bucketKey] ?? ""
        let prevStreak = p.streakByBucket[bucketKey] ?? 0
        let yesterday = previousCalendarDayTag(from: today)

        if lastDay == today {
            // 同日多次完成：周列表已含，连续天不变
        } else if lastDay.isEmpty {
            p.streakByBucket[bucketKey] = 1
            p.lastStreakDay[bucketKey] = today
        } else if lastDay == yesterday {
            p.streakByBucket[bucketKey] = max(1, prevStreak + 1)
            p.lastStreakDay[bucketKey] = today
        } else {
            p.streakByBucket[bucketKey] = 1
            p.lastStreakDay[bucketKey] = today
        }

        save(p)

        let domainLabel = territoryDisplayName(bucket).trimmingCharacters(in: .whitespacesAndNewlines)
        let title = domainLabel.isEmpty ? bucket.blueprintDefaultDisplayName : domainLabel

        let weekCount = max(1, p.weeklyBucketKeys.count)
        var lines: [String] = [
            "本周推进 \(weekCount) 个领域",
        ]
        if wasLongStall {
            lines.append("\(title)恢复推进")
        }
        let streak = p.streakByBucket[bucketKey] ?? 1
        lines.append("\(title)连续推进 \(streak) 天")
        return lines
    }
}
