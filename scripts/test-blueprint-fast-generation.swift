import Foundation

struct ExpeditionTerritorySnapshot {
    var ultimateGoal: String
    var pathMilestones: [String]
    var dailyTimeInvestment: String?
    var biggestObstacle: String?
    var whyWantToComplete: String?
    var rawBlueprintPlanJSON: String?
    var generatedLevels: [ExpeditionGeneratedLevel] = []
}

struct ExpeditionGeneratedLevel: Equatable {
    let order: Int
    var title: String
    var detail: String
    var estimatedMinutes: Int
    var milestoneSteps: [String]?
}

@main
struct BlueprintFastGenerationTest {
    static func main() async {
        let input = BlueprintPlanInput(
            territory: "身材管理",
            finalGoal: "3 个月内减脂 8 斤并稳定早睡",
            currentPosition: "已经开始散步，但饮食和睡眠不稳定",
            mainObstacle: "容易分心：晚上刷手机，第二天没精力运动",
            dailyTime: "每天 30 分钟",
            actionPreference: "前置 AI 问答：之前总是两周后放弃 / 更适合早上短时间完成"
        )

        let start = Date()
        do {
            let result = try await BlueprintPlanAIService.generateBlueprintPlan(input: input)
            let elapsed = Date().timeIntervalSince(start)
            expect(BlueprintPlanAIService.maximumGenerationWaitSeconds < 3.0, "AI wait budget should leave UI overhead under 3 seconds")
            expect(elapsed < 3.0, "generation should finish within 3 seconds, got \(String(format: "%.2f", elapsed))")
            expect(result.plan.territory.name.contains("身材"), "plan should keep the collected territory")
            expect(result.plan.territory.finalGoal.contains("减脂"), "plan should keep the collected goal")
            expect(result.plan.territory.mainObstacle.contains("刷手机"), "plan should keep the collected obstacle detail")
            expect(!result.plan.stages.isEmpty, "plan should include stages")
            let generatedText = [
                result.plan.territory.summary,
                result.plan.territory.currentStageName,
                result.plan.territory.nextStep,
                result.plan.todayFirstFlag.title,
                result.plan.stages.map(\.name).joined(separator: "\n"),
                result.plan.stages.flatMap(\.levels).map(\.name).joined(separator: "\n"),
                result.plan.stages.flatMap(\.levels).flatMap(\.keyActions).map(\.title).joined(separator: "\n")
            ].joined(separator: "\n")
            let standardsText = [
                result.plan.todayFirstFlag.doneStandard,
                result.plan.stages.map(\.passStandard).joined(separator: "\n"),
                result.plan.stages.flatMap(\.levels).map(\.passStandard).joined(separator: "\n"),
                result.plan.stages.flatMap(\.levels).flatMap(\.keyActions).map(\.doneStandard).joined(separator: "\n")
            ].joined(separator: "\n")
            let forbiddenFragments = ["territory 字段", "currentPosition", "选择领地页面", "数据保存", "四级", "425", "编写单元测试", "API", "埋点"]
            for fragment in forbiddenFragments {
                expect(!generatedText.localizedCaseInsensitiveContains(fragment), "plan should not leak template/dev fragment: \(fragment)")
            }
            if BlueprintPlanLocalBuilder.hasRepetitiveStandards(result.plan) {
                printStandards(result.plan)
            }
            expect(!BlueprintPlanLocalBuilder.hasRepetitiveStandards(result.plan), "plan should not contain repetitive/generic completion standards")
            expect(!standardsText.contains("做完了，并且能说出你具体做了什么"), "plan should not use level pass-standard template")
            expect(!standardsText.contains("做完了，留个记录就行"), "plan should not use action done-standard template")
            expect(generatedText.contains("减脂") || generatedText.contains("早睡") || generatedText.contains("刷手机"), "plan should visibly reflect user-specific facts")
            expect(result.plan.todayFirstFlag.estimatedMinutes <= 15, "today first flag should be startable within 15 minutes")

            var draft = TerritoryPlanningDraft()
            draft.territoryName = input.territory
            draft.endpoint = input.finalGoal
            draft.planningStageTitle = "知道要运动，但还没有固定节奏"
            draft.currentProgress = input.currentPosition
            draft.biggestObstacle = "容易分心"
            draft.obstacleDetail = "晚上刷手机，第二天没精力运动"
            draft.dailyTime = input.dailyTime
            let preview = TerritoryPlanningBlueprintPreview.from(draft: draft)
            let previewText = (preview.routeNodes.map(\.title) + preview.allStages.map(\.title) + preview.allLevels.map(\.title) + preview.allKeyActions.map(\.title)).joined(separator: "\n")
            for fragment in forbiddenFragments {
                expect(!previewText.localizedCaseInsensitiveContains(fragment), "draft preview should not leak template/dev fragment: \(fragment)")
            }
            expect(preview.stageCount <= 4, "draft fallback should keep stage count compact")
            expect(preview.levelCount <= 8, "draft fallback should keep level count compact")
            expect(preview.keyActionCount <= 16, "draft fallback should keep key action count compact")
            expect(previewText.contains("减脂") || previewText.contains("运动") || previewText.contains("早睡"), "draft preview should reflect user goal domain")
            let previewStandards = (preview.allLevels.map(\.subtitle) + preview.allKeyActions.map(\.subtitle)).joined(separator: "\n")
            expect(!previewStandards.contains("做完了，并且能说出你具体做了什么"), "draft preview should not use repetitive pass-standard template")
            print("blueprint generation assertions passed in \(String(format: "%.2f", elapsed))s")
        } catch {
            fputs("FAIL: generation should not throw in fast path: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        if !condition() {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }

    private static func printStandards(_ plan: BlueprintPlanPayload) {
        fputs("Standards diagnostics:\n", stderr)
        fputs("today: \(plan.todayFirstFlag.doneStandard)\n", stderr)
        for stage in plan.stages {
            fputs("stage \(stage.id): \(stage.passStandard)\n", stderr)
            for level in stage.levels {
                fputs("  level \(level.id): \(level.passStandard)\n", stderr)
                for action in level.keyActions {
                    fputs("    action \(action.id): \(action.doneStandard)\n", stderr)
                }
            }
        }
    }
}
