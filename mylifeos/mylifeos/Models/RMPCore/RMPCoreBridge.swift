//
//  RMPCoreBridge.swift
//  mylifeos
//
//  TerritoryPlanningDraft ↔ RMPState 桥接
//

import Foundation

enum RMPCoreBridge {
    typealias PipelineResult = RMPCorePipeline.Result

    static func runStandardPipeline(
        resultText: String,
        resultId: String? = nil
    ) -> PipelineResult {
        RMPCorePipeline.runStandard(resultText: resultText, resultId: resultId)
    }

    /// 结果澄清完成后：本地流水线预填草稿（验证目标/位置/蓝图/行动）
    static func hydrateAfterResultClarification(
        resultText: String,
        into draft: inout TerritoryPlanningDraft
    ) {
        let trimmed = resultText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let standard = ResultClarificationResultLibraryV1.matchStandardResult(trimmed)
        let resolvedText = standard?.text ?? trimmed
        let pipeline = runStandardPipeline(resultText: resolvedText, resultId: standard?.id)
        apply(pipeline.state, to: &draft)
        draft.rmpBlueprint = pipeline.state.blueprint
        draft.rmpAction = pipeline.state.action
        storeVerificationTiers(resultText: resolvedText, resultId: standard?.id, into: &draft)
        syncPlanningStagesFromBlueprint(draft.rmpBlueprint, into: &draft)
    }

    /// 用户确认验证目标后：用选定验证目标刷新位置/蓝图/行动
    static func refreshAfterVerificationConfirmed(
        verificationGoal: String,
        into draft: inout TerritoryPlanningDraft
    ) {
        let northStar = draft.northStarResult.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !northStar.isEmpty else { return }

        let standard = ResultClarificationResultLibraryV1.matchStandardResult(northStar)
        let resolvedText = standard?.text ?? northStar
        let territory = draft.territoryName.trimmingCharacters(in: .whitespacesAndNewlines)

        let pipeline = RMPCorePipeline.runAfterVerificationConfirmed(
            resultText: resolvedText,
            verificationGoal: verificationGoal,
            resultId: standard?.id,
            territoryName: territory
        )
        apply(pipeline.state, to: &draft)
        draft.rmpBlueprint = pipeline.state.blueprint
        draft.rmpAction = pipeline.state.action
        syncPlanningStagesFromBlueprint(draft.rmpBlueprint, into: &draft)
    }

    private static func storeVerificationTiers(
        resultText: String,
        resultId: String?,
        into draft: inout TerritoryPlanningDraft
    ) {
        let output = RMPCoreVerificationGoal.resolve(result: resultText, resultId: resultId)
        draft.rmpVerificationTiers = output.tiers.snapshot
        draft.aiSpecificGoalSuggestions = [
            output.tiers.conservative,
            output.tiers.standard,
            output.tiers.aggressive,
        ]
        draft.aiPrimaryGoalRecommendation = output.recommendedGoal
        draft.aiRecommendedGoalReason = output.tiers.whyReasons.joined(separator: "；")
    }

    private static func syncPlanningStagesFromBlueprint(
        _ blueprint: RMPBlueprintSnapshot?,
        into draft: inout TerritoryPlanningDraft
    ) {
        guard let blueprint else { return }
        let stages = RMPCorePlanningStages.personalizedStages(from: blueprint)
        guard !stages.isEmpty else { return }
        draft.aiPlanningStages = stages
    }

    /// 将 RMPState 写回领地规划草稿（只更新契约字段，不触发 AI）
    static func apply(_ state: RMPState, to draft: inout TerritoryPlanningDraft) {
        if let result = state.result?.trimmingCharacters(in: .whitespacesAndNewlines), !result.isEmpty {
            draft.northStarResult = result
            if draft.endpoint.isEmpty {
                draft.endpoint = result
            }
        }

        if let verification = state.verificationGoal?.trimmingCharacters(in: .whitespacesAndNewlines),
           !verification.isEmpty {
            draft.specificGoal = verification
            draft.aiPrimaryGoalRecommendation = verification
        }

        if let position = state.currentPosition {
            draft.planningStageId = position.stageIndex
            draft.planningStageTitle = position.label
            draft.evidencePhaseLabel = position.label
            draft.positionEvidenceSummary = position.reason ?? ""
            draft.currentProgress = position.label
        }

        if let blueprint = state.blueprint {
            draft.planningPath = blueprint.evidenceStages.joined(separator: " → ")
            draft.rmpBlueprint = blueprint
            if let firstStage = blueprint.evidenceStages.first {
                draft.planningStageTitle = firstStage
            }
        }

        if let action = state.action {
            draft.rmpAction = action
        }
    }

    /// 优先使用 RMP 流水线快照生成今日第一局展示契约
    static func presentationForTodayFirstGame(from draft: TerritoryPlanningDraft) -> BlueprintPresentationDTO? {
        draft.rmpBlueprint?.toPresentationDTO()
    }

    /// 从草稿还原可读 state（不完整流水线，仅快照）
    static func snapshot(from draft: TerritoryPlanningDraft) -> RMPState {
        var state = RMPState.empty
        let result = draft.northStarResult.trimmingCharacters(in: .whitespacesAndNewlines)
        if !result.isEmpty {
            let standard = ResultClarificationResultLibraryV1.matchStandardResult(result)
            state.result = result
            state.resultId = standard?.id
            state.domain = standard?.domain.rmpDomainId
            state.currentStage = .resultClarification
        }

        let verification = draft.specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !verification.isEmpty {
            state.verificationGoal = verification
            state.currentStage = .verificationGoal
        }

        let stageTitle = draft.planningStageTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !stageTitle.isEmpty {
            state.currentPosition = RMPPositionSnapshot(
                stageIndex: draft.planningStageId,
                label: stageTitle,
                reason: draft.positionEvidenceSummary.nilIfEmpty
            )
            state.currentStage = .position
        }

        state.blueprint = draft.rmpBlueprint
        state.action = draft.rmpAction

        return state
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
