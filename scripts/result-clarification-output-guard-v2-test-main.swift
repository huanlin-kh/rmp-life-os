import Foundation

@main
enum ResultClarificationOutputGuardV2Tests {
    static func main() {
        let guardV2 = ResultClarificationOutputGuardV2()

        let crossDomain = OutputIntent.offerResultCandidates(
            question: "你更想获得哪种结果？",
            candidates: ResultClarificationStrongResultLibrary.candidates(for: .wealthIncome)
        )
        let appearanceState = lockedState(domain: .appearance)
        precondition(guardV2.review(state: appearanceState, intent: crossDomain).isAllowed == false)

        let weakConfirm = OutputIntent.confirmResult("获得收入")
        precondition(guardV2.review(state: lockedState(domain: .wealthIncome), intent: weakConfirm).isAllowed == false)

        let reducer = ResultClarificationSessionReducer()
        let result = ResultClarificationStrongResultLibrary.candidates(for: .wealthIncome)
            .first { $0.text == "获得第一笔副业收入" }!
        var selecting = lockedState(domain: .wealthIncome)
        selecting.stage = .choosingResult
        selecting.candidates = ResultClarificationStrongResultLibrary.candidates(for: .wealthIncome)
        let selected = reducer.reduce(selecting, .candidateSelected(result.id))
        precondition(selected.state.stage == .confirmingResult)
        precondition(selected.state.currentResult == result.text)

        let approved = reducer.reduce(selected.state, .convergenceApproved(result.text))
        precondition(approved.state.stage == .converged)
        precondition(approved.effects == [.proceedToValidation(result.text)])

        var cannotConverge = lockedState(domain: .wealthIncome)
        cannotConverge.roundCount = 99
        cannotConverge.stage = .choosingResult
        let rejected = reducer.reduce(cannotConverge, .convergenceApproved("获得收入"))
        precondition(rejected.state.stage != .converged)

        print("PASS result clarification output guard v2")
    }

    private static func lockedState(domain: ResultDomain) -> GoalSessionState {
        var state = GoalSessionState.fresh(input: "测试")
        state.currentDomain = domain
        state.stage = .exploring
        return state
    }
}
