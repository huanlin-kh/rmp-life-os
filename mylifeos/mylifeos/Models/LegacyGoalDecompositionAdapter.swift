import Foundation

enum LegacyGoalDecompositionAdapter {
    static func make(from architecture: GoalPathArchitecture) -> GoalDecomposition {
        GoalDecomposition(
            goalDomain: architecture.goalUnderstanding.normalizedGoal,
            goalType: architecture.pathArchitecture.pathType.rawValue,
            capabilityTree: architecture.stages.map { stage in
                GoalCapabilityNode(
                    id: stage.id,
                    title: stage.title,
                    description: stage.summary,
                    dependsOn: stage.dependsOn.first
                )
            },
            milestones: architecture.stages.map { stage in
                GoalMilestone(
                    id: stage.id,
                    title: stage.title,
                    completionCriteria: stage.summary,
                    evidence: stage.completionEvidence.map(\.text)
                )
            },
            positionSeeds: architecture.positioningSeeds.map { seed in
                "\(seed.questionIntent)（关注：\(seed.evidenceDimensions.joined(separator: "、"))）"
            }
        )
    }

    static func makeSummary(from architecture: GoalPathArchitecture) -> SummaryGrowthPath {
        SummaryGrowthPath(
            summaryPath: architecture.summaryPath.map {
                SummaryGrowthPathNode(title: $0.title, description: $0.summary)
            }
        )
    }
}
