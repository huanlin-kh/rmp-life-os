//
//  RMPCorePlanningStages.swift
//  mylifeos
//
//  将 RMP 蓝图证据阶段转为领地规划 UI 阶段列表
//

import Foundation

enum RMPCorePlanningStages {
    static func personalizedStages(from blueprint: RMPBlueprintSnapshot) -> [TerritoryPlanningPersonalizedStage] {
        let stages = blueprint.evidenceStages
        guard !stages.isEmpty else { return [] }

        let keySteps = blueprint.keySteps
        return stages.enumerated().map { index, name in
            let order = index + 1
            let activityText = index == 0 ? blueprint.firstFlag : keySteps.first ?? name
            return TerritoryPlanningPersonalizedStage(
                id: order,
                phaseLabel: "阶段\(order) \(name)",
                cardTitle: "阶段\(order)：\(name)",
                subtitle: index == 0 ? blueprint.newEvidenceAfterDone : "证据路径阶段",
                goals: [name],
                activities: activityText.isEmpty
                    ? []
                    : [TerritoryPlanningActivitySuggestion(icon: "flag.fill", text: activityText)]
            )
        }
    }
}
