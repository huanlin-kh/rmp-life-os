import Combine
import FamilyControls
import Foundation

@MainActor
final class DeepFocusAppSelectionViewModel: ObservableObject {
    @Published var selection: FamilyActivitySelection
    @Published private(set) var safeErrorMessage: String?

    private let store: DeepFocusSelectionStore

    init(store: DeepFocusSelectionStore? = nil) {
        let resolvedStore = store ?? DeepFocusSelectionStore()
        self.store = resolvedStore
        do {
            selection = try resolvedStore.load()
        } catch {
            selection = FamilyActivitySelection()
            safeErrorMessage = ApplicationSafeErrorMapper.message(for: error)
        }
    }

    var canSave: Bool { selection.hasDeepFocusItems }

    func save() -> Bool {
        do {
            try store.save(selection)
            safeErrorMessage = nil
            return true
        } catch {
            safeErrorMessage = ApplicationSafeErrorMapper.message(for: error)
            return false
        }
    }
}
