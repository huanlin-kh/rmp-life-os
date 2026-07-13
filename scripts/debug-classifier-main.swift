import Foundation

@main
enum DebugClassifier {
    static func main() {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))
        let input = CommandLine.arguments.dropFirst().dropFirst().first ?? "我要英语四级"
        let c = ResultClarificationClassifier.classify(userInput: input)
        print("needsClarification:", c.needsClarification)
        print("canProceed:", c.canProceed)
        print("candidates:", c.candidateResults)
        print("recommended:", c.recommendedResult)
        print("goalStructure:", c.goalStructureType)
        print("interaction:", c.interactionNodeType)
        if let s = ResultClarificationSpecificGoalEngine.detect(userInput: input) {
            print("specific:", s.matchedSignal, "clear:", s.isClearEnough, "target:", s.matchedTarget)
        }
        let d = ResultClarificationDecisionEngine.decide(userInput: input)
        print("decision:", d.decisionType, "allows:", d.allowsConvergence, "options:", d.options)
        print("structure:", ResultClarificationStructureDetector.detect(userInput: input).structureObstacle)
        print("mustForceGap:", ResultClarificationLocalEngine.mustForceFirstRoundGap(userInput: input, roundCount: 0))
        print("verdict:", GoalClarificationStopGate.evaluate(currentNode: input))
        print("dims stripped 英语四级:", ResultClarificationRefinement.assessVerifiability("英语四级"))
        print("dims full:", ResultClarificationRefinement.assessVerifiability(input))
    }
}
