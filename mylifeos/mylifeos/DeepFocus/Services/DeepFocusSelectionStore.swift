import FamilyControls
import Foundation

final class DeepFocusSelectionStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults? = UserDefaults(suiteName: DeepFocusConstants.appGroupID)) {
        self.defaults = defaults ?? .standard
    }

    func load() throws -> FamilyActivitySelection {
        guard let data = defaults.data(forKey: DeepFocusConstants.selectionStorageKey) else {
            return FamilyActivitySelection()
        }
        do {
            return try PropertyListDecoder().decode(FamilyActivitySelection.self, from: data)
        } catch {
            throw DeepFocusServiceError.selectionDecodingFailed
        }
    }

    func save(_ selection: FamilyActivitySelection) throws {
        guard selection.hasDeepFocusItems else {
            throw DeepFocusServiceError.emptySelection
        }
        do {
            defaults.set(try PropertyListEncoder().encode(selection), forKey: DeepFocusConstants.selectionStorageKey)
        } catch {
            throw DeepFocusServiceError.selectionEncodingFailed
        }
    }
}

extension FamilyActivitySelection {
    var hasDeepFocusItems: Bool {
        !applicationTokens.isEmpty || !categoryTokens.isEmpty || !webDomainTokens.isEmpty
    }
}

