import DeviceActivity
import Foundation
import ManagedSettings

final class DeepFocusMonitorExtension: DeviceActivityMonitor {
    private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("rmp.deep-focus"))

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        guard activity.rawValue == "rmp.deep-focus.session" else { return }
        store.clearAllSettings()
        UserDefaults(suiteName: "group.com.hl.mylifeos.deepfocus")?
            .removeObject(forKey: "deepFocus.activeEndDate")
    }
}
