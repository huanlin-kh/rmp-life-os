//
//  PositionEngine.swift
//  mylifeos
//
//  RMP 当前位置引擎 V1 · 编排入口
//

import Foundation

enum PositionEngine {
    struct Context: Equatable {
        let verificationGoal: String
        let completionProof: String
        let northStar: String
        let mainLine: String
        let territoryName: String
        let quickDirection: QuickDirectionRecord?
        let chatMessages: [ExpeditionChatMessage]
        let userEvidenceStatements: [String]
    }

    struct Result: Equatable {
        let stageMap: PositionStageMap?
        let evidence: [PositionEvidence]
        let assessment: PositionAssessment?
        let gateFailures: [String]

        var canPresent: Bool {
            gateFailures.isEmpty && assessment != nil
        }

        var needsMoreEvidence: Bool {
            assessment?.status == .needsMoreEvidence
        }
    }

    static func run(context: Context, draft: TerritoryPlanningDraft) async -> Result {
        let goal = context.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else {
            return Result(stageMap: nil, evidence: [], assessment: nil, gateFailures: ["缺少验证目标"])
        }

        let stageMap = await ensureStageMap(context: context, draft: draft)
        guard let stageMap else {
            return Result(
                stageMap: nil,
                evidence: [],
                assessment: invalidStageMapAssessment(goal: goal),
                gateFailures: ["invalidStageMap"]
            )
        }

        let evidence = PositionEvidenceCollector.collect(
            from: .init(
                verificationGoal: goal,
                completionProof: context.completionProof,
                quickDirection: context.quickDirection,
                chatMessages: context.chatMessages,
                userStatements: context.userEvidenceStatements,
                existingEvidence: draft.positionEvidence
            )
        )

        let assessment = PositionAssessmentEngine.assess(
            input: .init(stageMap: stageMap, evidence: evidence)
        )

        let gateFailures = PositionStageMapValidator.passesOutputGate(
            assessment,
            stageMap: stageMap,
            evidence: evidence
        )

        return Result(
            stageMap: stageMap,
            evidence: evidence,
            assessment: assessment,
            gateFailures: gateFailures
        )
    }

    static func reassess(
        stageMap: PositionStageMap,
        evidence: [PositionEvidence]
    ) -> Result {
        let assessment = PositionAssessmentEngine.assess(
            input: .init(stageMap: stageMap, evidence: evidence)
        )
        let gateFailures = PositionStageMapValidator.passesOutputGate(
            assessment,
            stageMap: stageMap,
            evidence: evidence
        )
        return Result(
            stageMap: stageMap,
            evidence: evidence,
            assessment: assessment,
            gateFailures: gateFailures
        )
    }

    static func apply(to draft: inout TerritoryPlanningDraft, result: Result) {
        draft.positionStageMap = result.stageMap
        draft.positionEvidence = result.evidence
        draft.positionAssessment = result.assessment

        guard let assessment = result.assessment, result.canPresent else { return }

        if let stageMap = result.stageMap {
            draft.aiPlanningStages = stageMap.toPersonalizedStages()
            draft.aiPlanningStagesEndpointKey = stageMap.goalFingerprint
            draft.aiPathSuggestions = stageMap.stages.map { "\($0.name)：\($0.objective)" }
            draft.aiPrimaryPathRecommendation = stageMap.stages.map(\.name).joined(separator: " → ")
            if draft.planningPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                draft.planningPath = draft.aiPrimaryPathRecommendation
            }
        }

        if let order = assessment.currentStageOrder {
            draft.planningStageId = order
        }
        draft.planningStageTitle = assessment.currentStageName ?? draft.planningStageTitle

        let satisfiedFacts = assessment.satisfiedEvidence.compactMap { match in
            result.evidence.first(where: { $0.id == match.evidenceID })?.fact
        }
        draft.evidencePhaseLabel = satisfiedFacts.prefix(2).joined(separator: "；")
        draft.positionEvidenceSummary = assessment.reason ?? draft.positionEvidenceSummary
        draft.currentProgress = assessment.currentStageName ?? draft.currentProgress
    }

    static func displaySummary(for assessment: PositionAssessment, evidence: [PositionEvidence]) -> String {
        var lines: [String] = []
        if let name = assessment.currentStageName, let order = assessment.currentStageOrder {
            lines.append("当前：阶段\(order) · \(name)")
        }
        if let reason = assessment.reason, !reason.isEmpty {
            lines.append("原因：\(reason)")
        }
        if let gap = assessment.nextStageGap, !gap.gaps.isEmpty {
            lines.append("距离下一阶段：\(gap.gaps.joined(separator: "、"))")
        }
        if let action = assessment.nextAction {
            lines.append("建议行动：\(action.action)")
        }
        if lines.isEmpty, assessment.status == .needsMoreEvidence,
           let question = assessment.followUpQuestion {
            lines.append("暂时无法可靠定位。")
            lines.append(question)
        }
        return lines.joined(separator: "\n")
    }

    private static func ensureStageMap(
        context: Context,
        draft: TerritoryPlanningDraft
    ) async -> PositionStageMap? {
        let goal = context.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let proof = context.completionProof.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existing = draft.positionStageMap,
           !existing.isStale(comparedTo: goal, completionProof: proof),
           PositionStageMapValidator.validate(existing).isEmpty {
            return existing
        }

        let input = PositionStageGenerator.Input(
            verificationGoal: goal,
            completionProof: proof,
            northStar: context.northStar,
            mainLine: context.mainLine,
            territoryName: context.territoryName
        )

        if let generated = await PositionStageGenerator.generate(input: input) {
            return generated
        }

        let local = PositionStageGenerator.localStageMap(input: input)
        if PositionStageMapValidator.validate(local).isEmpty {
            return local
        }
        return nil
    }

    private static func invalidStageMapAssessment(goal: String) -> PositionAssessment {
        PositionAssessment(
            stageMapID: UUID(),
            stageMapVersion: 0,
            status: .invalidStageMap,
            currentStageID: nil,
            currentStageOrder: nil,
            currentStageName: nil,
            satisfiedEvidence: [],
            unmetCriteria: [],
            reason: "无法为验证目标「\(goal)」生成有效阶段图。",
            nextStageGap: nil,
            nextAction: nil,
            confidence: 0,
            followUpQuestion: nil
        )
    }
}
