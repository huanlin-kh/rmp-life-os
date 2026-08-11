import Foundation

struct ActionExpeditionSemanticStateSnapshot: Equatable {
    var routeProgressStep: Int
    var failedRouteNodeIndices: Set<Int>
    var selectedTaskID: String?

    static let empty = ActionExpeditionSemanticStateSnapshot(
        routeProgressStep: 0,
        failedRouteNodeIndices: [],
        selectedTaskID: nil
    )
}

protocol ActionExpeditionSemanticStatePersisting: AnyObject {
    func load() -> ActionExpeditionSemanticStateSnapshot
    func save(_ snapshot: ActionExpeditionSemanticStateSnapshot)
}

final class UserDefaultsActionExpeditionSemanticStateStore: ActionExpeditionSemanticStatePersisting {
    static let routeProgressKey = "expedition_route_progress_step_v1"
    static let failedNodeIndicesKey = "expedition_route_failed_indices_v1"
    static let selectedTaskIDKey = "action_first_step_task_id_v1"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> ActionExpeditionSemanticStateSnapshot {
        let routeProgressStep = max(0, defaults.integer(forKey: Self.routeProgressKey))
        let failedRouteNodeIndices: Set<Int> = {
            guard let raw = defaults.string(forKey: Self.failedNodeIndicesKey),
                  let data = raw.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([Int].self, from: data)
            else { return [] }
            return Set(decoded.filter { $0 >= 0 })
        }()
        let selectedTaskID: String? = {
            let value = defaults.string(forKey: Self.selectedTaskIDKey)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return value.isEmpty ? nil : value
        }()
        return ActionExpeditionSemanticStateSnapshot(
            routeProgressStep: routeProgressStep,
            failedRouteNodeIndices: failedRouteNodeIndices,
            selectedTaskID: selectedTaskID
        )
    }

    func save(_ snapshot: ActionExpeditionSemanticStateSnapshot) {
        defaults.set(max(0, snapshot.routeProgressStep), forKey: Self.routeProgressKey)
        let failed = snapshot.failedRouteNodeIndices.filter { $0 >= 0 }.sorted()
        if let data = try? JSONEncoder().encode(failed),
           let json = String(data: data, encoding: .utf8)
        {
            defaults.set(json, forKey: Self.failedNodeIndicesKey)
        } else {
            defaults.set("[]", forKey: Self.failedNodeIndicesKey)
        }
        if let selectedTaskID = snapshot.selectedTaskID?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !selectedTaskID.isEmpty
        {
            defaults.set(selectedTaskID, forKey: Self.selectedTaskIDKey)
        } else {
            defaults.removeObject(forKey: Self.selectedTaskIDKey)
        }
    }
}
