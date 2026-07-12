import Foundation

let path = "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "private let sedimentBoardTextScale: CGFloat = 1.18",
    "42 * s * sedimentBoardTextScale",
    "24 * s * sedimentBoardTextScale",
    "19 * s * sedimentBoardTextScale",
    "26 * s * sedimentBoardTextScale",
    "22 * s * sedimentBoardTextScale",
    "17 * s * sedimentBoardTextScale",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing sediment board text scaling: \(snippet)")
}

print("PASS sediment board text scale")
