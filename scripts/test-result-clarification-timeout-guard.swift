import Foundation

let chatPath = "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift"
let chat = try String(contentsOfFile: chatPath, encoding: .utf8)
let prompt = try String(contentsOfFile: "mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift", encoding: .utf8)
let refinement = try String(contentsOfFile: "mylifeos/mylifeos/Models/ResultClarificationRefinement.swift", encoding: .utf8)
let service = try String(contentsOfFile: "mylifeos/mylifeos/Models/ResultClarificationAIService.swift", encoding: .utf8)
let corpus = [chat, prompt, refinement, service].joined(separator: "\n")

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "private static let fastReplyDelaySeconds: TimeInterval = 0.15",
    "private static let remoteFallbackDelaySeconds: TimeInterval = 0.6",
    "private static let stuckSendRecoverySeconds: TimeInterval = 2.8",
    "DispatchQueue.main.asyncAfter",
    "Task.detached(priority: .userInitiated)",
    "ResultClarificationAIService.immediateRCOGate(",
    "ResultClarificationAIService.fiveLayerTurn(",
    "ResultClarificationAIService.hardTimeoutTurn(",
    "self.applyTurn(\n                recoveryTurn",
    "nonisolated static func clarificationTurn",
    "nonisolated static func fiveLayerTurn",
    "nonisolated static func hardTimeoutTurn",
    "nonisolated static func immediateRCOGate",
    "letter == \"E\"",
    "请补充一句：你最希望看到什么现实变化？",
    "isNewGoalExpression(message)",
    "resetForNewGoal(",
    "newGoalDetectionRule",
    "【新目标检测规则】",
    "【路径重置铁律】",
    "【回答检测规则】",
    "禁止把新的目标当成旧问题的回答",
]

for snippet in requiredSnippets where !corpus.contains(snippet) {
    fail("missing timeout guard snippet: \(snippet)")
}

if chat.contains("private var responseDeadlineTask: Task<Void, Never>?") {
    fail("timeout guard should not depend on a secondary Swift Task staying scheduled")
}

if chat.contains("结果澄清响应超时，请再点一次发送") {
    fail("stuck recovery must produce an assistant reply instead of only showing a timeout error")
}

if chat.contains("ResultClarificationAIService.clarificationTurn(") {
    fail("first UI reply must not wait on remote clarificationTurn")
}

print("PASS result clarification timeout guard")
