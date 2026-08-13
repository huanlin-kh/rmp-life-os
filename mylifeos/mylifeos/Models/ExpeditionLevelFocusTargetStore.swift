//
//  ExpeditionLevelFocusTargetStore.swift
//  mylifeos
//
//  蓝图领地关卡：用户自定义「达标累计专注秒数」（与行动页结算共用）。
//

import Foundation

/// 每关「达标所需累计专注秒数」；未设置时用关卡预计分钟 × 60（至少 60 秒）。
enum ExpeditionLevelFocusTargetStore {
    private static let ud = UserDefaults.standard
    private static let key = "expedition_level_required_focus_seconds_v1"

    private static func loadMap() -> [String: Int] {
        guard let data = ud.data(forKey: key),
              let decoded = try? JSONDecoder().decode([String: Int].self, from: data) else { return [:] }
        return decoded
    }

    private static func saveMap(_ m: [String: Int]) {
        guard let data = try? JSONEncoder().encode(m) else { return }
        guard (try? LegacyRuntimeBoundary.authorizeLegacyWrite(key)) != nil else { return }
        try? LegacyRuntimeBoundary.send(.setData(data, key: key), defaults: ud)
    }

    private static func cacheKey(source: TaskItemSource, order: Int) -> String {
        "\(source.rawValue)_\(order)"
    }

    static func requiredSeconds(source: TaskItemSource, order: Int, fallbackMinutes: Int) -> Int {
        let m = loadMap()
        let k = cacheKey(source: source, order: order)
        if let s = m[k], s >= 60 { return s }
        return max(60, fallbackMinutes * 60)
    }

    /// 用户输入为「整分钟」，至少 1 分钟，至多 999 分钟。
    static func setRequiredMinutes(_ minutes: Int, source: TaskItemSource, order: Int) {
        let clampedMin = min(999, max(1, minutes))
        let seconds = max(60, clampedMin * 60)
        var m = loadMap()
        m[cacheKey(source: source, order: order)] = seconds
        saveMap(m)
    }

    static func clearRequiredSeconds(source: TaskItemSource, order: Int) {
        var m = loadMap()
        m.removeValue(forKey: cacheKey(source: source, order: order))
        saveMap(m)
    }
}
