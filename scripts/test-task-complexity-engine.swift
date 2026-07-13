import Foundation

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let mediumInput = TaskComplexityInput(
    goalTitle: "优化首页路线设计",
    actionTitle: "修改首页UI",
    actionDescription: "减少多余路线节点，保留核心推进反馈",
    successCriteria: "首页路线更清晰",
    expectedEvidence: "截图或说明"
)

let mediumPatch = TaskComplexityEngine.makePatch(input: mediumInput)
if mediumPatch.taskComplexity.band != .medium || mediumPatch.expeditionSessionDraft.totalStages != 3 {
    fail("medium engine output mismatch: \(mediumPatch)")
}
if mediumPatch.expeditionSessionDraft.stages.filter({ $0.status == .active }).count != 1 {
    fail("engine output should have exactly one active stage")
}
if !validateTaskComplexityPatch(mediumPatch).ok {
    fail("engine output should pass contract validation")
}

let lowPatch = TaskComplexityEngine.makePatch(input: TaskComplexityInput(goalTitle: "喝水", actionTitle: "喝水"))
if lowPatch.taskComplexity.recommendedStages != 2 || lowPatch.expeditionSessionDraft.totalStages != 2 {
    fail("low engine output should create two UX stages")
}

let highPatch = TaskComplexityEngine.makePatch(input: TaskComplexityInput(goalTitle: "开发App", actionTitle: "开发App"))
if highPatch.taskComplexity.recommendedStages != 5 || highPatch.expeditionSessionDraft.totalStages != 5 {
    fail("high engine output should create five UX stages")
}

print("PASS task complexity engine")
