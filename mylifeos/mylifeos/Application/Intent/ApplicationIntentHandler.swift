import Foundation

nonisolated enum ApplicationIntentAuditStage: Sendable {
    case received, accepted, rejected, succeeded, failed, cancelled
}

@MainActor
final class ApplicationIntentHandler {
    typealias Audit = @Sendable (ApplicationIntent, ApplicationIntentAuditStage) async throws -> Void

    private let audit: Audit

    init(audit: @escaping Audit) {
        self.audit = audit
    }

    func handle<Output: Sendable>(
        _ intent: ApplicationIntent,
        operation: @MainActor () async throws -> Output
    ) async -> ApplicationIntentExecutionResult<Output> {
        do {
            try ApplicationIntentContractValidator.validate(intent)
            try await audit(intent, .received)
            try await audit(intent, .accepted)
        } catch let failure as ApplicationIntentFailure {
            do {
                try await audit(intent, .failed)
                return .failure(failure)
            } catch {
                return .failure(.auditUnavailable)
            }
        } catch is ApplicationIntentContractError {
            try? await audit(intent, .rejected)
            return .failure(.invalidIntent)
        } catch {
            return .failure(.auditUnavailable)
        }

        if intent.operation == .cancel {
            do {
                try await audit(intent, .cancelled)
                return .failure(.cancelled)
            } catch {
                return .failure(.auditUnavailable)
            }
        }

        do {
            let output = try await operation()
            try await audit(intent, .succeeded)
            return .success(output)
        } catch is CancellationError {
            do {
                try await audit(intent, .cancelled)
                return .failure(.cancelled)
            } catch {
                return .failure(.auditUnavailable)
            }
        } catch let failure as ApplicationIntentFailure {
            return .failure(failure)
        } catch {
            do {
                try await audit(intent, .failed)
                return .failure(.operationFailed)
            } catch {
                return .failure(.auditUnavailable)
            }
        }
    }
}
