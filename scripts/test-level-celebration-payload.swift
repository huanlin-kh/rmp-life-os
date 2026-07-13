import Foundation

let path = "mylifeos/mylifeos/Views/ActionPageLayout.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let required = [
    "private struct ActionLevelCelebrationContext: Identifiable",
    "@State private var levelCelebrationContext: ActionLevelCelebrationContext?",
    ".fullScreenCover(item: $levelCelebrationContext",
    "fromLevel: celebration.fromLevel",
    "toLevel: celebration.toLevel",
    "xpRequiredPreviousTier: celebration.xpRequiredPreviousTier",
    "xpGain: celebration.xpGain",
    "levelCelebrationContext = ActionLevelCelebrationContext("
]

for snippet in required where !text.contains(snippet) {
    fail("missing atomic level celebration payload: \(snippet)")
}

if text.contains(".fullScreenCover(isPresented: $showLevelCelebrateSheet") {
    fail("level celebration must not be presented from a boolean before its values arrive")
}

print("PASS level celebration payload")
