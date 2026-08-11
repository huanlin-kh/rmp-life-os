import Foundation

private func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

@main
struct ActionExpeditionSemanticStateTests {
    @MainActor
    static func main() {
        let suiteName = "action-expedition-semantic-state-\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            fputs("FAIL: unable to create isolated defaults\n", stderr)
            exit(1)
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsActionExpeditionSemanticStateStore(defaults: defaults)
        let authority = ActionExpeditionSemanticStateAuthority(store: store)

        require(authority.snapshot == .empty, "new authority must start empty")

        authority.selectFirstStepTask(id: "  task-1  ")
        require(authority.snapshot.selectedTaskID == "task-1", "selection must persist trimmed ID only")

        let failed = authority.markCurrentNodeFailed(expectedProgress: 0, pathNodeCount: 9)
        require(failed, "first failure must be recorded")
        require(authority.snapshot.failedRouteNodeIndices == [0], "failure must mark the current node")
        require(authority.snapshot.routeProgressStep == 0, "failure must not advance route")
        require(!authority.markCurrentNodeFailed(expectedProgress: 0, pathNodeCount: 9), "repeated failure must be idempotent")

        let advanced = authority.advanceCurrentNodeSuccessfully(expectedProgress: 0, pathNodeCount: 9)
        require(advanced, "matching success must advance")
        require(authority.snapshot.routeProgressStep == 1, "success must advance exactly once")
        require(authority.snapshot.failedRouteNodeIndices.isEmpty, "success must clear the collected failed node")
        require(!authority.advanceCurrentNodeSuccessfully(expectedProgress: 0, pathNodeCount: 9), "replayed success must be idempotent")

        let restored = ActionExpeditionSemanticStateAuthority(store: store)
        require(restored.snapshot.routeProgressStep == 1, "route progress must restore")
        require(restored.snapshot.selectedTaskID == "task-1", "selected task ID must restore")

        defaults.set("not-json", forKey: UserDefaultsActionExpeditionSemanticStateStore.failedNodeIndicesKey)
        let recovered = ActionExpeditionSemanticStateAuthority(
            store: UserDefaultsActionExpeditionSemanticStateStore(defaults: defaults)
        )
        require(recovered.snapshot.failedRouteNodeIndices.isEmpty, "corrupt failed-node data must fail closed")
        require(recovered.snapshot.routeProgressStep == 1, "corrupt failed-node data must not erase valid progress")

        authority.selectFirstStepTask(id: "   ")
        require(authority.snapshot.selectedTaskID == nil, "blank selection must clear the ID")

        print("PASS action expedition semantic state")
    }
}
