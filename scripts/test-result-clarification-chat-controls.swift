import Foundation

let chatPath = "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift"
let chat = try String(contentsOfFile: chatPath, encoding: .utf8)
let blueprintPath = "mylifeos/mylifeos/Views/BlueprintPageLayout.swift"
let blueprint = try String(contentsOfFile: blueprintPath, encoding: .utf8)
let servicePath = "mylifeos/mylifeos/Models/ResultClarificationAIService.swift"
let service = try String(contentsOfFile: servicePath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let forbiddenChatSnippets = [
    "TerritoryPlanningAIChatViewController",
    "UITextViewDelegate",
    "UITextView()",
    "UIViewRepresentable",
    "ResultClarificationChoiceBarControl",
    "ResultClarificationSendControl",
    "ExpandedHitButton",
    "hitTestOutsets",
    "keyboardLayoutGuide",
    "GeometryReader",
    ".ignoresSafeArea",
    ".safeAreaInset",
    "composerView",
    "calibrationStack",
    "statusHintLabel",
    "statusConfirmButton",
    "UIAlertController",
    "choiceBar",
    "choiceButton",
    "handleChoiceTap",
    "sendChoice",
    "enterFreeTextModeFromE",
    "submitMessage(\"E\")",
    "resultClarificationChoiceBar",
    "resultClarificationChoice",
    "A 就是这个",
    "B 更接近",
    "C 换一类",
    "D 继续问",
    "E 自己说",
    "不用担心点选项",
    "按钮和输入框现在都在独立交互层里",
    "TextField(\"直接输入你的判断…\", text: $draftText, axis: .vertical)",
    "VStack(spacing: 4) {\n                    Text(\"\\(currentStep)/\\(totalSteps) 结果澄清\")",
    "progressDots\n            Spacer(minLength: 0)",
    ".frame(minHeight: 52, maxHeight: 78)",
]

for snippet in forbiddenChatSnippets where chat.contains(snippet) {
    fail("old result clarification chat implementation must be deleted: \(snippet)")
}

let requiredChatSnippets = [
    "struct TerritoryPlanningAIChatPage: View",
    "@State private var draftText = \"\"",
    "@FocusState private var inputFocused: Bool",
    "private var stepProgressBadge: some View",
    ".frame(maxWidth: .infinity, alignment: .center)",
    "private var inputEditor: some View",
    "TextEditor(text: $draftText)",
    ".scrollContentBackground(.hidden)",
    ".frame(height: 36)",
    ".frame(height: 52)",
    ".onTapGesture { inputFocused = true }",
    ".layoutPriority(1)",
    ".clipped()",
    ".focused($inputFocused)",
    "private var sendButton: some View",
    "Button(action: sendDraft)",
    ".highPriorityGesture(TapGesture().onEnded { sendDraft() })",
    ".layoutPriority(2)",
    ".zIndex(10)",
    ".frame(width: 72, height: 52)",
    ".accessibilityIdentifier(\"resultClarificationSendButton\")",
    "private func submitMessage(_ rawLine: String)",
    "private func runRCOConversationAsync(",
    "Task.detached(priority: .userInitiated)",
    "private func startTurnTimeoutGuard(",
    "try? await Task.sleep(nanoseconds: 1_200_000_000)",
    "@State private var turnSerial = 0",
    "ResultClarificationAIService.immediateRCOGate",
    "ResultClarificationAIService.rcoConversationTurn",
    "ResultClarificationAIService.hardTimeoutTurn",
    "ResultClarificationAIService.rcoCompletionMessages",
]

for snippet in requiredChatSnippets where !chat.contains(snippet) {
    fail("new result clarification chat implementation is missing: \(snippet)")
}

guard chat.contains(".allowsHitTesting(false)") else {
    fail("visual-only background layers must explicitly opt out of hit testing")
}

if chat.contains("Button(\"发送\")") {
    fail("send button must use an explicit full-frame label, not Button title shorthand")
}

if !chat.contains(".disabled(!canSend)") {
    fail("send button must only be disabled by the real canSend state")
}

if chat.contains("let turn = ResultClarificationAIService.rcoConversationTurn(\n            userMessage: line") {
    fail("A/B/C/D choices must not run the full RCO turn synchronously on the main thread")
}

if service.contains("removeSubrange(open.lowerBound ... close.upperBound)") {
    fail("displayContent must not remove result tokens with a closed range ending at close.upperBound")
}

if !service.contains("removeSubrange(open.lowerBound ..< close.upperBound)") {
    fail("displayContent must remove result tokens with a safe half-open range")
}

let forbiddenBypassSnippets = [
    "messages.append(ExpeditionChatMessage(role: \"user\", content: \"E\"))",
    "messages.append(ExpeditionChatMessage(role: \"assistant\", content: ResultClarificationFallback.freeInputPrompt))",
]

for snippet in forbiddenBypassSnippets where chat.contains(snippet) {
    fail("E/free-text must not bypass RCO with locally forged chat turns: \(snippet)")
}

let forbiddenCoverSnippet = """
territoryPlanningFlowContent(step: planningFlowStep ?? .chooseTerritory)
                .overlay {
"""

if blueprint.contains(forbiddenCoverSnippet) {
    fail("planning flow content must not always receive a transparent overlay wrapper")
}

let forbiddenStackedCoverSnippet = """
ZStack {
                territoryPlanningFlowContent(step: planningFlowStep ?? .chooseTerritory)
"""

if blueprint.contains(forbiddenStackedCoverSnippet) {
    fail("planning flow cover must not wrap the 2/7 chat in a ZStack that can leave a blocking transient layer")
}

let requiredFlowSnippets = [
    "private func clearPlanningFlowTransientInteractionBlocks()",
    ".onAppear(perform: clearPlanningFlowTransientInteractionBlocks)",
    "private var planningFlowOverlay: some View",
    ".overlay { planningFlowOverlay }",
    ".allowsHitTesting(isPlanningFlowCoverShown)",
]

for snippet in requiredFlowSnippets where !blueprint.contains(snippet) {
    fail("planning flow must clear transient interaction blockers for the 2/7 chat: \(snippet)")
}

print("PASS result clarification stable rewrite checks")
