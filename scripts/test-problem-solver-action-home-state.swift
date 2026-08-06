import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

@main
struct ProblemSolverActionHomeStateTest {
    static func main() {
        var state = ProblemSolverActionHomeState()
        require(state.surface == .problemSolver, "post-onboarding action home must default to problem solver")

        state.selectQuickPrompt("我心里很乱")
        state.selectQuickPrompt("卡住了")
        require(state.draft == "卡住了", "a new chip must replace the prior draft")

        state.draft = "   "
        require(state.beginSubmission(id: UUID()) == nil, "whitespace-only input must not submit")

        state.draft = "  我需要做选择  "
        let id = UUID()
        let submission = state.beginSubmission(id: id)
        require(
            submission == ProblemSolverSubmission(id: id, text: "我需要做选择"),
            "submission must be trimmed"
        )
        require(state.beginSubmission(id: UUID()) == nil, "routing must suppress duplicate taps")

        state.finishSubmission(id: UUID())
        require(state.isSubmitting, "a different route acknowledgement must not unlock submit")
        state.finishSubmission(id: id)
        require(!state.isSubmitting, "completion must unlock submit")
        require(
            InsightInitialEntry.text(id: id, text: "x").id == id,
            "route identity must remain stable"
        )

        print("PASS problem solver action home state")
    }
}
