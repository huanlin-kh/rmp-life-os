import Foundation

private func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

private func expectThrows(_ message: String, _ operation: () throws -> Void) {
    do {
        try operation()
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    } catch {}
}

@main
enum GoalReadinessTests {
    static func main() throws {
        let vague = GoalReadinessProfile.seed(goal: "学会编程", deadline: "30天")
        let vagueDecision = GoalReadinessEngine.evaluate(vague)
        expect(vagueDecision.status == .needsClarification, "vague learning goal must clarify")
        expect(vagueDecision.nextDimension == .intendedOutcome, "ask intended outcome first")

        expectThrows("model inference cannot satisfy readiness") {
            _ = try GoalReadinessEngine.merge(
                GoalProfilePatch(
                    intendedOutcome: "独立发布一个 App",
                    applicationContext: nil,
                    successEvidence: [],
                    source: .modelInference
                ),
                into: vague
            )
        }

        var ready = try GoalReadinessEngine.merge(
            .userAnswer(dimension: .intendedOutcome, values: ["独立完成一个可运行的记账 App"]),
            into: vague
        )
        ready = try GoalReadinessEngine.merge(
            .userAnswer(dimension: .applicationContext, values: ["iPhone 个人记账"]),
            into: ready
        )
        ready = try GoalReadinessEngine.merge(
            .userAnswer(dimension: .successEvidence, values: ["真机可以完成一次记账和查询"]),
            into: ready
        )
        expect(GoalReadinessEngine.evaluate(ready).status == .readyForArchitecture, "explicit evidence makes goal ready")
        expect(GoalReadinessEngine.evaluate(ready).nextDimension == nil, "ready goal has no next question")

        var exhausted = ready
        exhausted.successEvidence = []
        exhausted.resolvedDimensions.removeAll { $0 == .successEvidence }
        exhausted.questionCount = 5
        expect(GoalReadinessEngine.evaluate(exhausted).status == .clarificationLimitReached, "stop after five questions")

        print("goal readiness assertions passed")
    }
}
