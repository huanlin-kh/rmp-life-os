import Foundation

let path = "mylifeos/mylifeos/Views/BlueprintPageLayout.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "@State private var mapScrollPage: Int? = 0",
    "territoryMainPage(width: w, height: h, scale: s, pageIndex: 0)",
    "territoryMainPage(width: w, height: h, scale: s, pageIndex: 1)",
    "private var onLifeStrategyPage: Bool { false }",
    "if UIImage(named: \"60f5\") != nil",
    ".accessibilityLabel(\"我的远征\")",
    "pageIndex == 0 ? activeSources : secondarySources",
    "mapScrollPage = pageIndex",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing expected blueprint map snippet: \(snippet)")
}

let staleSnippets = [
    "lifeStrategyPage(width: w, height: h, scale: s)\n                    .frame(width: w, height: h)",
    "if onLifeStrategyPage, UIImage(named: \"60f5\") != nil",
    "mapScrollPage = 1",
    "pageIndex == 0 ? BlueprintLifeStrategyMapZones.slots.map(\\.source) : activeSources",
]

for snippet in staleSnippets where text.contains(snippet) {
    fail("found stale blueprint map behavior: \(snippet)")
}

print("PASS blueprint map main page source checks")
