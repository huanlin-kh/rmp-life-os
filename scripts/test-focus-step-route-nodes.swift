import Foundation

let path = "mylifeos/mylifeos/Views/ActionFocusStepPage.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "static let routeCrystal = \"2b05\"",
    "static let routeNodeSize: CGFloat = 78",
    "private var routeStepNodeCount: Int {",
    "max(0, context.totalSteps - 1)",
    "private var routeNodeCount: Int {",
    "routeStepNodeCount + 1",
    "ForEach(0..<routeNodeCount",
    "index == routeNodeCount - 1",
    "CGFloat(index + 1) / CGFloat(max(1, context.totalSteps))",
    "if index == routeNodeCount - 1",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing focus-step route node requirement: \(snippet)")
}

if text.contains("static let routeNodeCount = 5") {
    fail("focus-step route node count must not be fixed at five")
}

if text.contains("private var routeStepNodeCount: Int {\n        max(1, context.totalSteps)") {
    fail("a one-step route must not force a stone node")
}

print("PASS focus step route nodes")
