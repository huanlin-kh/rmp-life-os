import Foundation

@MainActor
enum ActionExpeditionApplicationComposition {
    static func makeSemanticStateAuthority(
        defaults: UserDefaults = .standard
    ) -> ActionExpeditionSemanticStateAuthority {
        ActionExpeditionSemanticStateAuthority(
            store: UserDefaultsActionExpeditionSemanticStateStore(defaults: defaults)
        )
    }
}
