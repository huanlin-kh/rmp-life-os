import Foundation

final class DeepFocusSessionStore {
    private let key = "deepFocus.sessions.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadSessions() -> [DeepFocusSession] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([DeepFocusSession].self, from: data)) ?? []
    }

    func save(_ session: DeepFocusSession) throws {
        var sessions = loadSessions()
        if let index = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[index] = session
        } else {
            sessions.append(session)
        }
        defaults.set(try JSONEncoder().encode(sessions), forKey: key)
    }
}

