import Foundation
import SwiftUI

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

@main
enum CharacterAppearanceSelectionStoreTest {
    static func main() {
        let standardDefaults = UserDefaults.standard
        let hairStorageKey = CharacterHairSelectionStore.storageKey
        let priorStandardHair = standardDefaults.object(forKey: hairStorageKey)
        defer {
            if let priorStandardHair {
                standardDefaults.set(priorStandardHair, forKey: hairStorageKey)
            } else {
                standardDefaults.removeObject(forKey: hairStorageKey)
            }
        }
        standardDefaults.set("0205", forKey: hairStorageKey)

        let suiteName = "CharacterAppearanceSelectionStoreTest.\(UUID().uuidString)"
        let customDefaults = UserDefaults(suiteName: suiteName)!
        customDefaults.removePersistentDomain(forName: suiteName)
        defer { customDefaults.removePersistentDomain(forName: suiteName) }

        var selection = CharacterAppearanceSelection()
        selection.hair = "6b8a"
        selection.top = "ad4ca"
        selection.pants = "9c1f"
        selection.shoes = "7dc9"
        selection.accessory = "22_go"
        selection.back = "19_a"

        require(
            CharacterAppearanceSelectionStore.save(selection, in: customDefaults),
            "saves a fully valid appearance into injected defaults"
        )
        require(
            CharacterAppearanceSelectionStore.selectedSelection(in: customDefaults) == selection,
            "reloads hair and non-hair fields from the same injected defaults"
        )

        var lockedHairSelection = selection
        lockedHairSelection.hair = "cc6c"
        require(
            !CharacterAppearanceSelectionStore.save(lockedHairSelection, in: customDefaults),
            "rejects a locked hairstyle"
        )
        require(
            CharacterAppearanceSelectionStore.selectedSelection(in: customDefaults) == selection,
            "a rejected locked hairstyle preserves the prior selection"
        )

        var invalidTopSelection = selection
        invalidTopSelection.top = "missing"
        require(
            !CharacterAppearanceSelectionStore.save(invalidTopSelection, in: customDefaults),
            "rejects an invalid top"
        )
        require(
            CharacterAppearanceSelectionStore.selectedSelection(in: customDefaults) == selection,
            "a rejected invalid top preserves the prior selection"
        )

        var childSelection = CharacterAppearanceSelection()
        childSelection.top = "7ac1"
        childSelection.pants = "3cd4"
        childSelection.shoes = "2f3c"
        require(
            CharacterAppearanceSelectionStore.save(childSelection, in: customDefaults),
            "saves the first child-avatar top"
        )

        var changedTopSelection = CharacterAppearanceSelectionStore.selectedSelection(
            in: customDefaults
        )
        changedTopSelection.top = "f2a3"
        require(changedTopSelection.pants == "3cd4", "top change preserves pants")
        require(changedTopSelection.shoes == "2f3c", "top change preserves shoes")
        require(
            CharacterAppearanceSelectionStore.save(changedTopSelection, in: customDefaults),
            "saves the changed child-avatar top"
        )

        let reloadedTopSelection = CharacterAppearanceSelectionStore.selectedSelection(
            in: customDefaults
        )
        require(reloadedTopSelection.top == "f2a3", "reloads the changed top")
        require(reloadedTopSelection.pants == "3cd4", "reloaded top preserves pants")
        require(reloadedTopSelection.shoes == "2f3c", "reloaded top preserves shoes")

        print("PASS CharacterAppearanceSelectionStore")
    }
}
