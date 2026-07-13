//
//  RMPCoreVerificationBridge.swift
//  mylifeos
//
//  RMPCore 验证目标 → VerificationGoalAIService 展示层桥接
//

import Foundation

extension RMPCoreVerificationGoal.TierSet {
    var snapshot: RMPVerificationTierSnapshot {
        RMPVerificationTierSnapshot(
            conservative: conservative,
            standard: standard,
            aggressive: aggressive,
            goalType: goalType,
            whyReasons: whyReasons
        )
    }
}

extension RMPCoreBridge {
    static func makeVerificationAIServiceResult(
        validatedResult: String,
        output: RMPCoreVerificationGoal.Output
    ) -> VerificationGoalAIService.Result {
        let tiers = output.tiers
        return VerificationGoalAIService.Result(
            validatedResult: output.validatedResult,
            evidenceNeeded: tiers.whyReasons.first ?? "需要可观察、可量化的外部信号来证明结果方向成立",
            goalType: tiers.goalType,
            recommendedGoal: output.recommendedGoal,
            whyReasons: tiers.whyReasons,
            conservativeGoal: tiers.conservative,
            standardGoal: tiers.standard,
            aggressiveGoal: tiers.aggressive,
            accuracyPrompt: "【准确度确认】请选择：\nA. 完全正确，可以进入当前位置\nB. 基本正确，需要微调\nC. 不正确，重新设定",
            needsFollowUp: false,
            followUpQuestion: "",
            canProceed: output.canProceed
        )
    }

    static func makeVerificationAIServiceResult(
        from snapshot: RMPVerificationTierSnapshot,
        validatedResult: String
    ) -> VerificationGoalAIService.Result {
        let output = RMPCoreVerificationGoal.Output(
            validatedResult: validatedResult,
            tiers: RMPCoreVerificationGoal.TierSet(
                conservative: snapshot.conservative,
                standard: snapshot.standard,
                aggressive: snapshot.aggressive,
                goalType: snapshot.goalType,
                whyReasons: snapshot.whyReasons
            ),
            recommendedGoal: snapshot.standard,
            canProceed: !validatedResult.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        )
        return makeVerificationAIServiceResult(validatedResult: validatedResult, output: output)
    }
}
