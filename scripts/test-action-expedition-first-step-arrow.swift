import Foundation

let path = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "firstStepHintOverlay(viewHeight: viewHeight)",
    "@State private var firstStepHintBreath = false",
    "Text(\"开启你的第一步\")",
    "Image(systemName: \"arrow.down.left\")",
    "Color(red: 1, green: 0.12, blue: 0.08)",
    "firstStepHintBreath ? 1.06 : 0.94",
    "repeatForever(autoreverses: true)",
    "let target = characterPosition(viewHeight: viewHeight)",
    "static let routeCharacterWidthScale: CGFloat = 3.10",
    "static let routeCharacterHeightScale: CGFloat = 2.20",
    "(0.538, 0.604, 44, 60)",
    "(0.642, 0.560, 44, 60)",
    "(0.517, 0.532, 43, 58)",
    "(0.419, 0.506, 43, 58)",
    "(0.325, 0.443, 43, 58)",
    "(0.463, 0.424, 43, 58)",
    "(0.548, 0.372, 43, 58)",
    "(0.421, 0.322, 42, 56)",
    "(0.578, 0.283, 42, 56)",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing expected first-step arrow snippet: \(snippet)")
}

let forbiddenRouteSnippets = [
    "(0.432, 0.609",
    "(0.537, 0.592",
    "(0.609, 0.572",
    "(0.650, 0.538",
    "(0.518, 0.510",
    "(0.412, 0.489",
    "(0.345, 0.437",
    "(0.468, 0.405",
    "(0.547, 0.360",
    "(0.441, 0.316",
    "(0.566, 0.294",
    "(0.381, 0.597",
    "(0.599, 0.506",
    "(0.460, 0.440",
    "(0.604, 0.374",
    "(0.442, 0.593",
    "(0.590, 0.515",
    "(0.457, 0.444",
    "(0.600, 0.388",
    "(0.414, 0.602, 52, 70)",
    "(0.514, 0.589, 52, 70)",
    "(0.626, 0.536, 50, 68)",
    "(0.414, 0.602, 44, 60)",
    "(0.514, 0.589, 44, 60)",
    "(0.626, 0.536, 43, 58)",
    "(0.500, 0.518, 43, 58)",
    "(0.392, 0.485, 43, 58)",
    "(0.404, 0.399, 43, 58)",
    "(0.543, 0.355, 43, 58)",
    "(0.424, 0.318, 42, 56)",
    "(0.552, 0.292, 42, 56)",
    "static let routeCharacterWidthScale: CGFloat = 2.55",
    "static let routeCharacterHeightScale: CGFloat = 1.82",
    "0Volu 底图红框标注",
]

for snippet in forbiddenRouteSnippets where text.contains(snippet) {
    fail("old route crystal placement should be removed: \(snippet)")
}

let characterIndex = text.range(of: "pathCharacterMarker(viewHeight: viewHeight)")?.lowerBound
let hintIndex = text.range(of: "firstStepHintOverlay(viewHeight: viewHeight)")?.lowerBound

if let characterIndex, let hintIndex {
    if hintIndex < characterIndex {
        fail("first-step arrow should render after the character so it stays visible")
    }
} else {
    fail("could not find render order for character and first-step arrow")
}

let overlayRange = text.range(of: "private func firstStepHintOverlay") ?? text.startIndex..<text.endIndex
let overlayText = String(text[overlayRange.lowerBound...])
let arrowIndex = overlayText.range(of: "Image(systemName: \"arrow.down.left\")")?.lowerBound
let labelIndex = overlayText.range(of: "Text(\"开启你的第一步\")")?.lowerBound

if let arrowIndex, let labelIndex {
    if labelIndex < arrowIndex {
        fail("first-step label should be on the right side of the arrow")
    }
} else {
    fail("could not find first-step arrow and label order")
}

print("PASS action expedition first-step arrow")
