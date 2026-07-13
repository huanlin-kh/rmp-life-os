//
//  RMPCoreBlueprintBuilder.swift
//  mylifeos
//
//  委托 EvidenceBlueprintEngine，输出 RMPBlueprintSnapshot（与 rmp-core 契约对齐）
//

import Foundation

enum RMPCoreBlueprintBuilder {
    static func build(
        result: String,
        verificationGoal: String,
        positionLabel: String,
        positionReason: String,
        territoryName: String = "",
        dailyMinutes: Int = 15
    ) -> RMPBlueprintSnapshot? {
        let trimmedResult = result.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedGoal = verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedResult.isEmpty, !trimmedGoal.isEmpty else { return nil }

        let input = EvidenceBlueprintInput(
            verificationGoal: trimmedGoal,
            territory: territoryName.isEmpty ? trimmedResult : territoryName,
            currentPosition: positionLabel,
            mainObstacle: "",
            dailyTime: "每天 \(dailyMinutes) 分钟",
            dailyMinutes: dailyMinutes
        )

        let evidence = EvidenceBlueprintEngine.generate(from: input)
        guard let firstStage = evidence.stages.first,
              let firstGate = firstStage.gates.first else {
            return nil
        }

        let firstAction = firstGate.actions.first
        let evidenceStages = evidence.stages.map(\.name)
        let keySteps = evidence.stages
            .flatMap { stage in stage.gates.flatMap { gate in [gate.name] + gate.actions.map(\.title) } }
            .prefix(4)
            .map { $0 }

        let secondStageName = evidence.stages.count > 1 ? evidence.stages[1].name : "下一阶段证据"
        let firstFlag = firstAction?.title ?? firstGate.name
        let evidenceGained = firstAction?.evidenceGained ?? firstStage.evidenceGained

        return RMPBlueprintSnapshot(
            goalResult: trimmedResult,
            verificationGoal: trimmedGoal,
            currentPosition: positionLabel,
            positionReason: positionReason,
            currentGap: secondStageName,
            evidenceStages: evidenceStages,
            currentEvidenceGate: firstGate.name,
            keySteps: Array(keySteps),
            firstFlag: firstFlag,
            causalReason: "当前最缺「\(firstStage.evidenceGained)」，这一步是获得下一份证据的最小动作",
            newEvidenceAfterDone: evidenceGained,
            riskPrediction: "若跳过本步，容易在「\(firstStage.name)」阶段空转",
            routeAdjustment: "若本轮未完成，明天重复同一最小验证动作，不换方向",
            gateStateChange: firstGate.stateChange
        )
    }
}
