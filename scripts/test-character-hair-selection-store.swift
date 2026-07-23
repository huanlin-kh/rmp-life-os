import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

@main
enum CharacterHairSelectionStoreTest {
    static func main() {
        let suiteName = "CharacterHairSelectionStoreTest"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        require(CharacterHairSelectionStore.storageKey == "character_appearance_hair_v1", "uses the versioned storage key")
        require(CharacterHairSelectionStore.selectedHairAsset(in: defaults) == "0205", "defaults to adventure short hair")

        defaults.set("6b8a", forKey: CharacterHairSelectionStore.storageKey)
        require(CharacterHairSelectionStore.selectedHairAsset(in: defaults) == "6b8a", "loads an allowed saved hairstyle")

        require(CharacterHairSelectionStore.save("8fca", in: defaults), "accepts an unlocked hairstyle")
        require(defaults.string(forKey: CharacterHairSelectionStore.storageKey) == "8fca", "persists the accepted hairstyle")

        defaults.set("unknown", forKey: CharacterHairSelectionStore.storageKey)
        require(CharacterHairSelectionStore.selectedHairAsset(in: defaults) == "0205", "falls back when stored data is invalid")

        defaults.set("6176", forKey: CharacterHairSelectionStore.storageKey)
        require(!CharacterHairSelectionStore.save("cc6c", in: defaults), "rejects a locked hairstyle")
        require(defaults.string(forKey: CharacterHairSelectionStore.storageKey) == "6176", "a rejected save preserves the committed hairstyle")

        print("PASS CharacterHairSelectionStore")
    }
}
