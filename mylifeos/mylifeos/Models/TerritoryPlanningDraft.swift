//
//  TerritoryPlanningDraft.swift
//  mylifeos
//
//  新建领地 · 7 步规划流草稿（选领地 → 结果澄清 → 验证目标 → 阶段生成 → 定位 → 障碍 → 时间资源）
//

import Foundation

struct TerritoryPlanningDraft: Equatable {
    var territoryName: String = ""
    var endpoint: String = ""
    /// 3/7 验证目标确认页
    var specificGoal: String = ""
    /// AI 推断的阶段路径摘要（不再单独展示路径选择页）
    var planningPath: String = ""
    /// 规划聊天中用户填写的「想达到的结果」（如：财富自由）
    var vagueWish: String = ""
    /// 2/7 结果澄清 · 北极星结果
    var northStarResult: String = ""
    /// AI 根据终点拆出的路线阶段（阶段生成/定位/障碍页共用）
    var aiPlanningStages: [TerritoryPlanningPersonalizedStage] = []
    /// 与 `aiPlanningStages` 对应的终点，用于判断是否需要重新生成
    var aiPlanningStagesEndpointKey: String = ""
    /// 5/7 判断当前位置所选路线阶段
    var planningStageId: Int = 2
    /// 5/7 判断当前位置：证据阶段标签（如：半成品期，接近验证期）
    var evidencePhaseLabel: String = ""
    /// 5/7 位置判断摘要
    var positionEvidenceSummary: String = ""
    /// Position Engine V1 · 动态阶段图
    var positionStageMap: PositionStageMap?
    /// Position Engine V1 · 标准化证据
    var positionEvidence: [PositionEvidence] = []
    /// Position Engine V1 · AI 位置判断结果
    var positionAssessment: PositionAssessment?
    var planningStageTitle: String = ""
    var currentProgress: String = ""
    var dailyTime: String = ""
    var pastFailure: String = ""
    var obstacleOptionId: String = "inconsistent_progress"
    /// 6/7 识别障碍 · 多选 id（不含 custom）
    var obstacleOptionIds: [String] = []
    var biggestObstacle: String = ""
    var obstacleDetail: String = ""
    /// 7/7 时间资源 · 判断蓝图能不能落地
    var actionResources: TerritoryPlanningActionResources = .init()
    /// 联合 AI · 第 3 步具体目标候选
    var aiSpecificGoalSuggestions: [String] = []
    /// 联合 AI · 第 3 步首推具体目标
    var aiPrimaryGoalRecommendation: String = ""
    var aiRecommendedGoalReason: String = ""
    /// 联合 AI · 第 4 步路径候选
    var aiPathSuggestions: [String] = []
    var aiPrimaryPathRecommendation: String = ""
    var aiRecommendedPathReason: String = ""
    /// 联合 AI · 第 6 步推荐障碍
    var aiRecommendedObstacleId: String = ""
    var aiObstacleReason: String = ""
    /// 联合 AI · 第 7 步落地资源摘要
    var aiActionResourcesSummary: String = ""
    var actionResourcesAIPrefilled: Bool = false
    /// 7/7 时间资源选项（预设 id 或 "custom"）
    var timeResourceOptionId: String = "1to2"
    var customDailyTime: String = ""
    /// Pro · AI 目标聚焦结果
    var quickDirection: QuickDirectionRecord?
    /// Pro · AI 结果澄清深度分析
    var resultClarificationDeep: ResultClarificationDeepRecord?
    /// Pro · AI 深度定向分析结果（采用推荐方向后写入）
    var deepDiagnosis: DeepDiagnosisRecord?
    /// RMP Core 流水线快照（结果澄清后本地预填，供验证目标/蓝图/今日第一局）
    var rmpBlueprint: RMPBlueprintSnapshot?
    var rmpAction: RMPActionSnapshot?
    var rmpVerificationTiers: RMPVerificationTierSnapshot?

    var isStatusStepReady: Bool {
        !currentProgress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !dailyTime.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !biggestObstacle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// 从已创建领地的远征快照还原规划草稿（供「文字版规划」回看）。
    static func from(snapshot: ExpeditionTerritorySnapshot, territoryName: String) -> TerritoryPlanningDraft {
        var draft = TerritoryPlanningDraft()
        draft.territoryName = territoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.endpoint = snapshot.ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let firstMilestone = snapshot.pathMilestones.first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        draft.planningStageTitle = firstMilestone
        draft.currentProgress = firstMilestone
        draft.dailyTime = snapshot.dailyTimeInvestment?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        draft.biggestObstacle = snapshot.biggestObstacle?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        draft.quickDirection = QuickDirectionRecord.decoded(from: snapshot.quickDirectionJSON)
        if draft.specificGoal.isEmpty,
           let fromQuick = draft.quickDirection?.recommendedDirection
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !fromQuick.isEmpty {
            draft.specificGoal = fromQuick
        }
        if draft.vagueWish.isEmpty,
           let fromQuick = draft.quickDirection?.currentState
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !fromQuick.isEmpty {
            draft.vagueWish = fromQuick
        }
        if let why = snapshot.whyWantToComplete?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           why.contains("过往放弃：") {
            let parts = why.components(separatedBy: "过往放弃：")
            if let progress = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines), !progress.isEmpty {
                draft.currentProgress = progress
            }
            draft.pastFailure = parts.dropFirst().joined(separator: "过往放弃：")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return draft
    }
}
