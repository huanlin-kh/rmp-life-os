import Foundation

enum RelayContract { static let version = "1" }
enum RelayOperation: String, Codable { case generate }
struct RelayInput: Codable, Equatable { let text: String }
struct RelayRequest: Codable, Equatable {
    let version: String
    let requestId: String
    let sessionId: String
    let operation: RelayOperation
    let modelProfile: String
    let input: RelayInput
    let fingerprint: String
}
struct RelaySuccessResponse: Codable, Equatable {
    let version: String
    let requestId: String
    let correlationId: String
    let output: RelayInput
}
struct RelayErrorBody: Codable, Equatable {
    let code: RelaySafeErrorCode
    let message: String
    let correlationId: String?
}
struct RelayErrorResponse: Codable, Equatable { let error: RelayErrorBody }

enum RelaySafeErrorCode: String, Codable, CaseIterable {
    case UNAUTHORIZED
    case AUTHORIZATION_DENIED
    case REVOKED
    case REPLAY_IN_PROGRESS
    case QUOTA_EXCEEDED
    case PROJECT_QUOTA_EXCEEDED
    case BUDGET_EXCEEDED
    case KILL_SWITCH_ACTIVE
    case TIMED_OUT
    case CANCELLED
    case INVALID_PROVIDER_OUTPUT
    case UNAVAILABLE

    var httpStatus: Int {
        switch self {
        case .UNAUTHORIZED: return 401
        case .AUTHORIZATION_DENIED: return 403
        case .REVOKED: return 401
        case .REPLAY_IN_PROGRESS: return 409
        case .QUOTA_EXCEEDED: return 429
        case .PROJECT_QUOTA_EXCEEDED: return 429
        case .BUDGET_EXCEEDED: return 429
        case .KILL_SWITCH_ACTIVE: return 503
        case .TIMED_OUT: return 504
        case .CANCELLED: return 499
        case .INVALID_PROVIDER_OUTPUT: return 502
        case .UNAVAILABLE: return 503
        }
    }
}
