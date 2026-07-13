import Foundation

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

func assertPriorityTarget(
    _ input: String,
    expectedCategory: String,
    expectedTerm: String,
    excludedTerm: String
) {
    let turn = ResultClarificationFiveLayerOrchestrator.turn(userMessage: input, priorLocal: .init())
    let combined = [
        turn.reply,
        turn.localState.currentCategory,
        turn.localState.draftGoal,
        turn.localState.currentNode,
        turn.localState.pendingOptions.joined(separator: " "),
        turn.localState.judgmentBasis.joined(separator: " "),
    ].joined(separator: "\n")

    if turn.localState.currentCategory != expectedCategory {
        fail("expected category \(expectedCategory), got \(turn.localState.currentCategory) for \(input): \(combined)")
    }
    if !combined.localizedCaseInsensitiveContains(expectedTerm) {
        fail("expected priority target term '\(expectedTerm)' for \(input): \(combined)")
    }
    if combined.localizedCaseInsensitiveContains(excludedTerm) {
        fail("priority target retained excluded earlier goal '\(excludedTerm)' for \(input): \(combined)")
    }
}

@main
struct PriorityTargetTest {
    static func main() {
        assertPriorityTarget(
            "我既想法考，但现在最重要的是通过课程考核",
            expectedCategory: "学习",
            expectedTerm: "课程考核",
            excludedTerm: "法考"
        )
        assertPriorityTarget(
            "我既想复合，但现在最重要的是上线MVP",
            expectedCategory: "产品",
            expectedTerm: "MVP",
            excludedTerm: "复合"
        )

        print("PASS priority target checks")
    }
}
