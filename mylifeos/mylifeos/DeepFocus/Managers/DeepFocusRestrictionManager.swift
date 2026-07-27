import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

@MainActor
final class DeepFocusRestrictionManager {
    private let settingsStore = ManagedSettingsStore(
        named: ManagedSettingsStore.Name(DeepFocusConstants.storeName)
    )
    private let activityCenter = DeviceActivityCenter()
    private let defaults: UserDefaults
    private let calendar: Calendar

    init(
        defaults: UserDefaults? = UserDefaults(suiteName: DeepFocusConstants.appGroupID),
        calendar: Calendar = .current
    ) {
        self.defaults = defaults ?? .standard
        self.calendar = calendar
    }

    func start(
        selection: FamilyActivitySelection,
        duration: DeepFocusDuration,
        now: Date = Date()
    ) throws -> Date {
        try start(selection: selection, durationMinutes: duration.rawValue, now: now)
    }

    func start(
        selection: FamilyActivitySelection,
        durationMinutes: Int,
        now: Date = Date()
    ) throws -> Date {
        guard selection.hasDeepFocusItems else {
            throw DeepFocusServiceError.emptySelection
        }

        let minutes = max(1, durationMinutes)
        let sessionEndDate = now.addingTimeInterval(TimeInterval(minutes * 60))
        let schedule = try makeDeviceActivitySchedule(now: now, sessionEnd: sessionEndDate)

        do {
            activityCenter.stopMonitoring([.deepFocusSession])
            try activityCenter.startMonitoring(.deepFocusSession, during: schedule)
        } catch {
            throw DeepFocusServiceError.scheduleFailed(error.localizedDescription)
        }

        applyShields(selection)
        defaults.set(sessionEndDate, forKey: DeepFocusConstants.activeEndDateKey)
        return sessionEndDate
    }

    func stop() {
        activityCenter.stopMonitoring([.deepFocusSession])
        settingsStore.clearAllSettings()
        defaults.removeObject(forKey: DeepFocusConstants.activeEndDateKey)
    }

    @discardableResult
    func reconcileExpiredSession(now: Date = Date()) -> Bool {
        guard let endDate = defaults.object(forKey: DeepFocusConstants.activeEndDateKey) as? Date,
              now >= endDate else {
            return false
        }
        stop()
        return true
    }

    /// DeviceActivity 非重复日程：只用 YMDHMS；跨日则截到当天 23:59:59，避免 "date range is invalid"。
    private func makeDeviceActivitySchedule(now: Date, sessionEnd: Date) throws -> DeviceActivitySchedule {
        let components: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        var monitoredUntil = sessionEnd

        if !calendar.isDate(now, inSameDayAs: sessionEnd) {
            guard let endOfDay = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: now) else {
                throw DeepFocusServiceError.scheduleFailed("无法计算当日结束时间。")
            }
            monitoredUntil = max(endOfDay, now.addingTimeInterval(60))
        }

        if monitoredUntil <= now {
            monitoredUntil = now.addingTimeInterval(60)
        }

        let startComponents = calendar.dateComponents(components, from: now)
        let endComponents = calendar.dateComponents(components, from: monitoredUntil)
        return DeviceActivitySchedule(
            intervalStart: startComponents,
            intervalEnd: endComponents,
            repeats: false
        )
    }

    private func applyShields(_ selection: FamilyActivitySelection) {
        settingsStore.shield.applications = selection.applicationTokens.isEmpty
            ? nil
            : selection.applicationTokens
        settingsStore.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil
            : .specific(selection.categoryTokens)
        settingsStore.shield.webDomains = selection.webDomainTokens.isEmpty
            ? nil
            : selection.webDomainTokens
    }
}

extension DeviceActivityName {
    static let deepFocusSession = Self(DeepFocusConstants.activityName)
}
