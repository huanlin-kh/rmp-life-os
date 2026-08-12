import Foundation

/// 成长值 = 成功完成的有效专注时间永久累计值（唯一演算入口）。
///
/// 每满 15 分钟成功专注 +1；失败不增不减；深渊不改变倍率；任务/里程碑/关卡不额外计分。
enum GrowthValueRules {
    static let minutesPerUnit = 15

    /// 单次专注成功结算后应增加的成长值。
    static func growthFromSuccessfulFocus(minutes: Int) -> Int {
        max(0, minutes) / minutesPerUnit
    }

    /// 成长值换算为累计有效行动分钟数。
    static func effectiveMinutes(fromGrowthValue value: Int) -> Int {
        max(0, value) * minutesPerUnit
    }

    /// 由多局「已结算且成功」的计划分钟汇总成长值（唯一累计口径）。
    static func totalFromSuccessfulSessions(minutesList: [Int]) -> Int {
        minutesList.reduce(0) { $0 + growthFromSuccessfulFocus(minutes: $1) }
    }

    /// 例如：`52小时45分钟有效行动`。
    static func formattedEffectiveActionDuration(minutes: Int) -> String {
        let total = max(0, minutes)
        let hours = total / 60
        let mins = total % 60
        if hours > 0, mins > 0 {
            return "\(hours)小时\(mins)分钟"
        }
        if hours > 0 {
            return "\(hours)小时"
        }
        return "\(mins)分钟"
    }
}

/// 成长值持久化（只增不减）。
enum GrowthValueStore {
    static let totalKey = "action_growth_value_total_v1"

    static func total(in defaults: UserDefaults = .standard) -> Int {
        max(0, defaults.integer(forKey: totalKey))
    }

    static func addFromSuccessfulFocus(minutes: Int, in defaults: UserDefaults = .standard) {
        let delta = GrowthValueRules.growthFromSuccessfulFocus(minutes: minutes)
        guard delta > 0 else { return }
        defaults.set(total(in: defaults) + delta, forKey: totalKey)
    }

    /// 用成功局的计划分钟全量覆写成长值（由专注局记录重算）。
    static func replaceTotal(fromSuccessfulMinutes minutesList: [Int], in defaults: UserDefaults = .standard) {
        let next = GrowthValueRules.totalFromSuccessfulSessions(minutesList: minutesList)
        defaults.set(max(0, next), forKey: totalKey)
    }
}
