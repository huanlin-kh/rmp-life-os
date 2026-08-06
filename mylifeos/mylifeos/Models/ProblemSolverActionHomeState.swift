import Foundation

enum ActionHomeSurface: Equatable {
    case problemSolver
    case actionRoute
}

struct ProblemSolverSubmission: Identifiable, Equatable {
    let id: UUID
    let text: String
}

struct ProblemSolverActionHomeState: Equatable {
    var surface: ActionHomeSurface = .problemSolver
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
