import Foundation

/// 开始前取消的处理结果。
enum CommittedActionCancelResult: Equatable {
    /// 无损计划调整，不计入胜率。
    case losslessPlanAdjustment
    /// 超出每日无损配额，记为失败。
    case countedAsFailure
    /// 已开始，不能按开始前取消处理。
    case alreadyStarted
    /// 无匹配记录。
    case noMatchingRecord
}

/// 单条「今日行动」承诺记录（持久化于 `action_committed_actions_v1`）。
struct CommittedActionRecord: Codable, Equatable, Identifiable {
    let id: String
    let taskId: String
    /// 自然日键 `yyyy-MM-dd`，用于同日同任务去重。
    let dayKey: String
    var joinedTodayAction: Bool
    var confirmedForToday: Bool
    var hasClearCompletionStandard: Bool
    /// 兼容旧字段；与 `outcome` 同步。
    var canceledBeforeStart: Bool
    var isCompleted: Bool
    var outcome: CommittedActionOutcome
    var successMethod: CommittedActionSuccessMethod?
    var failureReason: CommittedActionFailureReason?
    /// 是否为无损计划调整（开始前取消且未超配额）。
    var isLosslessPlanAdjustment: Bool
    /// 任务已正式开始（开始后不可再「开始前取消」出统计）。
    var formallyStarted: Bool
    var resolvedAt: TimeInterval?
    let createdAt: TimeInterval

    enum CodingKeys: String, CodingKey {
        case id, taskId, dayKey
        case joinedTodayAction, confirmedForToday, hasClearCompletionStandard
        case canceledBeforeStart, isCompleted, outcome
        case successMethod, failureReason, isLosslessPlanAdjustment
        case formallyStarted, resolvedAt, createdAt
    }

    init(
        id: String,
        taskId: String,
        dayKey: String,
        joinedTodayAction: Bool,
        confirmedForToday: Bool,
        hasClearCompletionStandard: Bool,
        canceledBeforeStart: Bool = false,
        isCompleted: Bool = false,
        outcome: CommittedActionOutcome = .pending,
        successMethod: CommittedActionSuccessMethod? = nil,
        failureReason: CommittedActionFailureReason? = nil,
        isLosslessPlanAdjustment: Bool = false,
        formallyStarted: Bool = false,
        resolvedAt: TimeInterval? = nil,
        createdAt: TimeInterval
    ) {
        self.id = id
        self.taskId = taskId
        self.dayKey = dayKey
        self.joinedTodayAction = joinedTodayAction
        self.confirmedForToday = confirmedForToday
        self.hasClearCompletionStandard = hasClearCompletionStandard
        self.canceledBeforeStart = canceledBeforeStart
        self.isCompleted = isCompleted
        self.outcome = outcome
        self.successMethod = successMethod
        self.failureReason = failureReason
        self.isLosslessPlanAdjustment = isLosslessPlanAdjustment
        self.formallyStarted = formallyStarted
        self.resolvedAt = resolvedAt
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        taskId = try c.decode(String.self, forKey: .taskId)
        dayKey = try c.decode(String.self, forKey: .dayKey)
        joinedTodayAction = try c.decodeIfPresent(Bool.self, forKey: .joinedTodayAction) ?? false
        confirmedForToday = try c.decodeIfPresent(Bool.self, forKey: .confirmedForToday) ?? false
        hasClearCompletionStandard = try c.decodeIfPresent(Bool.self, forKey: .hasClearCompletionStandard) ?? false
        let decodedCanceled = try c.decodeIfPresent(Bool.self, forKey: .canceledBeforeStart) ?? false
        let decodedCompleted = try c.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
        if let decodedOutcome = try c.decodeIfPresent(CommittedActionOutcome.self, forKey: .outcome) {
            outcome = decodedOutcome
        } else if decodedCanceled {
            outcome = .canceledBeforeStart
        } else if decodedCompleted {
            outcome = .succeeded
        } else {
            outcome = .pending
        }
        successMethod = try c.decodeIfPresent(CommittedActionSuccessMethod.self, forKey: .successMethod)
        failureReason = try c.decodeIfPresent(CommittedActionFailureReason.self, forKey: .failureReason)
        isLosslessPlanAdjustment = try c.decodeIfPresent(Bool.self, forKey: .isLosslessPlanAdjustment) ?? false
        formallyStarted = try c.decodeIfPresent(Bool.self, forKey: .formallyStarted) ?? false
        resolvedAt = try c.decodeIfPresent(TimeInterval.self, forKey: .resolvedAt)
        createdAt = try c.decodeIfPresent(TimeInterval.self, forKey: .createdAt) ?? Date().timeIntervalSince1970
        // 用 outcome 回写遗留布尔字段（全部 stored 属性已初始化完毕）。
        canceledBeforeStart = outcome == .canceledBeforeStart
        isCompleted = outcome == .succeeded
    }

    mutating func syncLegacyFlags() {
        canceledBeforeStart = outcome == .canceledBeforeStart
        isCompleted = outcome == .succeeded
    }
}

/// 承诺行动读写与生命周期变更（行动胜率的数据源）。
enum CommittedActionStore {
    static let storageKey = "action_committed_actions_v1"

    static func dayKey(for date: Date = Date()) -> String {
        var calendar = Calendar.current
        calendar.timeZone = TimeZone.current
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 1970
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    static func load(from defaults: UserDefaults = .standard) -> [CommittedActionRecord] {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([CommittedActionRecord].self, from: data)
        else { return [] }
        return decoded
    }

    static func save(_ records: [CommittedActionRecord], to defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        defaults.set(data, forKey: storageKey)
    }

    static func snapshot(for record: CommittedActionRecord) -> CommittedActionSnapshot {
        CommittedActionSnapshot(
            joinedTodayAction: record.joinedTodayAction,
            confirmedForToday: record.confirmedForToday,
            hasClearCompletionStandard: record.hasClearCompletionStandard,
            outcome: record.outcome
        )
    }

    static func winRatePercent(from records: [CommittedActionRecord], now: Date = Date()) -> Int {
        let resolved = resolveExpiredPendingRecords(records, now: now)
        return ActionWinRateRules.summarize(actions: resolved.map(snapshot(for:))).percent
    }

    static func windowStartDayKey(lastDays: Int, now: Date = Date()) -> String {
        var calendar = Calendar.current
        calendar.timeZone = TimeZone.current
        let start = calendar.date(byAdding: .day, value: -(max(1, lastDays) - 1), to: now) ?? now
        return dayKey(for: start)
    }

    /// 近 N 天行动胜率汇总（主页默认 7 天）。
    static func summarize(
        lastDays: Int = GrowthWinRateSummary.defaultWindowDays,
        now: Date = Date(),
        in defaults: UserDefaults = .standard
    ) -> (completed: Int, total: Int, percent: Int) {
        let resolved = resolveExpiredPendingRecords(load(from: defaults), now: now, in: defaults)
        let startKey = windowStartDayKey(lastDays: lastDays, now: now)
        let windowed = resolved.filter { $0.dayKey >= startKey }
        let summary = ActionWinRateRules.summarize(actions: windowed.map(snapshot(for:)))
        return (summary.completed, summary.total, summary.percent)
    }

    /// 全部历史行动胜率汇总（胜率详情「总共」）。
    static func summarizeAllTime(
        now: Date = Date(),
        in defaults: UserDefaults = .standard
    ) -> (completed: Int, total: Int, percent: Int) {
        let resolved = resolveExpiredPendingRecords(load(from: defaults), now: now, in: defaults)
        let summary = ActionWinRateRules.summarize(actions: resolved.map(snapshot(for:)))
        return (summary.completed, summary.total, summary.percent)
    }

    static func planAdjustmentCount(dayKey: String? = nil, in defaults: UserDefaults = .standard) -> Int {
        let key = dayKey ?? Self.dayKey()
        return load(from: defaults).filter {
            $0.dayKey == key && $0.isLosslessPlanAdjustment && $0.outcome == .canceledBeforeStart
        }.count
    }

    /// 将早于今天的 pending 承诺记为「当天结束未完成」。
    @discardableResult
    static func resolveExpiredPendingRecords(
        _ records: [CommittedActionRecord],
        now: Date = Date(),
        in defaults: UserDefaults = .standard
    ) -> [CommittedActionRecord] {
        let today = dayKey(for: now)
        var changed = false
        var updated = records
        for idx in updated.indices where updated[idx].outcome == .pending && updated[idx].dayKey < today {
            updated[idx].outcome = .failed
            updated[idx].failureReason = .dayEndedIncomplete
            updated[idx].resolvedAt = now.timeIntervalSince1970
            updated[idx].syncLegacyFlags()
            changed = true
        }
        if changed { save(updated, to: defaults) }
        return updated
    }

    /// 用户主动加入「今日行动」（如主线页「加入今日计划」）。
    @discardableResult
    static func registerJoinedTodayAction(
        taskId: String,
        completionStandard: String?,
        dayKey: String? = nil,
        in defaults: UserDefaults = .standard
    ) -> String {
        mutate(taskId: taskId, dayKey: dayKey ?? Self.dayKey(), in: defaults) { record in
            record.joinedTodayAction = true
            record.hasClearCompletionStandard = ActionWinRateRules.hasClearCompletionStandard(completionStandard)
        }
    }

    /// 用户确认要在今天完成（如「开始这一局」、进入今日专注步进页）。
    @discardableResult
    static func registerConfirmedForToday(
        taskId: String,
        completionStandard: String?,
        dayKey: String? = nil,
        in defaults: UserDefaults = .standard
    ) -> String {
        mutate(taskId: taskId, dayKey: dayKey ?? Self.dayKey(), in: defaults) { record in
            record.joinedTodayAction = true
            record.confirmedForToday = true
            record.hasClearCompletionStandard = ActionWinRateRules.hasClearCompletionStandard(completionStandard)
        }
    }

    /// 任务正式开始（计时/首步完成后不可再按「开始前取消」剔除）。
    static func markFormallyStarted(recordId: String, in defaults: UserDefaults = .standard) {
        var records = load(from: defaults)
        guard let idx = records.firstIndex(where: { $0.id == recordId }) else { return }
        records[idx].formallyStarted = true
        save(records, to: defaults)
    }

    /// 正式开始前取消：每日前 2 次为无损计划调整；超出则记为失败。
    @discardableResult
    static func markCanceledBeforeStart(recordId: String, in defaults: UserDefaults = .standard) -> CommittedActionCancelResult {
        var records = load(from: defaults)
        guard let idx = records.firstIndex(where: { $0.id == recordId }) else { return .noMatchingRecord }
        return applyBeforeStartCancel(at: idx, records: &records, defaults: defaults)
    }

    /// 按任务 id 取消尚未正式开始的承诺。
    @discardableResult
    static func markCanceledBeforeStart(taskId: String, dayKey: String? = nil, in defaults: UserDefaults = .standard) -> CommittedActionCancelResult {
        let key = dayKey ?? Self.dayKey()
        var records = load(from: defaults)
        guard let idx = records.firstIndex(where: {
            $0.taskId == taskId && $0.dayKey == key && $0.outcome == .pending && !$0.formallyStarted
        }) else { return .noMatchingRecord }
        return applyBeforeStartCancel(at: idx, records: &records, defaults: defaults)
    }

    /// 标记成功（任一成功路径）。
    static func markSucceeded(
        taskId: String,
        method: CommittedActionSuccessMethod,
        in defaults: UserDefaults = .standard
    ) {
        var records = load(from: defaults)
        var changed = false
        let now = Date().timeIntervalSince1970
        for idx in records.indices where records[idx].taskId == taskId && records[idx].outcome != .canceledBeforeStart {
            guard records[idx].outcome != .succeeded else { continue }
            records[idx].outcome = .succeeded
            records[idx].successMethod = method
            records[idx].failureReason = nil
            records[idx].formallyStarted = true
            records[idx].resolvedAt = now
            records[idx].syncLegacyFlags()
            changed = true
        }
        if changed { save(records, to: defaults) }
    }

    /// 标记失败（任一失败路径）。
    static func markFailed(
        taskId: String,
        reason: CommittedActionFailureReason,
        in defaults: UserDefaults = .standard
    ) {
        var records = load(from: defaults)
        var changed = false
        let now = Date().timeIntervalSince1970
        for idx in records.indices where records[idx].taskId == taskId && records[idx].outcome == .pending {
            records[idx].outcome = .failed
            records[idx].failureReason = reason
            records[idx].successMethod = nil
            records[idx].resolvedAt = now
            records[idx].syncLegacyFlags()
            changed = true
        }
        if changed { save(records, to: defaults) }
    }

    /// 执行反馈页自报结果。
    static func applyExecutionFeedback(
        taskId: String,
        result: ExecutionFeedbackResult,
        in defaults: UserDefaults = .standard
    ) {
        let resolved = ActionWinRateRules.resolveExecutionFeedback(result)
        switch resolved.outcome {
        case .succeeded:
            if let method = resolved.successMethod {
                markSucceeded(taskId: taskId, method: method, in: defaults)
            }
        case .failed:
            if let reason = resolved.failureReason {
                markFailed(taskId: taskId, reason: reason, in: defaults)
            }
        default:
            break
        }
    }

    /// 兼容旧调用：任务结算完成 → 专注计时成功。
    static func markCompleted(taskId: String, in defaults: UserDefaults = .standard) {
        markSucceeded(taskId: taskId, method: .focusTimerCompleted, in: defaults)
    }

    // MARK: - Private

    @discardableResult
    private static func applyBeforeStartCancel(
        at idx: Int,
        records: inout [CommittedActionRecord],
        defaults: UserDefaults
    ) -> CommittedActionCancelResult {
        guard !records[idx].formallyStarted else { return .alreadyStarted }
        guard records[idx].outcome == .pending else { return .noMatchingRecord }

        let dayKey = records[idx].dayKey
        let losslessUsed = records.filter {
            $0.dayKey == dayKey && $0.isLosslessPlanAdjustment && $0.outcome == .canceledBeforeStart
        }.count
        let now = Date().timeIntervalSince1970

        if losslessUsed < ActionWinRateRules.maxLosslessPlanAdjustmentsPerDay {
            records[idx].outcome = .canceledBeforeStart
            records[idx].isLosslessPlanAdjustment = true
            records[idx].failureReason = nil
            records[idx].resolvedAt = now
            records[idx].syncLegacyFlags()
            save(records, to: defaults)
            return .losslessPlanAdjustment
        }

        records[idx].outcome = .failed
        records[idx].failureReason = .exceededPlanAdjustments
        records[idx].isLosslessPlanAdjustment = false
        records[idx].resolvedAt = now
        records[idx].syncLegacyFlags()
        save(records, to: defaults)
        return .countedAsFailure
    }

    @discardableResult
    private static func mutate(
        taskId: String,
        dayKey: String,
        in defaults: UserDefaults,
        apply: (inout CommittedActionRecord) -> Void
    ) -> String {
        var records = load(from: defaults)
        if let idx = records.firstIndex(where: {
            $0.taskId == taskId && $0.dayKey == dayKey && $0.outcome == .pending
        }) {
            apply(&records[idx])
            save(records, to: defaults)
            return records[idx].id
        }

        var record = CommittedActionRecord(
            id: UUID().uuidString,
            taskId: taskId,
            dayKey: dayKey,
            joinedTodayAction: false,
            confirmedForToday: false,
            hasClearCompletionStandard: false,
            createdAt: Date().timeIntervalSince1970
        )
        apply(&record)
        records.append(record)
        save(records, to: defaults)
        return record.id
    }
}
