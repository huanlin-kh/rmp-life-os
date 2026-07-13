import Foundation

@main
enum DeepFocusSessionStoreTest {
    static func main() throws {
        let suite = "rmp.deep-focus.session-test.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else { exit(1) }
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = DeepFocusSessionStore(defaults: defaults)
        let start = Date(timeIntervalSince1970: 1_000)
        let original = DeepFocusSession(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            startTime: start,
            endTime: start.addingTimeInterval(900),
            duration: 15,
            blockedApps: .init(applicationCount: 2, categoryCount: 1, webDomainCount: 0),
            taskTitle: "修复1条AI测试案例"
        )
        try store.save(original)
        require(store.loadSessions() == [original], "save and load session")

        var completed = original
        completed.completed = true
        completed.interruptCount = 2
        try store.save(completed)
        require(store.loadSessions() == [completed], "update existing session by id")
        require(completed.blockedApps.totalCount == 3, "opaque selection count")

        print("PASS Deep Focus session store")
    }

    private static func require(_ value: @autoclosure () -> Bool, _ message: String) {
        guard value() else {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }
}
