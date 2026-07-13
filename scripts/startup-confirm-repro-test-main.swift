import Foundation

@main
struct StartupConfirmReproTest {
    static func main() {
        var prior = ResultClarificationLocalEngine.State()
        prior.subtitle = "我想创业但是不知道做什么好"
        prior.pendingOptions = ["是", "调整"]
        prior.currentNode = "月营收达到1万元"
        prior.draftGoal = "月营收达到1万元"
        prior.currentStage = "confirm"
        prior.selectedPath = ["我想创业但是不知道做什么好", "月营收达到1万元"]
        prior.currentCategory = "事业"

        let outcome = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "是",
            initialWish: "我想创业但是不知道做什么好",
            priorLocal: prior
        )
        print("REPLY:", outcome.reply)
        print("OPTS:", outcome.localState.pendingOptions)
        print("CAN:", outcome.canProceedToValidation)
        print("STAGE:", outcome.localState.currentStage)
        print("FAILURES:", outcome.trace.outputReviewFailures)
    }
}
