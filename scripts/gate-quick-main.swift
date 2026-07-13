import Foundation

@main
enum GateQuick {
    static func main() {
        let s = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: "我想自由职业但是没有技能",
            confirmedPath: ["自由职业", "低门槛接单方向"]
        )
        print("node:", s)
        print("gate:", GoalClarificationStopGate.passesResultSentenceGate(currentNode: s))
        print("eval:", GoalClarificationStopGate.evaluate(currentNode: s))
    }
}
