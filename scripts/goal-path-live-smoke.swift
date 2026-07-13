import Foundation

private func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

@main
enum GoalPathLiveSmoke {
    static func main() async throws {
        var vagueProfile = GoalReadinessProfile.seed(goal: "学会编程", deadline: "30天")
        let extracted = try await GoalProfileAnalysisAIService().analyze(
            goal: vagueProfile.originalGoal,
            deadline: vagueProfile.deadline
        )
        if !extracted.changedDimensions.isEmpty {
            vagueProfile = try GoalReadinessEngine.merge(extracted, into: vagueProfile)
        }
        let vagueDecision = GoalReadinessEngine.evaluate(vagueProfile)
        guard vagueDecision.status == .needsClarification else {
            fail("vague goal bypassed clarification")
        }

        var specified = GoalReadinessProfile.seed(
            goal: "独立发布一个供个人使用的 iPhone 记账 App，用户能完成记账与查询",
            deadline: "180天"
        )
        specified = try GoalReadinessEngine.merge(
            GoalProfilePatch(
                normalizedGoal: "独立发布可真实使用的 iPhone 记账 App",
                goalDomain: "产品",
                intendedOutcome: "发布一个可真实使用的记账 App",
                applicationContext: "供个人在 iPhone 上记录和查询账目",
                successEvidence: ["App 已发布且用户能完成记账与查询"],
                source: .explicitGoal
            ),
            into: specified
        )
        guard GoalReadinessEngine.evaluate(specified).status == .readyForArchitecture else {
            fail("specified goal was not ready")
        }

        let candidate = try await GoalPathArchitectAIService().generate(profile: specified)
        let result = try await GoalPathQualityGate().evaluate(
            profile: specified,
            candidate: candidate
        )
        guard case .accepted(let accepted) = result else {
            fail("premium architecture was not accepted")
        }
        print(
            "goal path live smoke passed: vague=clarify, " +
            "specified=accepted, type=\(accepted.pathArchitecture.pathType.rawValue), " +
            "stages=\(accepted.stages.count), summary=\(accepted.summaryPath.count)"
        )
    }
}
