import Combine
import FamilyControls
import Foundation

@MainActor
final class DeepFocusAppSelectionViewModel: ObservableObject {
    @Published var selection: FamilyActivitySelection
    @Published private(set) var errorMessage: String?

    private let store: DeepFocusSelectionStore

    init(store: DeepFocusSelectionStore? = nil) {
        let resolvedStore = store ?? DeepFocusSelectionStore()
        self.store = resolvedStore
        do {
            selection = try resolvedStore.load()
        } catch {
            selection = FamilyActivitySelection()
            errorMessage = error.localizedDescription
        }
    }

    var canSave: Bool { selection.hasDeepFocusItems }

    func save() -> Bool {
        do {
            try store.save(selection)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
