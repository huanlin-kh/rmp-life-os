import Foundation

let path = "mylifeos/mylifeos/Views/ActionFocusStepPage.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "private var routeVisualProgressFraction: CGFloat {\n        if allStepsComplete {\n            return 1",
    "@State private var crystalHarvestPulse = false",
    "@State private var crystalHarvestBurst = false",
    "@State private var crystalAbsorbing = false",
    "@State private var crystalCollected = false",
    ".onChange(of: allStepsComplete)",
    "triggerCrystalHarvest()",
    "ActionCrystalRewardSFX.play()",
    "if !crystalCollected",
    "crystalAbsorbing ? 0.16",
    "crystalCollected = true",
    ".animation(.spring(response: 0.82, dampingFraction: 0.82), value: routeVisualProgressFraction)",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing focus-step crystal harvest behavior: \(snippet)")
}

if text.contains("if allStepsComplete {\n            return 0.44") {
    fail("completed route must not stop the character at 44 percent")
}

print("PASS focus step crystal harvest")
