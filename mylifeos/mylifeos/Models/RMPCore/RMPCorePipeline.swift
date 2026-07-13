//
//  RMPCorePipeline.swift
//  mylifeos
//
//  标准流水线 — 与 rmp-core/orchestrator/pipeline.ts 对齐（无 TerritoryPlanningDraft 依赖）
//

import Foundation

enum RMPCorePipeline {
    struct Result: Equatable {
        let state: RMPState
        let completedModules: [String]
    }

    static func runStandard(resultText: String, resultId: String? = nil) -> Result {
        var state = RMPState.empty
        var modules: [String] = []

        let trimmed = resultText.trimmingCharacters(in: .whitespacesAndNewlines)
        let standard = ResultClarificationResultLibraryV1.matchStandardResult(trimmed)
        let resolvedId = resultId ?? standard?.id
        let resolvedDomain = standard?.domain.rmpDomainId

        state = state.applying(
            patch: RMPStatePatch(
                domain: resolvedDomain,
                rawInput: trimmed,
                result: trimmed,
                resultId: resolvedId,
                currentStage: .resultClarification
            )
        )
        modules.append("result-clarification")

        let verification = RMPCoreVerificationGoal.resolve(result: trimmed, resultId: resolvedId)
        state = state.applying(
            patch: RMPStatePatch(
                verificationGoal: verification.recommendedGoal,
                currentStage: .verificationGoal
            )
        )
        modules.append("verification-goal")

        guard let position = RMPCorePositionEngine.assess(
            verificationGoal: verification.recommendedGoal,
            result: trimmed
        ) else {
            return Result(state: state, completedModules: modules)
        }

        let positionSnapshot = RMPPositionSnapshot(
            stageIndex: position.stageIndex,
            label: position.label,
            reason: position.reason
        )
        state = state.applying(
            patch: RMPStatePatch(
                currentStage: .position,
                currentPosition: positionSnapshot
            )
        )
        modules.append("position-engine")

        guard let blueprint = RMPCoreBlueprintBuilder.build(
            result: trimmed,
            verificationGoal: verification.recommendedGoal,
            positionLabel: position.label,
            positionReason: position.reason
        ) else {
            return Result(state: state, completedModules: modules)
        }

        state = state.applying(
            patch: RMPStatePatch(
                currentStage: .blueprint,
                blueprint: blueprint
            )
        )
        modules.append("blueprint-engine")

        guard let action = RMPCoreActionEngine.build(
            firstFlag: blueprint.firstFlag,
            causalReason: blueprint.causalReason,
            newEvidenceAfterDone: blueprint.newEvidenceAfterDone
        ) else {
            return Result(state: state, completedModules: modules)
        }

        state = state.applying(
            patch: RMPStatePatch(
                currentStage: .action,
                action: action
            )
        )
        modules.append("action-engine")

        return Result(state: state, completedModules: modules)
    }

    /// 结果 + 用户确认的验证目标 → 位置/蓝图/行动（跳过本地验证目标模板）
    static func runAfterVerificationConfirmed(
        resultText: String,
        verificationGoal: String,
        resultId: String? = nil,
        territoryName: String = ""
    ) -> Result {
        var state = RMPState.empty
        var modules: [String] = []

        let trimmed = resultText.trimmingCharacters(in: .whitespacesAndNewlines)
        let verification = verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !verification.isEmpty else {
            return Result(state: state, completedModules: modules)
        }

        let standard = ResultClarificationResultLibraryV1.matchStandardResult(trimmed)
        let resolvedId = resultId ?? standard?.id

        state = state.applying(
            patch: RMPStatePatch(
                domain: standard?.domain.rmpDomainId,
                rawInput: trimmed,
                result: trimmed,
                resultId: resolvedId,
                verificationGoal: verification,
                currentStage: .verificationGoal
            )
        )
        modules.append("result-clarification")
        modules.append("verification-goal")

        guard let position = RMPCorePositionEngine.assess(
            verificationGoal: verification,
            result: trimmed
        ) else {
            return Result(state: state, completedModules: modules)
        }

        let positionSnapshot = RMPPositionSnapshot(
            stageIndex: position.stageIndex,
            label: position.label,
            reason: position.reason
        )
        state = state.applying(
            patch: RMPStatePatch(
                currentStage: .position,
                currentPosition: positionSnapshot
            )
        )
        modules.append("position-engine")

        guard let blueprint = RMPCoreBlueprintBuilder.build(
            result: trimmed,
            verificationGoal: verification,
            positionLabel: position.label,
            positionReason: position.reason,
            territoryName: territoryName
        ) else {
            return Result(state: state, completedModules: modules)
        }

        state = state.applying(
            patch: RMPStatePatch(
                currentStage: .blueprint,
                blueprint: blueprint
            )
        )
        modules.append("blueprint-engine")

        guard let action = RMPCoreActionEngine.build(
            firstFlag: blueprint.firstFlag,
            causalReason: blueprint.causalReason,
            newEvidenceAfterDone: blueprint.newEvidenceAfterDone
        ) else {
            return Result(state: state, completedModules: modules)
        }

        state = state.applying(
            patch: RMPStatePatch(
                currentStage: .action,
                action: action
            )
        )
        modules.append("action-engine")

        return Result(state: state, completedModules: modules)
    }
}
