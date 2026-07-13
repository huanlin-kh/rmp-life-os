import Foundation

let path = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "private var allTodayPlanItems: [PlanItem]",
    "return displayPlanItems",
    "return model.todayPlanItems",
    "allTodayPlanItems.filter(\\.isCompleted).count",
    "max(1, allTodayPlanItems.count)",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing today-plan progress snippet: \(snippet)")
}

let staleSnippets = [
    "max(3, restoredTodayPlanItems.count)",
    "restoredTodayPlanItems.filter(\\.isCompleted).count))",
    #"PlanItem(id: "default-1""#,
    #"PlanItem(id: "default-2""#,
    #"PlanItem(id: "default-3""#,
]

for snippet in staleSnippets where text.contains(snippet) {
    fail("today-plan progress should not use stale fixed/default count: \(snippet)")
}

print("PASS action expedition today-plan progress")
