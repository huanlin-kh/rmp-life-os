import Foundation
import Combine

enum ActionHomeSurface: String, Equatable {
    case problemSolver
    case actionRoute
    case problemArchive

    static let persistenceKey = "problem_solver_action_home_surface_v1"

    static func restored(from rawValue: String?) -> ActionHomeSurface {
        rawValue.flatMap(ActionHomeSurface.init(rawValue:)) ?? .problemSolver
    }
}

/// Keeps the currently mounted action-home surface alive independently of the
/// large `ActionPageContent` value tree. Persistence is only the restore path;
/// the published value is the live source of truth for the current launch.
final class ActionHomeSurfaceStore: ObservableObject {
    @Published private(set) var surface: ActionHomeSurface

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        surface = ActionHomeSurface.restored(
            from: defaults.string(forKey: ActionHomeSurface.persistenceKey)
        )
    }

    func select(_ target: ActionHomeSurface) {
        guard surface != target else { return }
        surface = target
        defaults.set(target.rawValue, forKey: ActionHomeSurface.persistenceKey)
    }
}

struct ProblemSolverSubmission: Identifiable, Equatable {
    let id: UUID
    let text: String
}

struct ProblemSolverActionHomeState: Equatable {
    var draft = ""
    private(set) var isSubmitting = false
    private(set) var activeSubmissionID: UUID?

    mutating func selectQuickPrompt(_ text: String) {
        draft = text
    }

    mutating func beginSubmission(id: UUID = UUID()) -> ProblemSolverSubmission? {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSubmitting else { return nil }
        isSubmitting = true
        activeSubmissionID = id
        return ProblemSolverSubmission(id: id, text: text)
    }

    mutating func finishSubmission(id: UUID) {
        guard activeSubmissionID == id else { return }
        isSubmitting = false
        activeSubmissionID = nil
    }
}
