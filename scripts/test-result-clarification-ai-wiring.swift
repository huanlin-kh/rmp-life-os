import Foundation

let chatPath = "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift"
let servicePath = "mylifeos/mylifeos/Models/ResultClarificationAIService.swift"
let pipelinePath = "mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift"

let chat = try String(contentsOfFile: chatPath, encoding: .utf8)
let service = try String(contentsOfFile: servicePath, encoding: .utf8)
let pipeline = try String(contentsOfFile: pipelinePath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredChatSnippets = [
    "private var responseTask: Task<Void, Never>?",
    "private static let remoteFallbackDelaySeconds",
    "responseTask?.cancel()",
    "await ResultClarificationAIService.clarificationTurn(",
    "ResultClarificationAIService.hasRemoteClarificationAPI",
    "self.applyTurn(",
    "fallbackLocalTurn(",
]

for snippet in requiredChatSnippets where !chat.contains(snippet) {
    fail("chat page is not wired to the unified AI clarification entry: missing \(snippet)")
}

guard chat.contains("fastLocalTurn(") == false else {
    fail("chat page must not use the old outcome-first fastLocalTurn bypass")
}

guard service.contains("ResultClarificationAICallPipeline.orchestratedTurn(") else {
    fail("AI service clarificationTurn must delegate to the orchestrated AI pipeline")
}

let requiredPipelinePrompts = [
    "ResultClarificationUncertaintyDiagnosisEngine.uncertaintyDiagnosisPrompt",
    "ResultClarificationDecisionModeEngine.goalNavigationEnginePrompt",
    "ResultClarificationOutputReviewEngine.review",
]

for snippet in requiredPipelinePrompts where !pipeline.contains(snippet) {
    fail("AI pipeline is missing prompt/review stage: \(snippet)")
}

print("PASS result clarification AI wiring checks")
