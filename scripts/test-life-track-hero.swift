import Foundation

let path = "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

guard let start = text.range(of: "private func lifeTrackTopBar")?.lowerBound,
      let end = text.range(of: "private func lifeTrackOverview", range: start..<text.endIndex)?.lowerBound else {
    fail("life track hero functions not found")
}

let hero = String(text[start..<end])
let requiredSnippets = [
    "Image(\"4e1b\")",
    "Text(\"人生轨迹\")",
    "Text(\"记录时间，记录你的人生旅程\")",
    ".font(.system(size: 30 * s, weight: .black))",
    ".font(.system(size: 13 * s, weight: .medium))",
]

for snippet in requiredSnippets where !hero.contains(snippet) {
    fail("missing life track hero requirement: \(snippet)")
}

if hero.contains("Image(\"105fa\")") {
    fail("life track hero still uses the old image")
}

print("PASS life track hero")
