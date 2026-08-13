//
//  ExpeditionStepFocusBridge.swift
//  mylifeos
//
//  蓝图领地：按「分解步骤」分条累计专注；结算时与行动页 `finalizeTaskSettlement` 对接。
//

import Foundation

enum ExpeditionStepFocusBridge {
    private static let ud = UserDefaults.standard
    private static let ctxKey = "expedition_step_focus_ctx_v1"
    private static let accKey = "expedition_step_focus_sec_accum_v2"
    private static let stepTgtOverrideKey = "expedition_step_target_sec_override_v1"

    struct Context: Codable, Equatable {
        let sourceRaw: String
        let levelOrder: Int
        let stepIndex: Int
        let taskId: String
        let stepTargetSeconds: Int
    }

    // MARK: - Pending context（进入专注前写入，结算时消费）

    static func setPending(_ ctx: Context) {
        guard let data = try? JSONEncoder().encode(ctx) else { return }
        guard (try? LegacyRuntimeBoundary.authorizeLegacyWrite(ctxKey)) != nil else { return }
        try? LegacyRuntimeBoundary.send(.setData(data, key: ctxKey), defaults: ud)
    }

    static func clearPending() {
        guard (try? LegacyRuntimeBoundary.authorizeLegacyWrite(ctxKey)) != nil else { return }
        try? LegacyRuntimeBoundary.send(.remove(key: ctxKey), defaults: ud)
    }

    static func peekPending() -> Context? {
        guard let data = ud.data(forKey: ctxKey),
              let c = try? JSONDecoder().decode(Context.self, from: data) else { return nil }
        return c
    }

    /// 与当前结算任务 id 一致时取出并清除（只应消费一次）。
    static func takePendingIfTaskMatches(taskId: String) -> Context? {
        guard let c = peekPending(), c.taskId == taskId else { return nil }
        clearPending()
        return c
    }

    // MARK: - 分步累计秒数

    private static func loadAccMap() -> [String: Int] {
        guard let data = ud.data(forKey: accKey),
              let decoded = try? JSONDecoder().decode([String: Int].self, from: data) else { return [:] }
        return decoded
    }

    private static func saveAccMap(_ m: [String: Int]) {
        guard let data = try? JSONEncoder().encode(m) else { return }
        guard (try? LegacyRuntimeBoundary.authorizeLegacyWrite(accKey)) != nil else { return }
        try? LegacyRuntimeBoundary.send(.setData(data, key: accKey), defaults: ud)
    }

    private static func loadStepTargetMap() -> [String: Int] {
        guard let data = ud.data(forKey: stepTgtOverrideKey),
              let decoded = try? JSONDecoder().decode([String: Int].self, from: data) else { return [:] }
        return decoded
    }

    private static func saveStepTargetMap(_ m: [String: Int]) {
        guard let data = try? JSONEncoder().encode(m) else { return }
        guard (try? LegacyRuntimeBoundary.authorizeLegacyWrite(stepTgtOverrideKey)) != nil else { return }
        try? LegacyRuntimeBoundary.send(.setData(data, key: stepTgtOverrideKey), defaults: ud)
    }

    /// 清除某关全部「单步目标秒数」覆盖（阶段操作保存前调用，再按行写回）。
    static func clearStepTargetOverrides(source: TaskItemSource, order: Int) {
        let prefix = "\(source.rawValue)_\(order)_"
        var m = loadStepTargetMap()
        m = m.filter { !$0.key.hasPrefix(prefix) }
        saveStepTargetMap(m)
    }

    /// 清除某关全部分步累计与目标覆盖（用于删除建筑）。
    static func clearLevelData(source: TaskItemSource, order: Int) {
        let prefix = "\(source.rawValue)_\(order)_"
        var acc = loadAccMap()
        acc = acc.filter { !$0.key.hasPrefix(prefix) }
        saveAccMap(acc)
        var tgt = loadStepTargetMap()
        tgt = tgt.filter { !$0.key.hasPrefix(prefix) }
        saveStepTargetMap(tgt)
    }

    static func setStepTargetOverrideSeconds(source: TaskItemSource, order: Int, stepIndex: Int, seconds: Int) {
        let s = max(60, seconds)
        var m = loadStepTargetMap()
        m[accFieldKey(source: source, order: order, stepIndex: stepIndex)] = s
        saveStepTargetMap(m)
    }

    static func stepTargetOverrideSeconds(source: TaskItemSource, order: Int, stepIndex: Int) -> Int? {
        let v = loadStepTargetMap()[accFieldKey(source: source, order: order, stepIndex: stepIndex)]
        guard let v, v >= 60 else { return nil }
        return v
    }

    private static func accFieldKey(source: TaskItemSource, order: Int, stepIndex: Int) -> String {
        "\(source.rawValue)_\(order)_\(stepIndex)"
    }

    static func addAccumulatedSeconds(source: TaskItemSource, order: Int, stepIndex: Int, delta: Int) {
        guard delta > 0 else { return }
        var m = loadAccMap()
        let k = accFieldKey(source: source, order: order, stepIndex: stepIndex)
        m[k] = (m[k] ?? 0) + delta
        saveAccMap(m)
    }

    static func accumulatedSeconds(source: TaskItemSource, order: Int, stepIndex: Int) -> Int {
        loadAccMap()[accFieldKey(source: source, order: order, stepIndex: stepIndex)] ?? 0
    }

    /// 与关卡 `estimatedMinutes` 均分到各步后，每步目标秒数（与详情面板「建议约 X 分钟」一致）。
    static func stepTargetSeconds(levelEstimatedMinutes: Int, stepIndex: Int, stepCount: Int) -> Int {
        let t = max(1, stepCount)
        let m = max(1, levelEstimatedMinutes)
        let base = m / t
        let rem = m % t
        let mins = max(1, base + (stepIndex < rem ? 1 : 0))
        return mins * 60
    }

    /// 若用户在「阶段操作」里为某步设过目标，优先用覆盖值；否则按 `levelEstimatedMinutes` 均分。
    static func stepTargetSecondsEffective(
        source: TaskItemSource,
        order: Int,
        stepIndex: Int,
        stepCount: Int,
        levelEstimatedMinutes: Int
    ) -> Int {
        if let o = stepTargetOverrideSeconds(source: source, order: order, stepIndex: stepIndex) {
            return o
        }
        return stepTargetSeconds(levelEstimatedMinutes: levelEstimatedMinutes, stepIndex: stepIndex, stepCount: stepCount)
    }

    static func totalAccumulatedForLevel(source: TaskItemSource, order: Int, stepCount: Int) -> Int {
        let n = max(1, stepCount)
        var sum = 0
        for i in 0..<n {
            sum += accumulatedSeconds(source: source, order: order, stepIndex: i)
        }
        return sum
    }

    static func allStepsMeetTargets(source: TaskItemSource, order: Int, stepCount: Int, levelEstimatedMinutes: Int) -> Bool {
        let n = max(1, stepCount)
        for i in 0..<n {
            let tgt = stepTargetSecondsEffective(
                source: source,
                order: order,
                stepIndex: i,
                stepCount: n,
                levelEstimatedMinutes: levelEstimatedMinutes
            )
            if accumulatedSeconds(source: source, order: order, stepIndex: i) < tgt { return false }
        }
        return true
    }
}
