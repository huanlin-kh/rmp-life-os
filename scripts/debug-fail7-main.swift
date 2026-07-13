import Foundation

@main
enum DebugFail7 {
    static func main() {
        let root = URL(fileURLWithPath: "/Volumes/SSD/MyProjects/my-life-os真身")
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))
        let ids = [55, 186, 249, 326, 640, 661, 662]
        let inputs = [
            55: "我想证明自己",
            186: "我要完成验证目标AI",
            249: "我要完成内容定位",
            326: "我想创业，具体是开线下店",
            640: "我想拥有更多选择权",
            661: "我不知道要不要结婚",
            662: "我不知道要不要生孩子",
        ]
        for id in ids {
            let input = inputs[id]!
            let outcome = ResultClarificationFiveLayerOrchestrator.turn(userMessage: input, initialWish: input)
            print("=== #\(id) \(input) ===")
            print("cat:", outcome.localState.currentCategory)
            print("review:", outcome.trace.outputReviewPassed, outcome.trace.outputReviewFailures)
            print("out:", outcome.reply.prefix(180).replacingOccurrences(of: "\n", with: " | "))
            print()
        }
    }
}
