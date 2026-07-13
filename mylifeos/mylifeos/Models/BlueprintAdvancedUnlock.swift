//
//  BlueprintAdvancedUnlock.swift
//  mylifeos
//
//  高级蓝图：完成 3 次领地远征结算 + 累计专注 3 小时 + 生成 1 张认知卡。
//  「终极高级规划能力」独立绑定累计专注 10 小时，不作为基础入口门槛。
//

import Foundation

enum BlueprintAdvancedUnlock {
    private static let expeditionKey = "blueprint_adv_gate_expedition_completions_v1"
    private static let cognitionCardKey = "blueprint_adv_gate_cognition_cards_v1"

    /// 领地战略任务每次完成专注结算 +1（四领地桶）。
    static func recordExpeditionGateCompletion() {
        let n = UserDefaults.standard.integer(forKey: expeditionKey)
        UserDefaults.standard.set(min(999, n + 1), forKey: expeditionKey)
        NotificationCenter.default.post(name: .blueprintAdvancedUnlockProgressChanged, object: nil)
    }

    static func recordCognitionCardGenerated() {
        let n = UserDefaults.standard.integer(forKey: cognitionCardKey)
        UserDefaults.standard.set(min(999, n + 1), forKey: cognitionCardKey)
        NotificationCenter.default.post(name: .blueprintAdvancedUnlockProgressChanged, object: nil)
    }

    static var expeditionCompletions: Int {
        UserDefaults.standard.integer(forKey: expeditionKey)
    }

    static var cognitionCardsGenerated: Int {
        UserDefaults.standard.integer(forKey: cognitionCardKey)
    }

    /// `totalFocusMinutes`：`GameState` / `user_total_focus_minutes_v1` 口径。
    static func isAdvancedBlueprintUnlocked(totalFocusMinutes: Int) -> Bool {
        expeditionCompletions >= 3 && totalFocusMinutes >= 180 && cognitionCardsGenerated >= 1
    }

    /// 终极高级规划能力（原 10 小时里程碑）：仅用于高级规划呈现，不锁基础蓝图。
    static func isUltimatePlanningUnlocked(totalFocusMinutes: Int) -> Bool {
        totalFocusMinutes >= 600
    }
}
