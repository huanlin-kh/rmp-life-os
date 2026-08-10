import Foundation

enum PlanningRuntimeAuthorizationEvidence: Equatable, Sendable {
    case authorized(boundaryVersion: String, requestId: String, reason: String)
    case rejected(boundaryVersion: String, requestId: String, reason: String)
    case unavailable(boundaryVersion: String, requestId: String, reason: String)

    var requestId: String {
        switch self {
        case .authorized(_, let requestId, _),
             .rejected(_, let requestId, _),
             .unavailable(_, let requestId, _):
            return requestId
        }
    }
}

enum PlanningRuntimeCoordinationState: String, Equatable, Sendable {
    case delegating
    case completed
    case failed
    case cancelled
    case closed
}

struct AuthorizedPlanningExecutionRequest: Equatable, Sendable {
    let requestId: String
    let authorizationEvidence: PlanningRuntimeAuthorizationEvidence
}

enum PlanningExecutionDelegateOutcome: Equatable, Sendable {
    case completed
    case failed
    case cancelled
}

protocol PlanningExecutionDelegating: Sendable {
    func execute(
        _ request: AuthorizedPlanningExecutionRequest
    ) async -> PlanningExecutionDelegateOutcome
}

enum PlanningRuntimeCoordinationFailureReason: String, Equatable, Sendable {
    case executionFailed = "execution_failed"
}

enum PlanningRuntimeClosureReason: String, Equatable, Sendable {
    case rejected
    case unavailable
    case duplicateRequest = "duplicate_request"
}

enum PlanningRuntimeCoordinationOutcome: Equatable, Sendable {
    case completed(requestId: String)
    case failed(requestId: String, reason: PlanningRuntimeCoordinationFailureReason)
    case cancelled(requestId: String)
    case closedWithoutDelegation(requestId: String, reason: PlanningRuntimeClosureReason)
}
