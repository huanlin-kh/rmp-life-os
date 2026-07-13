import Foundation

@main
enum RCDebug {
    static func main() {
        ResultClarificationCaseLibrary.configureDataDirectory(
            URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent("mylifeos/mylifeos/Data")
        )
        let inputs = ["我要考研上岸", "我要考公上岸", "我要完成作品集", "我要100个付费用户", "我要减到60kg"]
        for input in inputs {
            let c = ResultClarificationClassifier.classify(userInput: input)
            print("=== classify \(input)")
            print("  structure:", c.goalStructureType, "interaction:", c.interactionNodeType)
            print("  candidates:", c.candidateResults.prefix(4))
            if let r = ResultClarificationGoalStructure.buildReply(classification: c) {
                print("  buildReply:", String(r.prefix(80).replacingOccurrences(of: "\n", with: " | ")))
            } else { print("  buildReply: nil") }
            let d = ResultClarificationDecisionEngine.decide(userInput: input)
            print("  decision:", d.decisionType.rawValue, d.options.prefix(4))

            let turn = ResultClarificationLocalEngine.turn(
                userMessage: input,
                initialWish: input,
                prior: .init()
            )
            print("--- \(input)")
            print("cat:", turn.state.currentCategory, "gt:", turn.state.goalType)
            print("opts:", turn.state.pendingOptions)
            print("proceed:", turn.canProceedToValidation)
            print(String(turn.reply.prefix(180).replacingOccurrences(of: "\n", with: " | ")))
        }
    }
}
