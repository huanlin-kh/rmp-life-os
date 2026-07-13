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
        guard selection.hasDeepFocusItems else {
            throw DeepFocusServiceError.emptySelection
        }

        let endDate = now.addingTimeInterval(duration.seconds)
        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(in: calendar.timeZone, from: now),
            intervalEnd: calendar.dateComponents(in: calendar.timeZone, from: endDate),
            repeats: false
        )

        do {
            activityCenter.stopMonitoring([.deepFocusSession])
            try activityCenter.startMonitoring(.deepFocusSession, during: schedule)
        } catch {
            throw DeepFocusServiceError.scheduleFailed(error.localizedDescription)
        }

        applyShields(selection)
        defaults.set(endDate, forKey: DeepFocusConstants.activeEndDateKey)
        return endDate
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

