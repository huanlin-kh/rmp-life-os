import Foundation

let constitutionPath = "mylifeos/mylifeos/Models/ResultClarificationConstitution.swift"
let promptPath = "mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift"

let constitution = try String(contentsOfFile: constitutionPath, encoding: .utf8)
let prompt = try String(contentsOfFile: promptPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "RMP Result Clarification AI Constitution V1",
    "Goal Outcome",
    "目标结果（Goal Outcome）",
    "模糊表达 → 目标结果 → 立即停止",
    "原则1：不要寻找最深层心理需求",
    "原则3：不要寻找验证目标",
    "只有第5项为真",
    "获得广东省考录取资格",
    "90天获得10位用户",
]

for snippet in requiredSnippets where !constitution.contains(snippet) {
    fail("missing constitution snippet: \(snippet)")
}

guard prompt.contains("ResultClarificationConstitution.constitutionPrompt") else {
    fail("rolePrompt must prepend constitutionPrompt at the very top")
}

guard prompt.contains("宪法 V1") else {
    fail("rolePrompt must reference Constitution V1")
}

print("PASS result clarification constitution V1 checks")
