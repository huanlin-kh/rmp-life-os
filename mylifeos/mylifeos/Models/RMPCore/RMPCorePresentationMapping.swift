//
//  RMPCorePresentationMapping.swift
//  mylifeos
//
//  RMPBlueprintSnapshot → BlueprintPresentationDTO（仅 UI 桥接，不参与流水线测试编译）
//

import Foundation

extension RMPBlueprintSnapshot {
    func toPresentationDTO() -> BlueprintPresentationDTO {
        BlueprintPresentationDTO(
            goalResult: goalResult,
            verificationGoal: verificationGoal,
            currentPosition: currentPosition,
            positionReason: positionReason,
            currentGap: currentGap,
            evidenceStages: evidenceStages,
            currentEvidenceGate: currentEvidenceGate,
            keySteps: keySteps,
            firstFlag: firstFlag,
            causalReason: causalReason,
            newEvidenceAfterDone: newEvidenceAfterDone,
            riskPrediction: riskPrediction,
            routeAdjustment: routeAdjustment,
            gateStateChange: gateStateChange
        )
    }
}
