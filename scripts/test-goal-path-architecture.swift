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

private func makeArchitecture(
    type: GoalPathType,
    stageCount: Int = 5,
    confidence: Double = 0.92,
    warnings: [String] = []
) -> GoalPathArchitecture {
    let numerals = ["一", "二", "三", "四", "五", "六", "七", "八"]
    let stages = (1 ... stageCount).map { index in
        GoalPathStage(
            id: "stage_\(index)",
            title: "关键阶段\(numerals[index - 1])",
            summary: "目标状态发生可判断的变化",
            stateBefore: "尚未具备第\(numerals[index - 1])阶段的现实结果",
            stateAfter: "已经具备第\(numerals[index - 1])阶段的现实结果",
            goalContribution: "为最终闭环提供第\(numerals[index - 1])项必要能力",
            entryEvidence: [GoalPathEvidence(id: "entry_\(index)", text: "已出现进入该阶段的明确证据")],
            completionEvidence: [GoalPathEvidence(id: "completion_\(index)", text: "已保留完成该阶段的现实结果")],
            coveredSuccessEvidence: index == stageCount ? ["真实用户可以完成核心闭环"] : [],
            dependsOn: index == 1 ? [] : ["stage_\(index - 1)"],
            canRunInParallelWith: []
        )
    }
    let tracks: [GoalPathTrack]
    if type == .parallel || type == .hybrid {
        tracks = [
            GoalPathTrack(id: "track_1", title: "价值轨道", stageIds: stages.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element.id)),
            GoalPathTrack(id: "track_2", title: "验证轨道", stageIds: stages.enumerated().filter { !$0.offset.isMultiple(of: 2) }.map(\.element.id)),
        ]
    } else {
        tracks = []
    }
    let loopEnabled = type == .iterative || type == .maintenance || type == .hybrid
    let summaryCount = min(stageCount, 6)
    return GoalPathArchitecture(
        goalUnderstanding: GoalPathUnderstanding(
            originalGoal: "建立一个可验证的目标系统",
            normalizedGoal: "完成并稳定运行目标系统",
            successDefinition: "真实用户可以完成核心闭环",
            deadline: "180天"
        ),
        pathArchitecture: GoalPathArchitectureDecision(
            pathType: type,
            reason: "根据目标的依赖、反馈和维持特征选择结构",
            confidence: confidence
        ),
        stages: stages,
        tracks: tracks,
        loopRules: GoalPathLoopRules(
            enabled: loopEnabled,
            loopStartStageId: loopEnabled ? stages[1].id : "",
            feedbackStageId: loopEnabled ? stages[min(2, stages.count - 1)].id : "",
            replanCondition: loopEnabled ? "真实反馈显示当前路径无法继续" : ""
        ),
        summaryPath: (1 ... summaryCount).map { index in
            GoalPathSummaryNode(
                id: "summary_\(index)",
                title: "阶段\(numerals[index - 1])",
                summary: "产生可被现实判断的结果",
                sourceStageIds: ["stage_\(index)"],
                evidenceIds: ["completion_\(index)"]
            )
        },
        positioningSeeds: [
            GoalPathPositioningSeed(
                stageId: stages[0].id,
                questionIntent: "判断用户是否已经进入起始阶段",
                evidenceDimensions: ["已有成果", "真实反馈"]
            ),
        ],
        warnings: warnings
    )
}

@main
enum GoalPathArchitectureTests {
    static func main() throws {
        for type in GoalPathType.allCases {
            let value = makeArchitecture(type: type)
            try GoalPathArchitectureParser.validate(value)
            let data = try JSONEncoder().encode(value)
            let parsed = try GoalPathArchitectureParser.parse(String(data: data, encoding: .utf8)!)
            expect(parsed.pathArchitecture.pathType == type, "preserve \(type.rawValue)")
            if type == .linear {
                let wrapped = "已按要求生成。```json\n\(String(data: data, encoding: .utf8)!)\n```"
                let relayParsed = try GoalPathArchitectureParser.parse(wrapped)
                expect(relayParsed.pathArchitecture.pathType == .linear, "extract relay-wrapped architecture JSON")
            }
        }

        try GoalPathArchitectureParser.validate(makeArchitecture(type: .linear, stageCount: 3))
        try GoalPathArchitectureParser.validate(makeArchitecture(type: .linear, stageCount: 8))

        let valid = makeArchitecture(type: .parallel)
        let badDependencyStage = GoalPathStage(
            id: "stage_1", title: "关键阶段一", summary: "目标状态发生可判断的变化",
            stateBefore: "尚未形成第一阶段成果", stateAfter: "已经形成第一阶段成果",
            goalContribution: "为最终目标提供必要基础",
            entryEvidence: [GoalPathEvidence(id: "bad_entry", text: "已有真实进入证据")],
            completionEvidence: [GoalPathEvidence(id: "bad_completion", text: "已有真实完成证据")],
            coveredSuccessEvidence: [],
            dependsOn: ["missing"], canRunInParallelWith: []
        )
        let badDependency = GoalPathArchitecture(
            goalUnderstanding: valid.goalUnderstanding, pathArchitecture: valid.pathArchitecture,
            stages: [badDependencyStage] + Array(valid.stages.dropFirst()), tracks: valid.tracks,
            loopRules: valid.loopRules, summaryPath: valid.summaryPath,
            positioningSeeds: valid.positioningSeeds, warnings: valid.warnings
        )
        expectThrows("reject dangling dependency") { try GoalPathArchitectureParser.validate(badDependency) }

        let noTracks = GoalPathArchitecture(
            goalUnderstanding: valid.goalUnderstanding, pathArchitecture: valid.pathArchitecture,
            stages: valid.stages, tracks: [], loopRules: valid.loopRules, summaryPath: valid.summaryPath,
            positioningSeeds: valid.positioningSeeds, warnings: valid.warnings
        )
        expectThrows("parallel requires tracks") { try GoalPathArchitectureParser.validate(noTracks) }

        let iterative = makeArchitecture(type: .iterative)
        let noLoop = GoalPathArchitecture(
            goalUnderstanding: iterative.goalUnderstanding, pathArchitecture: iterative.pathArchitecture,
            stages: iterative.stages, tracks: iterative.tracks,
            loopRules: GoalPathLoopRules(enabled: false, loopStartStageId: "", feedbackStageId: "", replanCondition: ""),
            summaryPath: iterative.summaryPath, positioningSeeds: iterative.positioningSeeds, warnings: []
        )
        expectThrows("iterative requires loop") { try GoalPathArchitectureParser.validate(noLoop) }

        let lowConfidence = makeArchitecture(type: .exploratory, confidence: 0.4)
        expectThrows("low confidence requires warning") { try GoalPathArchitectureParser.validate(lowConfidence) }
        try GoalPathArchitectureParser.validate(makeArchitecture(type: .exploratory, confidence: 0.4, warnings: ["用户当前资源与已有进度尚不清晰"]))

        var profile = GoalReadinessProfile.seed(goal: "建立一个可验证的目标系统", deadline: "180天")
        profile = try GoalReadinessEngine.merge(
            GoalProfilePatch(
                normalizedGoal: "完成并稳定运行目标系统",
                goalDomain: "项目",
                intendedOutcome: "完成并稳定运行目标系统",
                applicationContext: "真实用户使用目标系统",
                successEvidence: ["真实用户可以完成核心闭环"],
                source: .explicitGoal
            ),
            into: profile
        )
        try GoalPathArchitectureParser.validate(makeArchitecture(type: .linear), against: profile)

        let generic = makeArchitecture(type: .linear)
        let genericSummary = GoalPathArchitecture(
            goalUnderstanding: generic.goalUnderstanding,
            pathArchitecture: generic.pathArchitecture,
            stages: generic.stages,
            tracks: generic.tracks,
            loopRules: generic.loopRules,
            summaryPath: [
                GoalPathSummaryNode(id: "s1", title: "边界确认", summary: "明确目标范围与验收口径", sourceStageIds: ["stage_1"], evidenceIds: ["completion_1"]),
                GoalPathSummaryNode(id: "s2", title: "路径成形", summary: "确认关键阶段与先后关系", sourceStageIds: ["stage_2"], evidenceIds: ["completion_2"]),
                GoalPathSummaryNode(id: "s3", title: "最终验收", summary: "保存验收结果并关闭问题", sourceStageIds: ["stage_5"], evidenceIds: ["completion_5"]),
            ],
            positioningSeeds: generic.positioningSeeds,
            warnings: generic.warnings
        )
        expectThrows("reject generic screenshot path") { try GoalPathArchitectureParser.validate(genericSummary) }

        let legacy = LegacyGoalDecompositionAdapter.make(from: makeArchitecture(type: .hybrid))
        expect(legacy.milestones.count == 5, "adapter preserves stages")
        expect(!legacy.positionSeeds.isEmpty, "adapter preserves positioning seeds")
        let summary = LegacyGoalDecompositionAdapter.makeSummary(from: makeArchitecture(type: .hybrid))
        expect(summary.summaryPath.count == 5, "adapter preserves summary path")

        expect(GoalPathArchitectPrompt.system.contains("linear | parallel | iterative | exploratory | maintenance | hybrid"), "prompt lists path types")
        expect(GoalPathArchitectPrompt.system.contains("最少 3 个"), "prompt allows dynamic stage count")
        let userPrompt = try GoalPathArchitectPrompt.makeUserPrompt(profile: profile)
        expect(userPrompt.contains("\"真实用户使用目标系统\""), "prompt includes ready profile JSON")

        print("goal path architecture assertions passed")
    }
}
