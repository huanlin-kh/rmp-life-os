import Foundation

let path = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "let display = rankDisplay(forRankIndex: model.rankIndex)",
    "Text(display.title)",
    ".accessibilityLabel(\"打开段位详情，当前段位：\\(display.title)\")",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing action expedition rank label: \(snippet)")
}

print("PASS action expedition rank label")
