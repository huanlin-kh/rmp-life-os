import Foundation

struct ExpeditionTerritorySnapshot {
    var ultimateGoal: String
    var pathMilestones: [String]
    var dailyTimeInvestment: String?
    var biggestObstacle: String?
    var whyWantToComplete: String?
}

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

var draft = TerritoryPlanningDraft()
draft.territoryName = "身材管理"
draft.endpoint = "3 个月内减脂 8 斤并稳定早睡"
draft.planningStageTitle = "知道要运动，但还没有固定节奏"
draft.currentProgress = "已经开始散步，但饮食和睡眠不稳定"
draft.biggestObstacle = "容易分心"
draft.obstacleDetail = "晚上刷手机，第二天没精力运动"
draft.dailyTime = "每天 30 分钟"
draft.customDailyTime = "每天 45 分钟"
draft.obstacleOptionId = "focus"

let input = TerritoryPlanningBlueprintInputBuilder.makeInput(
    draft: draft,
    priorConversation: [
        "我想改善体型，但之前总是两周后放弃。",
        "我更适合早上短时间完成，不想一开始强度太大。"
    ],
    endpointSuggestions: [
        "3 个月减脂 8 斤",
        "稳定 30 天早睡和运动"
    ]
)

expect(input.territory == "身材管理", "territory should come from draft")
expect(input.finalGoal == "3 个月内减脂 8 斤并稳定早睡", "final goal should come from selected endpoint")
expect(input.currentPosition.contains("散步"), "current position should prefer detailed current progress")
expect(input.mainObstacle.contains("容易分心") && input.mainObstacle.contains("刷手机"), "obstacle should combine option and detail")
expect(input.dailyTime == "每天 30 分钟", "daily time should prefer selected daily time")
expect(input.actionPreference.contains("focus"), "action preference should include obstacle option")
expect(input.actionPreference.contains("两周后放弃"), "action preference should include prior collected conversation")
expect(input.actionPreference.contains("3 个月减脂 8 斤"), "action preference should include AI endpoint suggestions")

print("blueprint input builder assertions passed")
