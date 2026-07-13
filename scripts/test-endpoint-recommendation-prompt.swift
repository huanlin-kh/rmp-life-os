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

let requiredService = [
    "规划/拆解型",
    "禁止把具体目标换个说法当终点",
    "isInvalidCompletionProof",
    "localCompletionProofSuggestions",
    "并有至少1条可核对",
    "\"suitable_for\"",
    "\"success_standard\"",
    "\"recommendation_reason\"",
]

for snippet in requiredService where !service.contains(snippet) {
    fail("missing prompt rule: \(snippet)")
}

let requiredChat = [
    "存够12个月生活费｜适合：想先降低焦虑的人",
    "获得第一笔副业收入｜适合：想验证赚钱路径的人",
    "做出一款可上线产品｜适合：想长期创造资产的人",
    ".filter { !isAbstractEndpoint($0) }",
]

for snippet in requiredChat where !chat.contains(snippet) {
    fail("missing local fallback rule: \(snippet)")
}

let requiredPage = [
    "EndpointRecommendation.aiRecommendations(from: aiSuggestedEndpointTitles)",
    ".onAppear(perform: applyAISuggestionsIfNeeded)",
]

for snippet in requiredPage where !page.contains(snippet) {
    fail("missing endpoint page mapping: \(snippet)")
}

let requiredLayout = [
    "EndpointRecommendationAIService.isInvalidCompletionProof",
    "EndpointRecommendationAIService.localCompletionProofSuggestions",
]

for snippet in requiredLayout where !layout.contains(snippet) {
    fail("missing layout integration: \(snippet)")
}

let staleGeneric = "完成「\\(text)」并有至少1条可核对的成功信号"
if layout.contains(staleGeneric) {
    fail("stale generic completion proof fallback still in layout")
}

print("PASS endpoint recommendation prompt and mapping checks")
