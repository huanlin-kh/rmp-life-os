import SwiftUI

@MainActor
enum ApplicationAIComposition {
    static let live = ApplicationAICapability(
        governanceAudit: GovernanceAuditComposition.live
    )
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
