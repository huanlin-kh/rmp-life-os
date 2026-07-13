import Foundation

let servicePath = "mylifeos/mylifeos/Models/ResultClarificationAIService.swift"
let pagePath = "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift"

let service = try String(contentsOfFile: servicePath, encoding: .utf8)
let page = try String(contentsOfFile: pagePath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fail(message) }
}

func requireContains(_ haystack: String, _ needle: String, _ message: String) {
    require(haystack.contains(needle), message)
}

requireContains(page, "let priorResult = clarifiedResult", "page must snapshot latest ClarifiedResult before sending")
requireContains(page, "priorResult: priorResult", "page must send the latest state into the clarification service")
requireContains(page, "clarifiedResult = turn.clarifiedResult", "page must persist the returned latest state after every turn")
requireContains(page, "ResultClarificationAIService.hardTimeoutTurn(", "page timeout fallback must use the same latest priorResult state")

requireContains(service, "var currentStep: String?", "ClarifiedResult must persist native RCO currentStep")
requireContains(service, "var consumedBy: String?", "ClarifiedResult must persist native RCO consumedBy")
requireContains(service, "nativeRCOGate(", "service must route user input through native RCO gate")
requireContains(service, "private struct NativeRCOPatch", "native RCO must return an explicit patch")
requireContains(service, "nativeRCOPatch(", "native RCO routing must produce a patch before state mutation")
requireContains(service, "mergeNativeRCOPatch(", "CSE bridge must merge the native RCO patch")
requireContains(service, "ResultClarificationRemoteTurnPipeline.orchestratedTurn", "service must still contain the orchestrated path after the RCO gate")
requireContains(service, "ResultClarificationRemoteTurnPipeline.localOrchestratedTurn", "local fallback must still contain the orchestrated path after the RCO gate")

let gateCallCount = service.components(separatedBy: "if let routed = nativeRCOGate(").count - 1
require(gateCallCount >= 3, "all public user-input service entries must call nativeRCOGate first")

guard let freeTextRange = service.range(of: #"if priorResult.currentStep == "free_text_pending""#),
      let eRange = service.range(of: "if isNativeNoneOfAboveChoice(message)") else {
    fail("native RCO gate must contain both free_text_pending and E branches")
}
require(freeTextRange.lowerBound < eRange.lowerBound, "free_text_pending must be checked before option/E routing")

let requiredFreeTextSnippets = [
    #"title: message"#,
    #"currentStage: "confirm""#,
    #"currentStep: "result_confirming""#,
    #"consumedBy: "native_rco_free_text""#,
    #"pendingOptions: []"#,
    #"canConfirm: true"#,
]

for snippet in requiredFreeTextSnippets {
    requireContains(service, snippet, "free_text_handler must update state: \(snippet)")
}

let requiredEBranchSnippets = [
    #"currentStep: "free_text_pending""#,
    #"consumedBy: "native_rco_option_choice""#,
    #"ResultClarificationFallback.freeInputPrompt"#,
    #"canConfirm: false"#,
]

for snippet in requiredEBranchSnippets {
    requireContains(service, snippet, "E option must enter persisted free_text_pending: \(snippet)")
}

requireContains(service, "applyNativeRCOState(for: outcome, to: &clarified)", "V4 fallback outcomes must write native RCO state")
requireContains(service, "if let currentStep = patch.currentStep { clarified.currentStep = currentStep }", "CSE merge must write currentStep")
requireContains(service, "clarified.consumedBy = patch.consumedBy", "CSE merge must write consumedBy")
requireContains(service, "if let pendingOptions = patch.pendingOptions { clarified.pendingOptions = pendingOptions }", "CSE merge must write candidate/options state")
requireContains(service, "free_text_pending_has_highest_priority", "free text consumption must carry highest-priority audit marker")
requireContains(service, "free_text_pending_entered", "E branch must carry free_text_pending_entered audit marker")
requireContains(service, "free_text_consumed", "free text branch must carry free_text_consumed audit marker")

print("PASS native RCO free_text state chain checks")
