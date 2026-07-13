//
//  TerritoryPlanningBlueprintInputBuilder.swift
//  mylifeos
//
//  汇总领地规划流已收集的信息，交给蓝图 AI 生成「领地-阶段-关卡-关键动作」。
//

import Foundation

enum TerritoryPlanningBlueprintInputBuilder {
    static func makeInput(
        draft: TerritoryPlanningDraft,
        chatMessages: [ExpeditionChatMessage] = [],
        priorConversation: [String] = [],
        endpointSuggestions: [String] = []
    ) -> BlueprintPlanInput {
        let currentPosition = sanitizePlanningPosition(
            firstNonEmpty([
                draft.planningStageTitle,
                draft.currentProgress
            ])
        )
        let obstacle = resolvedObstacleText(draft: draft)
        let dailyTime = firstNonEmpty([
            draft.dailyTime,
            draft.customDailyTime,
            TerritoryPlanningResourceChoice.resolvedLabel(
                optionId: draft.timeResourceOptionId,
                customNote: draft.customDailyTime,
                catalog: TerritoryPlanningActionResources.dailyTimeCatalog
            )
        ])
        let resourceLines = draft.actionResources.contextLines(
            dailyTimeOptionId: draft.timeResourceOptionId,
            dailyTime: draft.dailyTime,
            customDailyTime: draft.customDailyTime
        )

        let stageSummaries = draft.aiPlanningStages.map { stage in
            "\(stage.shortName)：\(stage.subtitle)"
        }

        var contextBlocks = TerritoryPlanningContextBuilder.contextLines(
            draft: draft,
            chatMessages: chatMessages,
            endpointSuggestions: endpointSuggestions,
            upToStep: 7
        )
        contextBlocks.append(contentsOf: [
            compactLine("过往放弃/失败经验", draft.pastFailure),
            compactLine("时间资源选项", draft.timeResourceOptionId),
            compactList("落地资源明细", resourceLines),
            compactList("AI 分解路线阶段", stageSummaries),
            compactList("前置 AI 问答/用户补充", priorConversation),
            compactLine("AI 推荐障碍", draft.aiObstacleReason),
            compactLine("AI 推荐落地资源", draft.aiActionResourcesSummary),
        ])
        if let quick = draft.quickDirection {
            contextBlocks.append(contentsOf: quickDirectionContextBlocks(quick))
        }
        if let diagnosis = draft.deepDiagnosis, diagnosis.deepDiagnosisEnabled {
            contextBlocks.append(contentsOf: deepDiagnosisContextBlocks(diagnosis))
        }
        if let deepClarify = draft.resultClarificationDeep {
            contextBlocks.append(contentsOf: resultClarificationDeepContextBlocks(deepClarify))
        }
        contextBlocks = contextBlocks.filter { !$0.isEmpty }

        return BlueprintPlanInput(
            territory: draft.territoryName,
            finalGoal: draft.endpoint,
            currentPosition: currentPosition,
            mainObstacle: obstacle,
            dailyTime: dailyTime,
            actionPreference: contextBlocks.joined(separator: "\n")
        )
    }

    private static func firstNonEmpty(_ values: [String]) -> String {
        values
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? ""
    }

    private static func joinedNonEmpty(_ values: [String], separator: String) -> String {
        values
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: separator)
    }

    private static func compactLine(_ label: String, _ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        return "\(label)：\(trimmed)"
    }

    private static func compactList(_ label: String, _ values: [String]) -> String {
        let cleaned = values
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !cleaned.isEmpty else { return "" }
        return "\(label)：\(cleaned.joined(separator: " / "))"
    }

    private static func sanitizePlanningPosition(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return "" }

        if let dot = text.firstIndex(of: "·") {
            let head = String(text[..<dot]).trimmingCharacters(in: .whitespacesAndNewlines)
            if head.hasPrefix("阶段") { text = head }
        }
        text = text.replacingOccurrences(
            of: "^阶段\\s*\\d+\\s*[:：]\\s*",
            with: "",
            options: .regularExpression
        )
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func quickDirectionContextBlocks(_ record: QuickDirectionRecord) -> [String] {
        var blocks = [
            compactLine("目标聚焦·想达到的结果", record.currentState),
            compactLine("目标聚焦·最想解决的问题", record.goalWish),
            compactLine("目标聚焦·当前资源", record.strongestResource),
            compactLine("目标聚焦·路径障碍", record.biggestObstacle),
            compactLine("目标聚焦·具体目标", record.recommendedDirection),
            compactList("目标聚焦·为什么是它", record.recommendedReasons),
            compactLine("目标聚焦·90天验证标准（终点参考）", record.ninetyDayGoal),
            compactLine("目标聚焦·第一旗", record.firstFlag)
        ]
        if !record.deprioritizedGoals.isEmpty {
            blocks.append(compactList("目标聚焦·暂不优先", record.deprioritizedGoals))
        }
        return blocks
    }

    private static func deepDiagnosisContextBlocks(_ record: DeepDiagnosisRecord) -> [String] {
        [
            compactLine("深度定向·核心渴望", record.coreDesire),
            compactLine("深度定向·现实画像", record.currentSituation),
            compactList("深度定向·已有资源", record.resources),
            compactList("深度定向·最强能力", record.skills),
            compactList("深度定向·已有优势", record.advantages),
            compactLine("深度定向·风险承受", record.riskProfile),
            compactList("深度定向·风险点", record.riskPoints),
            compactLine("深度定向·考虑过的方向", record.candidateDirections),
            compactLine("深度定向·推荐方向", record.recommendedDirection),
            compactList("深度定向·推荐理由", record.recommendedReasons),
            compactLine("深度定向·不建议方向", record.notRecommendedDirections),
            compactLine("深度定向·90天试验目标", record.ninetyDayGoal),
            compactLine("深度定向·今日第一旗", record.firstFlag)
        ]
    }

    private static func resultClarificationDeepContextBlocks(_ record: ResultClarificationDeepRecord) -> [String] {
        [
            compactLine("结果澄清·表层目标", record.surfaceGoal),
            compactLine("结果澄清·深层动机", record.deepMotivation),
            compactLine("结果澄清·真正想实现的结果", record.trueResult),
            compactList("结果澄清·判断依据", record.judgmentBasis),
            compactLine("结果澄清·置信度", record.confidence),
        ]
    }

    private static func resolvedObstacleText(draft: TerritoryPlanningDraft) -> String {
        let custom = joinedNonEmpty(
            [draft.biggestObstacle, draft.obstacleDetail],
            separator: draft.biggestObstacle.isEmpty || draft.obstacleDetail.isEmpty ? "" : "："
        )
        if !custom.isEmpty { return custom }

        let suggestions = TerritoryPlanningPathPersonalizer.obstacles(
            territoryName: draft.territoryName,
            endpoint: draft.endpoint,
            specificGoal: draft.specificGoal
        )
        if let match = suggestions.first(where: { $0.id == draft.obstacleOptionId }) {
            return match.subtitle.isEmpty ? match.title : "\(match.title)：\(match.subtitle)"
        }
        return ""
    }
}
