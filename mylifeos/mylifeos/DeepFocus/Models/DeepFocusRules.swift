import Foundation

enum DeepFocusDuration: Int, CaseIterable, Codable, Sendable {
    case fifteen = 15
    case thirty = 30
    case sixty = 60

    var seconds: TimeInterval { TimeInterval(rawValue * 60) }
}

enum DeepFocusAuthorizationState: Equatable, Sendable {
    case notDetermined
    case denied
    case approved
}

enum DeepFocusStartValidationError: Error, Equatable, Sendable {
    case authorizationRequired
    case selectionRequired
}

enum DeepFocusRules {
    static func validateStart(
        authorization: DeepFocusAuthorizationState,
        hasSelection: Bool
    ) -> Result<Void, DeepFocusStartValidationError> {
        guard authorization == .approved else {
            return .failure(.authorizationRequired)
        }
        guard hasSelection else {
            return .failure(.selectionRequired)
        }
        return .success(())
    }
}

