import Foundation

let path = "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "@State private var selectedIsland = 0",
    "TabView(selection: $selectedIsland)",
    ".tabViewStyle(.page(indexDisplayMode: .never))",
    "Image(\"myWorldOceanBackground\")",
    "Image(\"myWorldIsland\")",
    "firstIslandModules(scale: s)",
    "secondIslandModules(scale: s)",
    "islandPageDots(scale: s)",
    "displayModulePill(icon: \"\u{1F4DD}\", title: \"复盘\"",
    "displayModulePill(icon: \"⚔️\", title: \"竞技\"",
    ".frame(width: 8 * s, height: 8 * s)\n                        .frame(width: 44 * s, height: 44 * s)",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing island paging snippet: \(snippet)")
}

if text.contains("这是你正在创造的世界") {
    fail("stale subtitle must not leave text traces above the island")
}

if text.contains("islandBackdrop(") {
    fail("island paging must move the island layer, not a cropped background image")
}

print("PASS my world island paging")
