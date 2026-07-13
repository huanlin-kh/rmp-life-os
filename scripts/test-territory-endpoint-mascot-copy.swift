import Foundation

let path = "mylifeos/mylifeos/Views/TerritoryPlanningSetEndpointPage.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let required = [
    "这个目标有点大喔~",
    "我们先把它拆成 30-90 天内",
    "能看到的具体成果吧!",
    "static let mascotMaxWidthRatio: CGFloat = 0.58",
]

for snippet in required where !text.contains(snippet) {
    fail("missing expected endpoint mascot copy: \(snippet)")
}

let stale = "指挥官，先确定你要征服的山顶吧！"
if text.contains(stale) {
    fail("stale mascot copy is still present")
}

print("PASS territory endpoint mascot copy")
