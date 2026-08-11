import Combine
import Foundation

@MainActor
final class ActionExpeditionSemanticStateAuthority: ObservableObject {
    @Published private(set) var snapshot: ActionExpeditionSemanticStateSnapshot

    private let store: any ActionExpeditionSemanticStatePersisting

    init(store: any ActionExpeditionSemanticStatePersisting) {
        self.store = store
        snapshot = store.load()
    }

    func selectFirstStepTask(id: String?) {
        let resolved = id?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let nextID = resolved.isEmpty ? nil : resolved
        guard snapshot.selectedTaskID != nextID else { return }
        snapshot.selectedTaskID = nextID
        store.save(snapshot)
    }

    @discardableResult
    func markCurrentNodeFailed(expectedProgress: Int, pathNodeCount: Int) -> Bool {
        guard snapshot.routeProgressStep == expectedProgress else { return false }
        let count = max(1, pathNodeCount)
        let target = snapshot.routeProgressStep % count
        let inserted = snapshot.failedRouteNodeIndices.insert(target).inserted
        guard inserted else { return false }
        store.save(snapshot)
        return true
    }

    @discardableResult
    func advanceCurrentNodeSuccessfully(expectedProgress: Int, pathNodeCount: Int) -> Bool {
        guard snapshot.routeProgressStep == expectedProgress else { return false }
        let count = max(1, pathNodeCount)
        let collectedNode = snapshot.routeProgressStep % count
        snapshot.routeProgressStep += 1
        snapshot.failedRouteNodeIndices.remove(collectedNode)
        store.save(snapshot)
        return true
    }
}
