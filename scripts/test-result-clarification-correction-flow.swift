import Foundation

let pagePath = "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift"
let fallbackPath = "mylifeos/mylifeos/Models/ResultClarificationFallback.swift"
let page = try String(contentsOfFile: pagePath, encoding: .utf8)
let fallback = try String(contentsOfFile: fallbackPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredPageCopy = [
    "先压成一个可行动方向",
    "不准就一键换方向",
    "AI 推荐 + 你来校准",
]

for snippet in requiredPageCopy where !page.contains(snippet) {
    fail("missing correction-first page copy: \(snippet)")
}

let forbiddenPageCopy = [
    "内心真正想要的结果",
]

for snippet in forbiddenPageCopy where page.contains(snippet) {
    fail("page still over-promises perfect understanding: \(snippet)")
}

guard fallback.contains("直接用一句话") else {
    fail("free input prompt should invite direct user correction")
}

print("PASS result clarification correction flow copy")
