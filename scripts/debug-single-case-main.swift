import Foundation

@main
enum DebugSingleCase {
    static func main() {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))
        let input = CommandLine.arguments.dropFirst().dropFirst().first ?? "我要英语四级"
        var state = ResultClarificationLocalEngine.State()
        let t1 = ResultClarificationLocalEngine.turn(userMessage: input, initialWish: input, prior: state)
        print("=== ROUND 1: \(input) ===")
        print("category:", t1.state.currentCategory)
        print("stage:", t1.state.currentStage)
        print("refinementStep:", t1.state.refinementStep)
        print("options:", t1.state.pendingOptions)
        print("canProceed:", t1.canProceedToValidation)
        print("reply:", t1.reply.prefix(200))
        print()
        let t2 = ResultClarificationLocalEngine.turn(userMessage: "A", initialWish: input, prior: t1.state)
        print("=== ROUND 2: A ===")
        print("category:", t2.state.currentCategory)
        print("stage:", t2.state.currentStage)
        print("refinementStep:", t2.state.refinementStep)
        print("currentNode:", t2.state.currentNode)
        print("selectedPath:", t2.state.selectedPath)
        print("options:", t2.state.pendingOptions)
        print("canProceed:", t2.canProceedToValidation)
        print("reply:", t2.reply.prefix(300))
    }
}
