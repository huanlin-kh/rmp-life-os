import Foundation

let servicePath = "mylifeos/mylifeos/Models/EndpointRecommendationAIService.swift"
let chatPath = "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift"
let pagePath = "mylifeos/mylifeos/Views/TerritoryPlanningSetEndpointPage.swift"
let layoutPath = "mylifeos/mylifeos/Views/BlueprintPageLayout.swift"

let service = try String(contentsOfFile: servicePath, encoding: .utf8)
let chat = try String(contentsOfFile: chatPath, encoding: .utf8)
let page = try String(contentsOfFile: pagePath, encoding: .utf8)
let layout = try String(contentsOfFile: layoutPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let required = [
    "planningVagueWishFromChat()",
    "考试成绩达到官方通过线或目标分数",
    "产品可被真实用户访问并完成一次核心使用",
    "产出含里程碑的可交付文档",
    "isInvalidCompletionProof",
]

let combined = service + "\n" + chat + "\n" + page + "\n" + layout
for snippet in required where !combined.contains(snippet) {
    fail("missing expected dynamic standard behavior: \(snippet)")
}

let staleGeneric = "成功标准：30-90天内能展示成品或记录"
if chat.contains(staleGeneric) {
    fail("generic dead success standard still present")
}

let staleEcho = "完成「\\(text)」"
if page.contains(staleEcho) {
    fail("goal-echo success standard still present in endpoint page")
}

print("PASS endpoint dynamic success standard checks")
