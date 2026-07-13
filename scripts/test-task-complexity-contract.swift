import Foundation

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let complexity = TaskComplexity(
    complexityScore: 5,
    estimatedMinutes: 15,
    recommendedStages: 3,
    band: .medium,
    reasons: ["two to four actions", "simple artifact"]
)

let validDraft = ExpeditionSessionDraft(
    id: "session-test",
    title: "优化首页路线设计",
    duration: 15,
    currentStage: 1,
    totalStages: 3,
    stages: [
        ExpeditionStageDraft(id: "stage-1", order: 1, title: "确认路线问题", status: .active, completionCriteria: ["指出多余节点"]),
        ExpeditionStageDraft(id: "stage-2", order: 2, title: "调整路线结构", status: .locked, completionCriteria: ["减少干扰节点"]),
        ExpeditionStageDraft(id: "stage-3", order: 3, title: "检查完成体验", status: .locked, completionCriteria: ["确认结算入口"]),
    ]
)

let validPatch = TaskComplexityPatch(taskComplexity: complexity, expeditionSessionDraft: validDraft)
let validResult = validateTaskComplexityPatch(validPatch)
if !validResult.ok {
    fail("valid patch failed validation: \(validResult.errors.joined(separator: "; "))")
}

let invalidStageCountDraft = ExpeditionSessionDraft(
    id: "session-bad-count",
    title: "优化首页路线设计",
    duration: 15,
    currentStage: 1,
    totalStages: 5,
    stages: validDraft.stages
)
let invalidStageCount = validateTaskComplexityPatch(TaskComplexityPatch(taskComplexity: complexity, expeditionSessionDraft: invalidStageCountDraft))
if invalidStageCount.ok {
    fail("mismatched totalStages should fail validation")
}

let multipleActiveDraft = ExpeditionSessionDraft(
    id: "session-multi-active",
    title: "优化首页路线设计",
    duration: 15,
    currentStage: 1,
    totalStages: 3,
    stages: [
        ExpeditionStageDraft(id: "stage-1", order: 1, title: "确认路线问题", status: .active, completionCriteria: ["指出多余节点"]),
        ExpeditionStageDraft(id: "stage-2", order: 2, title: "调整路线结构", status: .active, completionCriteria: ["减少干扰节点"]),
        ExpeditionStageDraft(id: "stage-3", order: 3, title: "检查完成体验", status: .locked, completionCriteria: ["确认结算入口"]),
    ]
)
let multipleActive = validateTaskComplexityPatch(TaskComplexityPatch(taskComplexity: complexity, expeditionSessionDraft: multipleActiveDraft))
if multipleActive.ok {
    fail("multiple active stages should fail validation")
}

let allowed = taskComplexityAllowedPatchFields
if allowed != ["taskComplexity", "expeditionSessionDraft"] {
    fail("unexpected allowed patch fields: \(allowed)")
}

print("PASS task complexity contract")
