import Foundation

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

func assertExplicitSwitch(
    priorInput: String,
    switchInput: String,
    expectedCategory: String,
    expectedTerm: String,
    excludedTerm: String
) {
    let first = ResultClarificationFiveLayerOrchestrator.turn(userMessage: priorInput, priorLocal: .init())
    let switched = ResultClarificationFiveLayerOrchestrator.turn(
        userMessage: switchInput,
        initialWish: first.localState.subtitle.isEmpty ? priorInput : first.localState.subtitle,
        priorLocal: first.localState
    )
    let combined = [
        switched.reply,
        switched.localState.currentCategory,
        switched.localState.draftGoal,
        switched.localState.currentNode,
        switched.localState.pendingOptions.joined(separator: " "),
        switched.localState.judgmentBasis.joined(separator: " "),
    ].joined(separator: "\n")

    if !switched.resetOldPath {
        fail("expected explicit switch to reset old path: \(combined)")
    }
    if switched.reply.contains("请选择") && switched.reply.contains("继续当前目标") {
        fail("explicit switch should not ask for switch confirmation: \(combined)")
    }
    if switched.localState.currentCategory != expectedCategory {
        fail("expected category \(expectedCategory), got \(switched.localState.currentCategory): \(combined)")
    }
    if !combined.localizedCaseInsensitiveContains(expectedTerm) {
        fail("expected switched goal term '\(expectedTerm)': \(combined)")
    }
    if combined.localizedCaseInsensitiveContains(excludedTerm) {
        fail("explicit switch retained old goal term '\(excludedTerm)': \(combined)")
    }
}

@main
struct ExplicitGoalSwitchTest {
    static func main() {
        assertExplicitSwitch(
            priorInput: "我很焦虑",
            switchInput: "刚才说的是焦虑，现在换成开一家咖啡店",
            expectedCategory: "事业",
            expectedTerm: "咖啡店",
            excludedTerm: "焦虑"
        )

        assertExplicitSwitch(
            priorInput: "我想多赚钱",
            switchInput: "刚才说的是存钱，现在换成晋升主管",
            expectedCategory: "职业",
            expectedTerm: "晋升主管",
            excludedTerm: "存钱"
        )

        print("PASS explicit goal switch checks")
    }
}
