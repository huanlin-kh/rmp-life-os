import Foundation

/// 承诺行动最终状态。
enum CommittedActionOutcome: String, Codable, Equatable, Sendable {
    case pending
    case succeeded
    case failed
    /// 开始前无损取消（计划调整，不计入胜率）。
    case canceledBeforeStart
}

/// 成功路径（满足任一即算成功行动）。
enum CommittedActionSuccessMethod: String, Codable, Equatable, Sendable {
    /// 用户手动确认完成。
    case manualConfirm
    /// 用户点击「完成」并提交简单反馈。
    case completeWithFeedback
    /// 专注计时完成。
    case focusTimerCompleted
    /// 阅读打卡完成。
    case readingCheckIn
    /// 数据同步验证（如运动达 20 分钟）。
    case dataSyncVerified
    /// 代码测试通过。
    case codeTestPassed
    /// AI 根据完成证据确认达标。
    case aiEvidenceConfirmed
}

/// 失败路径（计入分母，不计入分子）。
enum CommittedActionFailureReason: String, Codable, Equatable, Sendable {
    /// 当天结束仍未完成。
    case dayEndedIncomplete
    /// 正式开始后主动放弃。
    case abandonedAfterStart
    /// 深渊契约失败（解除锁机 / 提前退出 / 违反规则）。
    case abyssCovenantFailed
    /// 用户选择「没有完成」。
    case userReportedNotCompleted
    /// 用户反馈「部分完成」。
    case partialCompletion
    /// 超出每日无损取消配额后的开始前取消。
    case exceededPlanAdjustments
}

/// 执行反馈页用户自报结果（与 `InsightExecutionFeedbackPage` 对齐）。
enum ExecutionFeedbackResult: String, Equatable, Sendable {
    case completed
    case partial
    case notCompleted
}

/// 单条承诺行动在胜率统计中的快照（纯规则输入，不含持久化细节）。
struct CommittedActionSnapshot: Equatable, Sendable {
    var joinedTodayAction: Bool
    var confirmedForToday: Bool
    var hasClearCompletionStandard: Bool
    var outcome: CommittedActionOutcome
}

/// 行动胜率 = 成功承诺行动数 ÷ 已承诺行动总数 × 100%（唯一演算入口）。
enum ActionWinRateRules {
    /// 每日开始前「无损取消 / 计划调整」上限。
    static let maxLosslessPlanAdjustmentsPerDay = 2

    /// 任务是否具备可核对完成标准。
    static func hasClearCompletionStandard(_ raw: String?) -> Bool {
        guard let raw else { return false }
        return !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// 是否计入分母：四门槛满足，且不是开始前无损取消。
    static func countsTowardWinRate(_ action: CommittedActionSnapshot) -> Bool {
        action.joinedTodayAction
            && action.confirmedForToday
            && action.hasClearCompletionStandard
            && action.outcome != .canceledBeforeStart
    }

    static func isSuccess(_ action: CommittedActionSnapshot) -> Bool {
        action.outcome == .succeeded
    }

    static func winRatePercent(completedCount: Int, totalCount: Int) -> Int {
        guard totalCount > 0 else { return 0 }
        let raw = (Double(completedCount) / Double(totalCount) * 100).rounded()
        return min(100, max(0, Int(raw)))
    }

    static func summarize(actions: [CommittedActionSnapshot]) -> (completed: Int, total: Int, percent: Int) {
        let eligible = actions.filter { countsTowardWinRate($0) }
        let completed = eligible.filter(isSuccess).count
        let total = eligible.count
        return (completed, total, winRatePercent(completedCount: completed, totalCount: total))
    }

    static func formattedPercent(_ percent: Int) -> String {
        "\(min(100, max(0, percent)))%"
    }

    /// 无样本时展示「暂无」，有样本时展示百分比。
    static func formattedWinRateDisplay(percent: Int, totalCount: Int) -> String {
        guard totalCount > 0 else { return "暂无" }
        return formattedPercent(percent)
    }

    /// 执行反馈自报 → 成功 / 失败口径。
    static func resolveExecutionFeedback(_ result: ExecutionFeedbackResult) -> (
        outcome: CommittedActionOutcome,
        successMethod: CommittedActionSuccessMethod?,
        failureReason: CommittedActionFailureReason?
    ) {
        switch result {
        case .completed:
            return (.succeeded, .completeWithFeedback, nil)
        case .partial:
            return (.failed, nil, .partialCompletion)
        case .notCompleted:
            return (.failed, nil, .userReportedNotCompleted)
        }
    }
}
