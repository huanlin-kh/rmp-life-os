import Foundation

struct TelemetryEvent: Codable {
    let id: String
    let eventName: String
    let timestampMs: Int64
    let sessionId: String
    let userId: String
    let properties: [String: String]
}

final class TelemetryTracker {
    static let shared = TelemetryTracker()

    private let defaults: UserDefaults
    private let queue = DispatchQueue(label: "mylifeos.telemetry.queue")
    private let eventsKey = "telemetry_events_v1"
    private let userIdKey = "telemetry_user_id_v1"
    private let sessionIdKey = "telemetry_session_id_v1"
    private let lastOpenTimestampKey = "telemetry_last_open_ts_v1"
    private let maxBufferedEvents = 800

    private let userId: String
    private let sessionId: String

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let persisted = defaults.string(forKey: userIdKey), !persisted.isEmpty {
            self.userId = persisted
        } else {
            let newId = "ios-" + UUID().uuidString.lowercased()
            defaults.set(newId, forKey: userIdKey)
            self.userId = newId
        }

        let sid = "s-" + UUID().uuidString.lowercased()
        self.sessionId = sid
        defaults.set(sid, forKey: sessionIdKey)
    }

    func track(_ eventName: String, properties: [String: Any?] = [:]) {
        let cleanedName = eventName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedName.isEmpty else { return }
        let event = TelemetryEvent(
            id: UUID().uuidString.lowercased(),
            eventName: cleanedName,
            timestampMs: Int64(Date().timeIntervalSince1970 * 1000),
            sessionId: sessionId,
            userId: userId,
            properties: normalize(properties)
        )
        queue.async { [weak self] in
            self?.append(event)
        }
    }

    func trackAppOpened(openSource: String) {
        let now = Date()
        let nowTs = now.timeIntervalSince1970
        let calendar = Calendar.current
        if let lastTs = defaults.object(forKey: lastOpenTimestampKey) as? TimeInterval {
            let days = calendar.dateComponents([.day], from: Date(timeIntervalSince1970: lastTs), to: now).day ?? 0
            if days >= 1 {
                track(
                    "next_day_returned",
                    properties: [
                        "return_day_index": days,
                        "last_active_date": dayString(from: Date(timeIntervalSince1970: lastTs)),
                        "open_source": openSource,
                    ]
                )
            }
        }
        defaults.set(nowTs, forKey: lastOpenTimestampKey)
        track(
            "app_opened",
            properties: [
                "open_source": openSource,
                "opened_date": dayString(from: now),
            ]
        )
    }

    /// Newline-separated JSON objects as stored under `telemetry_events_v1`, for pasting into the MVP analytics canvas.
    func exportBufferedEventsForAnalyticsPasteboard() -> String {
        queue.sync {
            (defaults.stringArray(forKey: eventsKey) ?? []).joined(separator: "\n")
        }
    }

    private func append(_ event: TelemetryEvent) {
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(event), let raw = String(data: data, encoding: .utf8) else { return }
        var logs = defaults.stringArray(forKey: eventsKey) ?? []
        logs.append(raw)
        if logs.count > maxBufferedEvents {
            logs = Array(logs.suffix(maxBufferedEvents))
        }
        defaults.set(logs, forKey: eventsKey)
        #if DEBUG
        print("📊 [Telemetry] \(event.eventName) \(event.properties)")
        #endif
    }

    private func normalize(_ properties: [String: Any?]) -> [String: String] {
        var out: [String: String] = [:]
        for (k, v) in properties {
            let key = k.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty, let value = v else { continue }
            let converted: String
            switch value {
            case let s as String:
                converted = s
            case let b as Bool:
                converted = b ? "true" : "false"
            case let i as Int:
                converted = String(i)
            case let d as Double:
                converted = String(d)
            case let f as Float:
                converted = String(f)
            case let arr as [String]:
                converted = arr.joined(separator: ",")
            default:
                converted = String(describing: value)
            }
            let trimmed = converted.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                out[key] = trimmed
            }
        }
        return out
    }

    private func dayString(from date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: date)
    }
}
