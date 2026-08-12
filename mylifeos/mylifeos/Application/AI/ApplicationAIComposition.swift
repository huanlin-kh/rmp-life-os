import SwiftUI

@MainActor
enum ApplicationAIComposition {
    static let live = ApplicationAICapability()
}

private struct ApplicationAIEnvironmentKey: EnvironmentKey {
    @MainActor static let defaultValue = ApplicationAIComposition.live
}

extension EnvironmentValues {
    var applicationAI: ApplicationAICapability {
        get { self[ApplicationAIEnvironmentKey.self] }
        set { self[ApplicationAIEnvironmentKey.self] = newValue }
    }
}
