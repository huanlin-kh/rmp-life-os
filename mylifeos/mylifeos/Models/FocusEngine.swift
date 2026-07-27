//
//  FocusEngine.swift
//  mylifeos
//
//  「深渊模式」切屏监控：三次警告、第四次失败；单次离屏 >30s 失败；
//  关闭 App（会话未结束）下次启动失败。状态写入 UserDefaults，防止杀进程丢失。
//

import Foundation

/// 深渊切屏离开结果（供 UI 提示）。
enum FocusAbyssLeaveOutcome: Equatable {
    case ignored
    case warned(count: Int, remaining: Int)
    case failed(FocusAbyssFailReason)
}

enum FocusAbyssFailReason: String, Equatable {
    case fourthSwitch
    case singleLeaveExceeded30s
    case appClosed
}

/// 专注期间前后台与「深渊模式」切屏计数 / 单次离屏的底层状态（UserDefaults 持久化）。
enum FocusEngine {
    private static let defaults = UserDefaults.standard

    /// 前 N 次切屏为警告；第 N+1 次失败。
    static let softWarnLimit = 3
    /// 单次离屏超过该秒数即失败（与切屏次数无关）。
    static let singleLeaveFailSeconds = 30

    /// 最近一次从后台回到前台时闭合的那一段「在后台」秒数（供 UI 提示用）。
    private(set) static var lastClosedBackgroundSegmentSeconds: Int = 0
    /// 最近一次 `sceneDidEnterBackground` / reconcile 的离开结果。
    private(set) static var lastLeaveOutcome: FocusAbyssLeaveOutcome = .ignored
    /// 最近一次失败原因（若有）。
    private(set) static var lastFailReason: FocusAbyssFailReason?

    private static let abyssSessionActiveKey = "focus_engine_abyss_session_active_v1"
    private static let abyssTaskIdKey = "focus_engine_abyss_task_id_v1"
    private static let abyssAccumulatedBackgroundSecondsKey = "focus_engine_abyss_accum_bg_sec_v1"
    private static let abyssBackgroundOpenSinceKey = "focus_engine_abyss_bg_open_ts_v1"
    private static let abyssFailPendingKey = "focus_engine_abyss_fail_pending_v1"
    private static let abyssSwitchCountKey = "focus_engine_abyss_switch_count_v1"
    private static let abyssFailReasonKey = "focus_engine_abyss_fail_reason_v1"

    /// 进程启动后调用：会话仍 active 视为「关闭 App」，标记失败。
    static func reconcileAfterProcessLaunch(now: Date = Date()) {
        guard defaults.bool(forKey: abyssSessionActiveKey) else { return }
        flushOpenBackgroundSegmentIfAny(now: now)
        markFailPending(reason: .appClosed)
        lastLeaveOutcome = .failed(.appClosed)
    }

    /// 开始一场「深渊监控」会话（仅当用户以深渊模式开始计时时调用）。
    static func beginAbyssSession(taskId: String) {
        lastClosedBackgroundSegmentSeconds = 0
        lastLeaveOutcome = .ignored
        lastFailReason = nil
        defaults.set(true, forKey: abyssSessionActiveKey)
        defaults.set(taskId, forKey: abyssTaskIdKey)
        defaults.set(0, forKey: abyssAccumulatedBackgroundSecondsKey)
        defaults.set(0.0, forKey: abyssBackgroundOpenSinceKey)
        defaults.set(false, forKey: abyssFailPendingKey)
        defaults.set(0, forKey: abyssSwitchCountKey)
        defaults.removeObject(forKey: abyssFailReasonKey)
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
        defaults.set(0, forKey: abyssSwitchCountKey)
        defaults.removeObject(forKey: abyssFailReasonKey)
        lastLeaveOutcome = .ignored
        lastFailReason = nil
    }

    /// 「重新开始」后清零切屏计数、累计后台秒数与待失败标记，保留同一条任务的深渊监控。
    static func prepareAbyssSessionResumeAfterRestart() {
        guard defaults.bool(forKey: abyssSessionActiveKey) else { return }
        defaults.set(0, forKey: abyssAccumulatedBackgroundSecondsKey)
        defaults.set(0.0, forKey: abyssBackgroundOpenSinceKey)
        defaults.set(false, forKey: abyssFailPendingKey)
        defaults.set(0, forKey: abyssSwitchCountKey)
        defaults.removeObject(forKey: abyssFailReasonKey)
        lastClosedBackgroundSegmentSeconds = 0
        lastLeaveOutcome = .ignored
        lastFailReason = nil
    }

    /// 当前是否存在深渊监控会话。
    static var isAbyssSessionActive: Bool {
        defaults.bool(forKey: abyssSessionActiveKey)
    }

    /// 当前已计入的切屏次数。
    static var switchCount: Int {
        defaults.integer(forKey: abyssSwitchCountKey)
    }

    /// 应用进入后台：计入一次切屏；第 4 次立即失败；并开始本段离屏计时。
    /// - Note: `isPaused` 表示**用户主动暂停监控**（战斗页点暂停）。沙滩步进页会把 layout `isPaused` 置 true 仅用于抑制 battle ticker，
    ///   上层须通过 `abyssScreenSwitchMonitoringPaused` 传 false，勿把 layout pause 传进来。
    @discardableResult
    static func sceneDidEnterBackground(isPaused: Bool, now: Date = Date()) -> FocusAbyssLeaveOutcome {
        guard defaults.bool(forKey: abyssSessionActiveKey), !isPaused else {
            lastLeaveOutcome = .ignored
            return .ignored
        }
        if defaults.bool(forKey: abyssFailPendingKey) {
            let reason = storedFailReason() ?? .fourthSwitch
            lastLeaveOutcome = .failed(reason)
            return lastLeaveOutcome
        }

        let alreadyOpen = defaults.double(forKey: abyssBackgroundOpenSinceKey) > 0
        if !alreadyOpen {
            let count = defaults.integer(forKey: abyssSwitchCountKey) + 1
            defaults.set(count, forKey: abyssSwitchCountKey)
            defaults.set(now.timeIntervalSince1970, forKey: abyssBackgroundOpenSinceKey)

            if count > softWarnLimit {
                markFailPending(reason: .fourthSwitch)
                lastLeaveOutcome = .failed(.fourthSwitch)
                return lastLeaveOutcome
            }

            lastLeaveOutcome = .warned(count: count, remaining: softWarnLimit - count)
            return lastLeaveOutcome
        }

        return lastLeaveOutcome
    }

    /// 应用回到前台：闭合当前后台段；单次离屏 >30s 则失败。
    @discardableResult
    static func sceneDidBecomeActive(now: Date = Date()) -> FocusAbyssLeaveOutcome {
        guard defaults.bool(forKey: abyssSessionActiveKey) else {
            lastLeaveOutcome = .ignored
            return .ignored
        }
        flushOpenBackgroundSegmentIfAny(now: now)

        if lastClosedBackgroundSegmentSeconds > singleLeaveFailSeconds {
            markFailPending(reason: .singleLeaveExceeded30s)
            lastLeaveOutcome = .failed(.singleLeaveExceeded30s)
            return lastLeaveOutcome
        }

        if defaults.bool(forKey: abyssFailPendingKey) {
            let reason = storedFailReason() ?? .fourthSwitch
            lastLeaveOutcome = .failed(reason)
            return lastLeaveOutcome
        }

        let count = defaults.integer(forKey: abyssSwitchCountKey)
        if count > 0, count <= softWarnLimit {
            lastLeaveOutcome = .warned(count: count, remaining: softWarnLimit - count)
            return lastLeaveOutcome
        }

        lastLeaveOutcome = .ignored
        return lastLeaveOutcome
    }

    /// 若待失败标记与当前任务一致，消费该标记并返回 true（用于首次进入战斗页时补弹层）。
    /// `taskId` 为 nil 时，只要当前仍有 active 会话且存在 pending，也视为匹配（沙滩 cover 首帧可能尚未写入 activeTaskID）。
    static func consumeFailPendingIfMatches(taskId: String?) -> Bool {
        guard defaults.bool(forKey: abyssFailPendingKey),
              defaults.bool(forKey: abyssSessionActiveKey),
              let expected = defaults.string(forKey: abyssTaskIdKey) else { return false }
        if let tid = taskId, tid != expected { return false }
        defaults.set(false, forKey: abyssFailPendingKey)
        return true
    }

    /// 不消费：仅检查是否应在当前任务上展示深渊失败。
    static func isFailPending(for taskId: String?) -> Bool {
        guard defaults.bool(forKey: abyssFailPendingKey),
              defaults.bool(forKey: abyssSessionActiveKey),
              let expected = defaults.string(forKey: abyssTaskIdKey) else { return false }
        if let tid = taskId, tid != expected { return false }
        return true
    }

    /// 当前持久化中的深渊任务 id（供 UI 在 activeTaskID 尚未就绪时对齐）。
    static var storedAbyssTaskId: String? {
        defaults.string(forKey: abyssTaskIdKey)
    }

    /// 当前累计后台秒数（调试用 / UI 可选展示）。
    static func currentAccumulatedBackgroundSeconds() -> Int {
        defaults.integer(forKey: abyssAccumulatedBackgroundSecondsKey)
    }

    private static func flushOpenBackgroundSegmentIfAny(now: Date = Date()) {
        let open = defaults.double(forKey: abyssBackgroundOpenSinceKey)
        guard open > 0 else {
            lastClosedBackgroundSegmentSeconds = 0
            return
        }
        let add = max(0, Int(now.timeIntervalSince1970 - open))
        lastClosedBackgroundSegmentSeconds = add
        let prev = defaults.integer(forKey: abyssAccumulatedBackgroundSecondsKey)
        defaults.set(prev + add, forKey: abyssAccumulatedBackgroundSecondsKey)
        defaults.set(0.0, forKey: abyssBackgroundOpenSinceKey)
    }

    private static func markFailPending(reason: FocusAbyssFailReason) {
        defaults.set(true, forKey: abyssFailPendingKey)
        defaults.set(reason.rawValue, forKey: abyssFailReasonKey)
        lastFailReason = reason
    }

    private static func storedFailReason() -> FocusAbyssFailReason? {
        guard let raw = defaults.string(forKey: abyssFailReasonKey) else { return lastFailReason }
        return FocusAbyssFailReason(rawValue: raw)
    }
}
