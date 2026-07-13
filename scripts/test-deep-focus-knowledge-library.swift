import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

@main
enum DeepFocusKnowledgeLibraryTest {
    static func main() {
        require(DeepFocusDuration.allCases.map(\.rawValue) == [15, 30, 60], "duration whitelist")
        require(
            DeepFocusRules.validateStart(authorization: .denied, hasSelection: true)
                .failure == .authorizationRequired,
            "denied authorization must stop start"
        )
        require(
            DeepFocusRules.validateStart(authorization: .approved, hasSelection: false)
                .failure == .selectionRequired,
            "empty selection must stop start"
        )
        require(
            DeepFocusRules.validateStart(authorization: .approved, hasSelection: true).isSuccess,
            "approved non-empty selection may start"
        )

        print("PASS Deep Focus knowledge library")
    }
}

extension Result where Success == Void, Failure == DeepFocusStartValidationError {
    var isSuccess: Bool {
        if case .success = self { return true }
        return false
    }

    var failure: Failure? {
        if case let .failure(error) = self { return error }
        return nil
    }
}
