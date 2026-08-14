import Foundation

@main
struct MVPApplicationViewStateHarness {
    @MainActor
    static func main() async throws {
        let state = ApplicationIntentViewState()
        state.begin(requestID: "request-1", correlationID: "correlation-1")
        guard state.state.status == .loading else { fatalError("loading transition failed") }
        state.fail(.operationFailed)
        guard state.state.status == .recoverableFailure,
              state.state.error?.recoveryActions == [.retry, .cancel],
              !(state.state.error?.message ?? "").contains("localized") else {
            fatalError("safe mapping failed")
        }
        state.beginRetry(requestID: "request-2", correlationID: "correlation-1")
        guard state.state.status == .retrying else { fatalError("retry transition failed") }
        state.succeed(outputReference: "result-1")
        guard state.state.status == .success else { fatalError("success transition failed") }
        print("MVP-T13_APPLICATION_VIEW_STATE_PASS")
    }
}
