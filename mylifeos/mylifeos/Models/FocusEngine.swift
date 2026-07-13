//
//  FocusEngine.swift
//  mylifeos
//
//  「深渊模式」与专注会话的后台时间监控：切屏累计写入 UserDefaults，
//  避免杀进程后丢失已计入的后台时长。
//

import Foundation

/// 专注期间前后台与「深渊模式」累计切屏时间的底层状态（UserDefaults 持久化）。
enum FocusEngine {
    private static let defaults = UserDefaults.standard

    /// 最近一次从后台回到前台时闭合的那一段「在后台」秒数（供 UI 提示用）。
    private(set) static var lastClosedBackgroundSegmentSeconds: Int = 0

    private static let abyssSessionActiveKey = "focus_engine_abyss_session_active_v1"
    private static let abyssTaskIdKey = "focus_engine_abyss_task_id_v1"
    private static let abyssAccumulatedBackgroundSecondsKey = "focus_engine_abyss_accum_bg_sec_v1"
    private static let abyssBackgroundOpenSinceKey = "focus_engine_abyss_bg_open_ts_v1"
    private static let abyssFailPendingKey = "focus_engine_abyss_fail_pending_v1"

    /// 进程启动后调用：将上次未闭合的「在后台」区间折入累计，若累计 >30s 则标记待展示中断。
    static func reconcileAfterProcessLaunch() {
        guard defaults.bool(forKey: abyssSessionActiveKey) else { return }
        flushOpenBackgroundSegmentIfAny()
        markFailPendingIfAccumulatedExceedsGrace()
    }

    /// 开始一场「深渊监控」会话（仅当用户以深渊模式开始计时时调用）。
    static func beginAbyssSession(taskId: String) {
        lastClosedBackgroundSegmentSeconds = 0
        defaults.set(true, forKey: abyssSessionActiveKey)
        defaults.set(taskId, forKey: abyssTaskIdKey)
        defaults.set(0, forKey: abyssAccumulatedBackgroundSecondsKey)
        defaults.set(0.0, forKey: abyssBackgroundOpenSinceKey)
        defaults.set(false, forKey: abyssFailPendingKey)
    }

    /// 结束监控并清除磁盘状态（退出专注、完成任务、重置主页等）。
    static func endAbyssSession() {
        if defaults.bool(forKey: abyssSessionActiveKey) {
            flushOpenBackgroundSegmentIfAny()
        }
        defaults.set(false, forKey: abyssSessionActiveKey)
        defaults.removeObject(forKey: abyssTaskIdKey)
        defaults.set(0, forKey: abyssAccumulatedBackgroundSecondsKey)
        defaults.set(0.0, forKey: abyssBackgroundOpenSinceKey)
        defaults.set(false, forKey: abyssFailPendingKey)
    }

    /// 「重新开始」后清零累计后台秒数与待失败标记，保留同一条任务的深渊监控。
    static func prepareAbyssSessionResumeAfterRestart() {
        guard defaults.bool(forKey: abyssSessionActiveKey) else { return }
        defaults.set(0, forKey: abyssAccumulatedBackgroundSecondsKey)
        defaults.set(0.0, forKey: abyssBackgroundOpenSinceKey)
        defaults.set(false, forKey: abyssFailPendingKey)
    }

    /// 当前是否存在深渊监控会话。
    static var isAbyssSessionActive: Bool {
        defaults.bool(forKey: abyssSessionActiveKey)
    }

    /// 应用进入后台：若未主动暂停，则开始或延续一段「在后台」计时（写入 open 时间戳）。
    static func sceneDidEnterBackground(isPaused: Bool) {
        guard defaults.bool(forKey: abyssSessionActiveKey), !isPaused else { return }
        if defaults.double(forKey: abyssBackgroundOpenSinceKey) <= 0 {
            defaults.set(Date().timeIntervalSince1970, forKey: abyssBackgroundOpenSinceKey)
        }
    }

    /// 应用回到前台：闭合当前后台段并累计；超过 30 秒累计则置失败待展示。
    static func sceneDidBecomeActive() {
        guard defaults.bool(forKey: abyssSessionActiveKey) else { return }
        flushOpenBackgroundSegmentIfAny()
        markFailPendingIfAccumulatedExceedsGrace()
    }

    /// 若待失败标记与当前任务一致，消费该标记并返回 true（用于首次进入战斗页时补弹层）。
    static func consumeFailPendingIfMatches(taskId: String?) -> Bool {
        guard defaults.bool(forKey: abyssFailPendingKey),
              let expected = defaults.string(forKey: abyssTaskIdKey),
              let tid = taskId,
              tid == expected else { return false }
        defaults.set(false, forKey: abyssFailPendingKey)
        return true
    }

    /// 不消费：仅检查是否应在当前任务上展示深渊失败。
    static func isFailPending(for taskId: String?) -> Bool {
        guard defaults.bool(forKey: abyssFailPendingKey),
              let expected = defaults.string(forKey: abyssTaskIdKey),
              let tid = taskId else { return false }
        return tid == expected
    }

    /// 当前累计后台秒数（调试用 / UI 可选展示）。
    static func currentAccumulatedBackgroundSeconds() -> Int {
        defaults.integer(forKey: abyssAccumulatedBackgroundSecondsKey)
    }

    private static func flushOpenBackgroundSegmentIfAny() {
        let open = defaults.double(forKey: abyssBackgroundOpenSinceKey)
        guard open > 0 else {
            lastClosedBackgroundSegmentSeconds = 0
            return
        }
        let add = max(0, Int(Date().timeIntervalSince1970 - open))
        lastClosedBackgroundSegmentSeconds = add
        let prev = defaults.integer(forKey: abyssAccumulatedBackgroundSecondsKey)
        defaults.set(prev + add, forKey: abyssAccumulatedBackgroundSecondsKey)
        defaults.set(0.0, forKey: abyssBackgroundOpenSinceKey)
    }

    private static func markFailPendingIfAccumulatedExceedsGrace() {
        let accum = defaults.integer(forKey: abyssAccumulatedBackgroundSecondsKey)
        if accum > 30 {
            defaults.set(true, forKey: abyssFailPendingKey)
        }
    }
}
