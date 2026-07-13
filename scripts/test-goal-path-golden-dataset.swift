import Foundation

private struct GoldenCase: Decodable {
    let id: String
    let goal: String
    let deadline: String
    let intendedOutcome: String?
    let applicationContext: String?
    let successEvidence: [String]?
    let expectedReadiness: GoalReadinessStatus
    let expectedPathType: GoalPathType?
    let rejectGenericSummary: Bool?
    let rejectMissingEvidence: Bool?
    let rejectModelInference: Bool?
}

private func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

private func expectThrows(_ message: String, _ operation: () throws -> Void) {
    do { try operation(); fail(message) } catch {}
}

private func makeArchitecture(
    profile: GoalReadinessProfile,
    type: GoalPathType,
    genericSummary: Bool = false,
    coverEvidence: Bool = true
) -> GoalPathArchitecture {
    let titles = ["方向落定", "能力成形", "成果验证"]
    let stages = (0 ..< 3).map { index in
        GoalPathStage(
            id: "stage_\(index + 1)",
            title: titles[index],
            summary: "目标状态产生可观察的现实变化",
            stateBefore: "尚未形成第\(index + 1)阶段的现实成果",
            stateAfter: "已经形成第\(index + 1)阶段的现实成果",
            goalContribution: "为用户目标提供第\(index + 1)项必要条件",
            entryEvidence: [GoalPathEvidence(id: "entry_\(index + 1)", text: "已有进入本阶段的现实证据")],
            completionEvidence: [GoalPathEvidence(id: "done_\(index + 1)", text: "已保留本阶段完成结果")],
            coveredSuccessEvidence: coverEvidence && index == 2 ? profile.successEvidence : [],
            dependsOn: index == 0 ? [] : ["stage_\(index)"],
            canRunInParallelWith: []
        )
    }
    let tracks: [GoalPathTrack] = (type == .parallel || type == .hybrid) ? [
        GoalPathTrack(id: "track_1", title: "成果轨道", stageIds: ["stage_1", "stage_3"]),
        GoalPathTrack(id: "track_2", title: "验证轨道", stageIds: ["stage_2"]),
    ] : []
    let loopEnabled = type == .iterative || type == .maintenance || type == .hybrid
    let summaryTitles = genericSummary ? ["边界确认", "路径成形", "最终验收"] : titles
    return GoalPathArchitecture(
        goalUnderstanding: GoalPathUnderstanding(
            originalGoal: profile.originalGoal,
            normalizedGoal: profile.normalizedGoal,
            successDefinition: profile.successEvidence.joined(separator: "；"),
            deadline: profile.deadline
        ),
        pathArchitecture: GoalPathArchitectureDecision(
            pathType: type,
            reason: "依据目标依赖、反馈和长期维持特征选择结构",
            confidence: 0.9
        ),
        stages: stages,
        tracks: tracks,
        loopRules: GoalPathLoopRules(
            enabled: loopEnabled,
            loopStartStageId: loopEnabled ? "stage_2" : "",
            feedbackStageId: loopEnabled ? "stage_3" : "",
            replanCondition: loopEnabled ? "现实反馈显示当前方案无法达标" : ""
        ),
        summaryPath: (0 ..< 3).map { index in
            GoalPathSummaryNode(
                id: "summary_\(index + 1)",
                title: summaryTitles[index],
                summary: "形成可被现实检查的阶段成果",
                sourceStageIds: ["stage_\(index + 1)"],
                evidenceIds: ["done_\(index + 1)"]
            )
        },
        positioningSeeds: [
            GoalPathPositioningSeed(
                stageId: "stage_1",
                questionIntent: "判断用户是否已经进入真实起点",
                evidenceDimensions: ["已有成果", "现实反馈"]
            ),
        ],
        warnings: []
    )
}

@main
enum GoalPathGoldenDatasetTests {
    static func main() throws {
        guard CommandLine.arguments.count == 2 else { fail("missing dataset path") }
        let data = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
        let cases = try JSONDecoder().decode([GoldenCase].self, from: data)
        guard cases.count >= 12 else { fail("golden dataset must remain cross-domain") }

        var coveredPathTypes = Set<GoalPathType>()
        for fixture in cases {
            var profile = GoalReadinessProfile.seed(goal: fixture.goal, deadline: fixture.deadline)
            if fixture.intendedOutcome != nil || fixture.applicationContext != nil || !(fixture.successEvidence ?? []).isEmpty {
                profile = try GoalReadinessEngine.merge(
                    GoalProfilePatch(
                        normalizedGoal: fixture.intendedOutcome,
                        goalDomain: nil,
                        intendedOutcome: fixture.intendedOutcome,
                        applicationContext: fixture.applicationContext,
                        successEvidence: fixture.successEvidence ?? [],
                        source: .explicitGoal
                    ),
                    into: profile
                )
            }
            let decision = GoalReadinessEngine.evaluate(profile)
            guard decision.status == fixture.expectedReadiness else {
                fail("\(fixture.id) readiness was \(decision.status.rawValue)")
            }

            if fixture.rejectModelInference == true {
                expectThrows("\(fixture.id) accepted invented evidence") {
                    _ = try GoalReadinessEngine.merge(
                        GoalProfilePatch(successEvidence: ["模型猜测的验收标准"], source: .modelInference),
                        into: profile
                    )
                }
            }

            guard let pathType = fixture.expectedPathType else { continue }
            coveredPathTypes.insert(pathType)
            let architecture = makeArchitecture(
                profile: profile,
                type: pathType,
                genericSummary: fixture.rejectGenericSummary == true,
                coverEvidence: fixture.rejectMissingEvidence != true
            )
            if fixture.rejectGenericSummary == true || fixture.rejectMissingEvidence == true {
                expectThrows("\(fixture.id) should be rejected") {
                    try GoalPathArchitectureParser.validate(architecture, against: profile)
                }
            } else {
                try GoalPathArchitectureParser.validate(architecture, against: profile)
            }
        }
        guard coveredPathTypes == Set(GoalPathType.allCases) else {
            fail("golden dataset must cover all six path types")
        }
        print("goal path golden dataset assertions passed (\(cases.count) cases)")
    }
}
