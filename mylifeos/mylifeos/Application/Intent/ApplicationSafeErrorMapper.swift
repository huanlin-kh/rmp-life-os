import Foundation

nonisolated enum ApplicationSafeErrorMapper {
    static func map(_ failure: ApplicationIntentFailure) -> ApplicationSafeError {
        switch failure {
        case .invalidIntent:
            return safe(.invalidRequest, "application.error.invalid_request", [.resume])
        case .auditUnavailable:
            return safe(.auditUnavailable, "application.error.audit_unavailable", [.retry, .cancel])
        case .duplicateRequest:
            return safe(.duplicateRequest, "application.error.duplicate_request", [.cancel])
        case .cancelled:
            return safe(.operationFailed, "application.error.try_again", [.resume])
        case .operationFailed:
            return safe(.operationFailed, "application.error.try_again", [.retry, .cancel])
        }
    }

    static func map(_ error: Error) -> ApplicationSafeError {
        if let failure = error as? ApplicationIntentFailure { return map(failure) }
        if error is CancellationError { return safe(.operationFailed, "application.error.try_again", [.resume]) }

        let nsError = error as NSError
        let normalizedDomain = nsError.domain.lowercased()
        if normalizedDomain.contains("permission") || normalizedDomain.contains("authorization") {
            return safe(.permissionDenied, "application.error.permission_denied", [.resume])
        }
        if normalizedDomain.contains("repository") || normalizedDomain.contains("swiftdata") ||
            normalizedDomain.contains("store") || normalizedDomain.contains("persistence") {
            return safe(.dataUnavailable, "application.error.data_unavailable", [.retry, .cancel])
        }
        if normalizedDomain.contains("provider") || normalizedDomain.contains("network") ||
            normalizedDomain.contains("service") {
            return safe(.temporarilyUnavailable, "application.error.try_again", [.retry, .cancel])
        }
        return safe(.unknown, "application.error.unavailable", [.resume])
    }

    static func message(for error: Error) -> String { map(error).message }

    private static func safe(
        _ code: ApplicationSafeErrorCode,
        _ messageKey: String,
        _ actions: [ApplicationViewStateRecoveryAction]
    ) -> ApplicationSafeError {
        ApplicationSafeError(
            code: code,
            messageKey: messageKey,
            recoveryActions: actions,
            supportReference: supportReference(code: code)
        )
    }

    private static func supportReference(code: ApplicationSafeErrorCode) -> String {
        // Opaque, bounded and deliberately independent of the original error payload.
        "ref-\(code.rawValue.replacingOccurrences(of: "_", with: "-").prefix(24))"
    }
}
