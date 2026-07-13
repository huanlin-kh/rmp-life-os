//
//  TerritoryPlanningPositionAnalysisAIService.swift
//  mylifeos
//
//  判断当前位置：根据已完成证据判断阶段，不问用户「觉得自己在哪」。
//

import Foundation

enum TerritoryPlanningPositionAnalysisAIService {
    struct EvidencePositionJudgment: Equatable {
        let evidencePhase: String
        let evidencePhaseNote: String
        let stageId: Int
        let stageTitle: String
        let summary: String

        var displayLabel: String {
            let phase = evidencePhase.trimmingCharacters(in: .whitespacesAndNewlines)
            let note = evidencePhaseNote.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !phase.isEmpty else { return "" }
            return note.isEmpty ? phase : "\(phase)，\(note)"
        }
    }

    struct AnalysisTurn: Equatable {
        let reply: String
        let recommendedStageId: Int?
        let recommendedStageTitle: String?
        let evidencePhase: String?
        let evidencePhaseNote: String?
        let canConfirm: Bool
    }

    enum AnalysisAIError: LocalizedError {
        case missingInput
        case missingAPIKey
        case emptyResponse

        var errorDescription: String? {
            switch self {
            case .missingInput:
                return "先说说你已经完成了什么证据，我再帮你判断。"
            case .missingAPIKey:
                return "未配置南坡万中转站 API Key。"
            case .emptyResponse:
                return "AI 没有返回可用分析。"
            }
        }
    }

    static func openingMessage(
        specificGoal: String,
        endpoint: String,
        stages: [TerritoryPlanningPersonalizedStage]
    ) -> String {
        let goal = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("你的验证目标")
        let finish = endpoint.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("你的完成证明")
        let stageHints = stages.prefix(5).map { stage in
            "阶段\(stage.id)：\(stage.shortName)（\(stage.subtitle)）"
        }.joined(separator: "\n")

        return """
        验证目标：「\(goal)」
        完成证明：「\(finish)」

        我不问你觉得在哪，只看你**已经完成**了什么事实证据（不是计划、不是愿望）。

        请直接说已完成事实，例如：
        - 已有产品 / 已有体验用户 / 是否有人付过钱
        - 已有项目作品 / 是否已投递或面试
        - 已有体重记录 / 是否已形成稳定训练习惯

        证据足够后，我会自动判断当前位置，并说明：
        1. 你在哪个阶段
        2. 为什么在这个阶段
        3. 距离下一阶段还差什么
        4. 下一步该做什么

        当前目标的阶段地图：
        \(stageHints.isEmpty ? "（阶段生成中）" : stageHints)
        """
    }

    /// 根据已有信息做本地证据推断（兼容旧调用；优先读取 Position Engine 结果）。
    static func inferFromContext(
        specificGoal: String,
        endpoint: String,
        quickDirection: QuickDirectionRecord?,
        stages: [TerritoryPlanningPersonalizedStage],
        stageMap: PositionStageMap? = nil,
        existingEvidence: [PositionEvidence] = []
    ) -> EvidencePositionJudgment? {
        let goal = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else { return nil }

        let map = stageMap ?? PositionStageGenerator.localStageMap(
            input: .init(
                verificationGoal: goal,
                completionProof: endpoint,
                northStar: "",
                mainLine: "",
                territoryName: ""
            )
        )

        let evidence = PositionEvidenceCollector.collect(
            from: .init(
                verificationGoal: goal,
                completionProof: endpoint,
                quickDirection: quickDirection,
                chatMessages: [],
                userStatements: [],
                existingEvidence: existingEvidence
            )
        )

        let assessment = PositionAssessmentEngine.assess(
            input: .init(stageMap: map, evidence: evidence)
        )

        guard assessment.status == .located || assessment.status == .goalCompleted else {
            return nil
        }

        let order = assessment.currentStageOrder ?? 1
        let title = assessment.currentStageName ?? stages.first(where: { $0.id == order })?.shortName ?? "阶段\(order)"
        let satisfiedFacts = assessment.satisfiedEvidence.compactMap { match in
            evidence.first(where: { $0.id == match.evidenceID })?.fact
        }
        let phase = satisfiedFacts.first ?? title
        let note = assessment.nextStageGap?.gaps.first ?? "接近下一阶段"

        return EvidencePositionJudgment(
            evidencePhase: phase,
            evidencePhaseNote: note,
            stageId: order,
            stageTitle: title,
            summary: assessment.reason ?? PositionEngine.displaySummary(for: assessment, evidence: evidence)
        )
    }

    static func analyzeTurn(
        territoryName: String,
        specificGoal: String,
        endpoint: String,
        stages: [TerritoryPlanningPersonalizedStage],
        history: [ExpeditionChatMessage],
        userMessage: String,
        stageMap: PositionStageMap? = nil,
        existingEvidence: [PositionEvidence] = []
    ) async throws -> AnalysisTurn {
        let goal = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let finish = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { throw AnalysisAIError.missingInput }

        let map = stageMap ?? PositionStageGenerator.localStageMap(
            input: .init(
                verificationGoal: goal.ifEmpty(finish),
                completionProof: finish,
                northStar: "",
                mainLine: "",
                territoryName: territoryName
            )
        )

        var statements = history
            .filter { $0.role == "user" }
            .map(\.content)
        statements.append(message)

        let evidence = PositionEvidenceCollector.collect(
            from: .init(
                verificationGoal: goal.ifEmpty(finish),
                completionProof: finish,
                quickDirection: nil,
                chatMessages: history + [ExpeditionChatMessage(role: "user", content: message)],
                userStatements: statements,
                existingEvidence: existingEvidence
            )
        )

        let assessment = PositionAssessmentEngine.assess(
            input: .init(stageMap: map, evidence: evidence)
        )

        switch assessment.status {
        case .located, .goalCompleted:
            let gateFailures = PositionStageMapValidator.passesOutputGate(
                assessment,
                stageMap: map,
                evidence: evidence
            )
            if gateFailures.isEmpty {
                return turn(from: assessment, evidence: evidence, stages: stages)
            }
            return needsMoreEvidenceTurn(assessment: assessment, stageMap: map, evidence: evidence)

        case .needsMoreEvidence:
            return needsMoreEvidenceTurn(assessment: assessment, stageMap: map, evidence: evidence)

        case .invalidStageMap:
            return AnalysisTurn(
                reply: "当前目标的阶段地图无效，请稍后重试。",
                recommendedStageId: nil,
                recommendedStageTitle: nil,
                evidencePhase: nil,
                evidencePhaseNote: nil,
                canConfirm: false
            )
        }
    }

    private static func turn(
        from assessment: PositionAssessment,
        evidence: [PositionEvidence],
        stages: [TerritoryPlanningPersonalizedStage]
    ) -> AnalysisTurn {
        let order = assessment.currentStageOrder ?? 1
        let title = assessment.currentStageName
            ?? stages.first(where: { $0.id == order })?.shortName
            ?? "阶段\(order)"
        let satisfiedFacts = assessment.satisfiedEvidence.compactMap { match in
            evidence.first(where: { $0.id == match.evidenceID })?.fact
        }
        let phase = satisfiedFacts.first ?? title
        let note = assessment.nextStageGap?.gaps.first ?? ""
        let reply = PositionEngine.displaySummary(for: assessment, evidence: evidence)

        return AnalysisTurn(
            reply: reply,
            recommendedStageId: order,
            recommendedStageTitle: title,
            evidencePhase: phase,
            evidencePhaseNote: note,
            canConfirm: true
        )
    }

    private static func needsMoreEvidenceTurn(
        assessment: PositionAssessment,
        stageMap: PositionStageMap,
        evidence: [PositionEvidence]
    ) -> AnalysisTurn {
        let question = assessment.followUpQuestion
            ?? PositionEvidenceCollector.followUpQuestion(stageMap: stageMap, evidence: evidence)
        let partial = assessment.reason ?? "现有证据还不足以可靠判断当前位置。"
        return AnalysisTurn(
            reply: "\(partial)\n\n\(question)",
            recommendedStageId: nil,
            recommendedStageTitle: nil,
            evidencePhase: nil,
            evidencePhaseNote: nil,
            canConfirm: false
        )
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }
}
