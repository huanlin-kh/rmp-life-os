import Foundation

enum StarterGuideRouteGenerationPolicy {
    static let decompositionWaitBudgetNanoseconds: UInt64 = 2_200_000_000
    static let aiWaitBudgetNanoseconds: UInt64 = 2_200_000_000
    static let goalUnderstandingBudgetNanoseconds: UInt64 = 2_700_000_000

    static func resolveDecomposition(
        goal: String,
        aiOperation: @escaping @Sendable () async throws -> GoalDecomposition
    ) async throws -> GoalDecomposition {
        await withTaskGroup(of: GoalDecomposition?.self) { group in
            group.addTask {
                try? await aiOperation()
            }
            group.addTask {
                do {
                    try await Task.sleep(nanoseconds: decompositionWaitBudgetNanoseconds)
                    return nil
                } catch {
                    return nil
                }
            }

            let result = await group.next() ?? nil
            group.cancelAll()
            return result ?? fallbackDecomposition(goal: goal)
        }
    }

    static func fallbackDecomposition(goal: String) -> GoalDecomposition {
        let normalizedGoal = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        let target = normalizedGoal.isEmpty ? "当前目标" : normalizedGoal

        return GoalDecomposition(
            goalDomain: "用户当前目标",
            goalType: "可验证成果型目标",
            capabilityTree: [
                GoalCapabilityNode(
                    id: "scope",
                    title: "明确目标边界",
                    description: "明确\(target)的完成范围与验收口径。",
                    dependsOn: nil
                ),
                GoalCapabilityNode(
                    id: "build",
                    title: "形成核心成果",
                    description: "围绕目标持续产出能够被检查的核心成果。",
                    dependsOn: "scope"
                ),
                GoalCapabilityNode(
                    id: "verify",
                    title: "验证并稳定达成",
                    description: "用真实证据验收结果，并完成必要修正。",
                    dependsOn: "build"
                ),
            ],
            milestones: [
                GoalMilestone(
                    id: "scope",
                    title: "明确\(target)的完成标准",
                    completionCriteria: "目标范围、截止条件和验收方式均已明确。",
                    evidence: ["形成一份可检查的目标与验收标准记录"]
                ),
                GoalMilestone(
                    id: "path",
                    title: "建立目标达成路径",
                    completionCriteria: "关键阶段、先后依赖与所需资源已经确认。",
                    evidence: ["形成包含关键阶段与依赖关系的路径清单"]
                ),
                GoalMilestone(
                    id: "first-result",
                    title: "产出首个可验证成果",
                    completionCriteria: "已有一个能够被实际检查的阶段成果。",
                    evidence: ["保留首个成果及其检查记录"]
                ),
                GoalMilestone(
                    id: "core-result",
                    title: "完成核心目标成果",
                    completionCriteria: "核心交付物达到预先定义的完成标准。",
                    evidence: ["核心交付物通过完成标准核对"]
                ),
                GoalMilestone(
                    id: "acceptance",
                    title: "验收并稳定达成目标",
                    completionCriteria: "最终结果完成验收，遗留问题已经关闭。",
                    evidence: ["保存最终验收结果与问题关闭记录"]
                ),
            ],
            positionSeeds: [
                "目前距离\(target)的完成标准还缺少什么？",
                "最先需要验证的关键成果是什么？",
            ]
        )
    }

    static func fallbackLevels(
        from decomposition: GoalDecomposition
    ) -> [ExpeditionGeneratedLevel] {
        decomposition.milestones.enumerated().map { index, milestone in
            let evidence = milestone.evidence.joined(separator: "；")
            return ExpeditionGeneratedLevel(
                order: index + 1,
                title: milestone.title,
                detail: "完成标准：\(milestone.completionCriteria)｜完成证据：\(evidence)",
                estimatedMinutes: 15
            )
        }
    }
}
