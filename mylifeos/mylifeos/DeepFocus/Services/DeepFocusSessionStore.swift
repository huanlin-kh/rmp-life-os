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

    /// 新开一局前归档仍标记为进行中的旧会话，避免沙滩专注页误读 15 分钟默认时长。
    func retireIncompleteSessions(except sessionId: UUID, now: Date = Date()) throws {
        var sessions = loadSessions()
        var changed = false
        for index in sessions.indices where !sessions[index].completed && sessions[index].id != sessionId {
            sessions[index].completed = true
            sessions[index].endTime = now
            changed = true
        }
        guard changed else { return }
        defaults.set(try JSONEncoder().encode(sessions), forKey: key)
    }
}

