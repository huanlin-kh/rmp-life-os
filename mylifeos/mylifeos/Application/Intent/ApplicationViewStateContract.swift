import Foundation

nonisolated enum ApplicationViewStateStatus: String, Codable, CaseIterable, Sendable {
    case idle, loading, success, empty, recoverableFailure, blockingFailure, retrying, cancelled
}

nonisolated enum ApplicationViewStateRecoveryAction: String, Codable, CaseIterable, Sendable {
    case retry, cancel, resume
}

nonisolated enum ApplicationSafeErrorCode: String, Codable, CaseIterable, Sendable {
    case invalidRequest = "invalid_request"
    case auditUnavailable = "audit_unavailable"
    case duplicateRequest = "duplicate_request"
    case operationFailed = "operation_failed"
    case temporarilyUnavailable = "temporarily_unavailable"
    case permissionDenied = "permission_denied"
    case dataUnavailable = "data_unavailable"
    case recoveryFailed = "recovery_failed"
    case unknown
}

nonisolated struct ApplicationSafeError: Codable, Equatable, Sendable {
    let code: ApplicationSafeErrorCode
    let messageKey: String
    let recoveryActions: [ApplicationViewStateRecoveryAction]
    let supportReference: String?

    var message: String {
        switch messageKey {
        case "application.error.invalid_request": return "本次操作无效，请重新进入后再试。"
        case "application.error.audit_unavailable": return "暂时无法安全记录本次操作，请稍后再试。"
        case "application.error.duplicate_request": return "本次操作正在处理中。"
        case "application.error.try_again": return "操作未完成，请重试或取消。"
        case "application.error.permission_denied": return "当前权限不足，请检查授权后恢复。"
        case "application.error.data_unavailable": return "暂时无法读取所需数据，请稍后重试。"
        case "application.error.recovery_failed": return "恢复未完成，请重新进入该流程。"
        default: return "暂时无法完成本次操作，请重新进入后再试。"
        }
    }
}

nonisolated struct ApplicationViewState: Codable, Equatable, Sendable {
    static let schemaVersion = "1.0.0"

    let schemaVersion: String
    let status: ApplicationViewStateStatus
    let requestId: String?
    let correlationId: String?
    let outputReference: String?
    let error: ApplicationSafeError?

    static let idle = ApplicationViewState(
        schemaVersion: schemaVersion, status: .idle, requestId: nil,
        correlationId: nil, outputReference: nil, error: nil
    )

    var presentationLabel: String {
        switch status {
        case .idle: return "等待操作"
        case .loading: return "正在处理"
        case .success: return "操作完成"
        case .empty: return "暂无结果"
        case .recoverableFailure: return "操作可重试"
        case .blockingFailure: return "操作已停止"
        case .retrying: return "正在重试"
        case .cancelled: return "操作已取消"
        }
    }
}

nonisolated enum ApplicationViewStateTransition {
    private static let allowed: [ApplicationViewStateStatus: Set<ApplicationViewStateStatus>] = [
        .idle: [.loading, .cancelled],
        .loading: [.success, .empty, .recoverableFailure, .blockingFailure, .cancelled],
        .success: [.loading, .idle],
        .empty: [.loading, .idle],
        .recoverableFailure: [.retrying, .cancelled],
        .retrying: [.success, .empty, .recoverableFailure, .blockingFailure, .cancelled],
        .blockingFailure: [.loading, .idle],
        .cancelled: [.idle, .loading],
    ]

    static func permits(_ from: ApplicationViewStateStatus, _ to: ApplicationViewStateStatus) -> Bool {
        allowed[from]?.contains(to) == true
    }
}
