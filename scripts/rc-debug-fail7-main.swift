import Foundation

@main
enum RCDebugFail7 {
    static func main() {
        let root = URL(fileURLWithPath: CommandLine.arguments[1])
        ResultClarificationCaseLibrary.configureDataDirectory(
            root.appendingPathComponent("mylifeos/mylifeos/Data")
        )
        let inputs = [
            "我想证明自己",
            "我要完成验证目标AI",
            "我要完成内容定位",
            "我想创业，具体是开线下店",
            "我想拥有更多选择权",
            "我不知道要不要结婚",
            "我不知道要不要生孩子",
        ]
        for input in inputs + ["开线下店"] {
            let c = ResultClarificationClassifier.classify(userInput: input)
            let gs = ResultClarificationGoalStructure.buildReply(classification: c)
            print("=== classify \(input)")
            print("  cat:", c.primaryCategory, "structure:", c.goalStructureType, "interaction:", c.interactionNodeType)
            print("  candidates:", c.candidateResults.prefix(4))
            print("  buildReply:", gs.map { String($0.prefix(120).replacingOccurrences(of: "\n", with: " | ")) } ?? "nil")

            let local = ResultClarificationLocalEngine.turn(userMessage: input, initialWish: input, prior: .init())
            print("  local cat:", local.state.currentCategory, "step:", local.state.refinementStep)
            print("  local reply:", local.reply.prefix(160).replacingOccurrences(of: "\n", with: " | "))

            let core = ResultClarificationCoreEngine.turn(
                userMessage: input,
                initialWish: input,
                priorLocal: .init()
            )
            print("  core step:", core.localState.refinementStep, "canProceed:", core.canProceedToValidation)
                userMessage: input,
                initialWish: input,
                priorLocal: .init()
            )
            print("  orch cat:", outcome.localState.currentCategory, "review:", outcome.trace.outputReviewPassed)
            print("  orch reply:", outcome.reply.prefix(160).replacingOccurrences(of: "\n", with: " | "))
            print()
        }
    }
}
