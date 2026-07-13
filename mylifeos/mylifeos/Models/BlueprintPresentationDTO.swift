//
//  BlueprintPresentationDTO.swift
//  mylifeos
//
//  RMP 蓝图呈现契约：一个底层引擎全量输出，免费/Pro UI 只做字段裁剪。
//

import Foundation

/// 蓝图引擎 → UI 的唯一扁平契约（13 字段）。
struct BlueprintPresentationDTO: Codable, Equatable {
    var goalResult: String
    var verificationGoal: String
    var currentPosition: String
    var positionReason: String
    var currentGap: String
    var evidenceStages: [String]
    var currentEvidenceGate: String
    var keySteps: [String]
    var firstFlag: String
    var causalReason: String
    var newEvidenceAfterDone: String
    var riskPrediction: String
    var routeAdjustment: String

    /// 当前关卡完成后状态变化（Pro 模块 5；来自引擎，非第二套逻辑）。
    var gateStateChange: String = ""
}

// MARK: - Tier field slices

extension BlueprintPresentationDTO {
    /// 免费版「今日第一局」可读字段（UI 裁剪层，不做二次推理）。
    var freeTierSlice: BlueprintPresentationDTO {
        BlueprintPresentationDTO(
            goalResult: goalResult,
            verificationGoal: "",
            currentPosition: currentPosition,
            positionReason: positionReason,
            currentGap: currentGap,
            evidenceStages: [],
            currentEvidenceGate: "",
            keySteps: [],
            firstFlag: firstFlag,
            causalReason: causalReason,
            newEvidenceAfterDone: newEvidenceAfterDone,
            riskPrediction: "",
            routeAdjustment: ""
        )
    }
}

// MARK: - Mapping

extension BlueprintPresentationDTO {
    static func from(draft: TerritoryPlanningDraft) -> BlueprintPresentationDTO {
        let input = TerritoryPlanningBlueprintInputBuilder.makeInput(draft: draft)
        let plan = BlueprintPlanLocalBuilder.enrichStandards(
            in: BlueprintPlanLocalBuilder.build(input: input),
            input: input
        )
        return from(plan: plan, draft: draft)
    }

    static func from(plan: BlueprintPlanPayload, draft: TerritoryPlanningDraft?) -> BlueprintPresentationDTO {
        let preview = TerritoryPlanningBlueprintPreview.from(plan: plan, draft: draft)
        return from(preview: preview, plan: plan, draft: draft)
    }

    static func from(
        preview: TerritoryPlanningBlueprintPreview,
        plan: BlueprintPlanPayload? = nil,
        draft: TerritoryPlanningDraft? = nil
    ) -> BlueprintPresentationDTO {
        let overview = preview.overview
        let flag = preview.firstFlagDetail

        let goalResult = firstNonEmpty([
            draft?.northStarResult ?? "",
            draft?.vagueWish ?? "",
            draft?.endpoint ?? "",
            overview.northStarResult,
            plan?.territory.finalGoal ?? "",
        ])

        let verificationGoal = firstNonEmpty([
            draft?.specificGoal ?? "",
            overview.verificationGoal,
            plan?.territory.finalGoal ?? "",
        ])

        let positionReason = firstNonEmpty([
            draft?.positionAssessment?.reason ?? "",
            overview.criticalGapReason,
            preview.priorityFocus.reason,
        ])

        let currentGap = firstNonEmpty([
            overview.criticalGapName,
            preview.priorityFocus.criticalGapName,
            plan?.verificationPath?.criticalGapName ?? "",
        ])

        let evidenceStages: [String]
        if preview.stageBlueprints.isEmpty {
            evidenceStages = plan?.stages.map(\.name) ?? []
        } else {
            evidenceStages = preview.stageBlueprints.map(\.name)
        }

        let (currentGate, gateStateChange, keySteps) = resolveActiveGate(
            preview: preview,
            plan: plan
        )

        let riskPrediction = firstNonEmpty([
            preview.riskReminders.first ?? "",
            plan?.verificationPath?.currentStageRisk ?? "",
        ])

        let routeAdjustment = makeRouteAdjustment(
            preview: preview,
            plan: plan,
            draft: draft
        )

        return BlueprintPresentationDTO(
            goalResult: goalResult.ifEmpty("未设定目标"),
            verificationGoal: verificationGoal.ifEmpty(goalResult),
            currentPosition: overview.currentPosition.ifEmpty("未判断"),
            positionReason: positionReason.ifEmpty("根据你已确认的信息综合判断"),
            currentGap: currentGap.ifEmpty("待识别关键缺口"),
            evidenceStages: evidenceStages,
            currentEvidenceGate: currentGate,
            keySteps: keySteps,
            firstFlag: flag.task.ifEmpty("完成今日第一旗"),
            causalReason: flag.why.ifEmpty("推进当前最关键缺口"),
            newEvidenceAfterDone: flag.afterCompletion.ifEmpty("获得可核对的新证据"),
            riskPrediction: riskPrediction,
            routeAdjustment: routeAdjustment,
            gateStateChange: gateStateChange
        )
    }

    private static func resolveActiveGate(
        preview: TerritoryPlanningBlueprintPreview,
        plan: BlueprintPlanPayload?
    ) -> (gateName: String, stateChange: String, keySteps: [String]) {
        let focusLabel = preview.priorityFocus.stageLevelLabel.trimmingCharacters(in: .whitespacesAndNewlines)

        if let plan {
            let stageIndex = plan.stages.firstIndex(where: { $0.status == "active" })
                ?? plan.stages.firstIndex(where: { $0.status != "completed" })
                ?? 0
            if plan.stages.indices.contains(stageIndex) {
                let stage = plan.stages[stageIndex]
                let levelIndex = stage.levels.firstIndex(where: { $0.status == "active" })
                    ?? stage.levels.firstIndex(where: { $0.status != "completed" })
                    ?? 0
                if stage.levels.indices.contains(levelIndex) {
                    let level = stage.levels[levelIndex]
                    let steps = level.keyActions.map(\.title).filter { !$0.isEmpty }
                    let gateName = focusLabel.isEmpty ? level.name : focusLabel
                    let stateChange = level.passStandard.ifEmpty(level.goal)
                    return (gateName, stateChange, steps)
                }
            }
        }

        if let activeStage = preview.stageBlueprints.first(where: { stage in
            preview.stageBlueprints.first?.id == stage.id
        }), let firstLevel = activeStage.levels.first {
            let steps = firstLevel.steps
            let gateName = focusLabel.isEmpty ? firstLevel.name : focusLabel
            return (gateName, activeStage.completionMark, steps)
        }

        return (focusLabel, "", [])
    }

    private static func makeRouteAdjustment(
        preview: TerritoryPlanningBlueprintPreview,
        plan: BlueprintPlanPayload?,
        draft: TerritoryPlanningDraft?
    ) -> String {
        var parts: [String] = []
        if let condition = plan?.verificationPath?.nextStageCondition.trimmingCharacters(in: .whitespacesAndNewlines),
           !condition.isEmpty {
            parts.append("若本轮未拿到证据：先检查「\(condition)」是否成立")
        } else if !preview.overview.nextStageCondition.isEmpty {
            parts.append("若本轮未拿到证据：先检查「\(preview.overview.nextStageCondition)」")
        }

        let obstacle = plan?.territory.mainObstacle.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? draft?.biggestObstacle.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !obstacle.isEmpty {
            parts.append("若被「\(obstacle)」卡住：缩小验证范围，先做 15 分钟最小实验")
        }

        if parts.isEmpty {
            let rules = TerritoryPlanningBlueprintPreview.defaultAdjustmentRules.prefix(2)
            return "如果本轮失败：重新检查 " + rules.joined(separator: "；")
        }
        return "如果本轮失败：" + parts.joined(separator: "；")
    }

    private static func firstNonEmpty(_ values: [String]) -> String {
        values
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? ""
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }
}
