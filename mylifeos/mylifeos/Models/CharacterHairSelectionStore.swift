import Foundation

enum CharacterHairSelectionStore {
    static let storageKey = "character_appearance_hair_v1"
    static let defaultHairAsset = "0205"
    static let availableHairAssets: Set<String> = ["0205", "6b8a", "8fca", "6176"]

    static func normalizedHairAsset(_ assetName: String?) -> String {
        guard let assetName, availableHairAssets.contains(assetName) else {
            return defaultHairAsset
        }
        return assetName
    }

    static func selectedHairAsset(in defaults: UserDefaults = .standard) -> String {
        normalizedHairAsset(defaults.string(forKey: storageKey))
    }

    @discardableResult
    static func save(_ assetName: String, in defaults: UserDefaults = .standard) -> Bool {
        guard availableHairAssets.contains(assetName) else { return false }
        defaults.set(assetName, forKey: storageKey)
        return true
    }
}
