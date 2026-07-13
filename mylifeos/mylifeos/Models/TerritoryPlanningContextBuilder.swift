//
//  TerritoryPlanningContextBuilder.swift
//  mylifeos
//
//  六步领地规划 · 联合 AI 上下文（前序步骤信息汇总给各步 AI）
//

import Foundation

enum TerritoryPlanningContextBuilder {
    /// 六步规划模型说明（写入各步 AI system / user 提示）
    static let sixStepModelGuide = """
    六步规划模型（信息必须前后一致）：
    1 选择领地
    2 想达到的结果（模糊愿望）
    3 验证目标（做到什么程度，才算当前主线验证成功）
    4 判断当前位置（基于已完成证据，不是主观感受；完成证明由具体目标自动推断）
    5 障碍（从当前位置到终点之间最挡路的具体东西，不是纯情绪）
    6 时间资源（判断蓝图能不能落地）
    """

    /// 兼容旧引用
    static var sevenStepModelGuide: String { sixStepModelGuide }

    static func makePromptContext(
        draft: TerritoryPlanningDraft,
        chatMessages: [ExpeditionChatMessage] = [],
        endpointSuggestions: [String] = [],
        upToStep: Int = 6
    ) -> String {
        contextLines(
            draft: draft,
            chatMessages: chatMessages,
            endpointSuggestions: endpointSuggestions,
            upToStep: upToStep
        )
        .joined(separator: "\n")
    }

    static func contextLines(
        draft: TerritoryPlanningDraft,
        chatMessages: [ExpeditionChatMessage] = [],
        endpointSuggestions: [String] = [],
        upToStep: Int = 6
    ) -> [String] {
        var lines: [String] = []

        if upToStep >= 1 {
            lines.append(compact("领地", draft.territoryName))
        }
        if upToStep >= 2 {
            lines.append(compact("想达到的结果", draft.vagueWish))
            let chat = chatMessages
                .map { "\($0.role == "user" ? "用户" : "助手")：\($0.content.trimmingCharacters(in: .whitespacesAndNewlines))" }
                .filter { !$0.hasSuffix("：") }
            if !chat.isEmpty {
                lines.append("规划对话：" + chat.joined(separator: " / "))
            }
        }
        if upToStep >= 3 {
            lines.append(compact("具体目标", draft.specificGoal))
            if let quick = draft.quickDirection {
                lines.append(compact("目标聚焦·具体目标", quick.recommendedDirection))
                lines.append(compact("目标聚焦·资源", quick.strongestResource))
            }
            if !draft.planningPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                lines.append(compact("阶段路径", draft.planningPath))
            } else if !draft.aiPrimaryPathRecommendation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                lines.append(compact("阶段路径", draft.aiPrimaryPathRecommendation))
            }
        }
        if upToStep >= 4 {
            lines.append(compact("终点·完成证明", draft.endpoint))
            if !endpointSuggestions.isEmpty {
                lines.append("终点候选：" + endpointSuggestions.prefix(3).joined(separator: " / "))
            }
            if let assessment = draft.positionAssessment,
               let stageName = assessment.currentStageName {
                lines.append(compact("AI 当前位置", stageName))
            }
            if let reason = draft.positionAssessment?.reason {
                lines.append(compact("位置原因", reason))
            }
            if let gap = draft.positionAssessment?.nextStageGap?.summary {
                lines.append(compact("阶段差距", gap))
            }
            if let action = draft.positionAssessment?.nextAction?.action {
                lines.append(compact("下一步行动", action))
            }
            lines.append(compact("证据阶段", draft.evidencePhaseLabel))
            lines.append(compact("位置判断", draft.positionEvidenceSummary))
            lines.append(compact("路线阶段", draft.planningStageTitle))
            if !draft.aiPlanningStages.isEmpty {
                let stages = draft.aiPlanningStages.prefix(4).map { "\($0.shortName)：\($0.subtitle)" }
                lines.append("AI 路线阶段：" + stages.joined(separator: " / "))
            }
        }
        if upToStep >= 5 {
            lines.append(compact("路径障碍", resolvedObstacle(draft: draft)))
        }

        return lines.filter { !$0.isEmpty }
    }

    private static func compact(_ label: String, _ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        return "\(label)：\(trimmed)"
    }

    private static func resolvedObstacle(draft: TerritoryPlanningDraft) -> String {
        let custom = [draft.biggestObstacle, draft.obstacleDetail]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "：")
        if !custom.isEmpty { return custom }

        let suggestions = TerritoryPlanningPathPersonalizer.obstacles(
            territoryName: draft.territoryName,
            endpoint: draft.endpoint,
            specificGoal: draft.specificGoal
        )
        if let match = suggestions.first(where: { $0.id == draft.obstacleOptionId }) {
            return match.subtitle.isEmpty ? match.title : "\(match.title)（\(match.subtitle)）"
        }
        return ""
    }
}
