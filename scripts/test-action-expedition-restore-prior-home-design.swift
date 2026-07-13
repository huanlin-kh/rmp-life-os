import Foundation

let path = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    #"static let pageBg = "0Volu""#,
    "expeditionPageBackground",
    "Image(AEHR.pageBg)",
    #"Text("今日计划")"#,
    #"Text("\(completedTodayPlanCount) / \(todayPlanTargetCount)")"#,
    #"Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle.fill")"#,
    #"Text("查看今日复盘")"#,
    #"private var completedTodayPlanCount: Int"#,
    #"private var todayPlanTargetCount: Int"#,
    #"private var restoredTodayPlanItems: [PlanItem]"#,
    #"growthStat(asset: AEHR.growthFlag, w: 56, h: 64, label: "行动胜率", value: "0%")"#,
    #"resourcePill(asset: AEHR.goldCrystal"#,
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing restored expedition home design snippet: \(snippet)")
}

let forbiddenSnippets = [
    #"static let pageBg = "0a34""#,
    #"static let pageBg = "d394""#,
    #"Text("主线目标")"#,
    #"Text("编辑")"#,
    #"Text("总进度")"#,
    #"Text("\(model.mainGoalProgressPercent)%")"#,
    #"Text("还需 \(model.crystalsRemaining) 枚晶石")"#,
    "mainGoalProgressBar",
]

for snippet in forbiddenSnippets where text.contains(snippet) {
    fail("old goal-card design should be removed for restored home: \(snippet)")
}

print("PASS action expedition restored prior home design")
