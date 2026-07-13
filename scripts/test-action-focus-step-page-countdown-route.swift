import Foundation

let path = "mylifeos/mylifeos/Views/ActionFocusStepPage.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "static let focusCountdownSeconds: Int = 15 * 60",
    "Text(formattedCountdown(remainingFocusSeconds))",
    "private var remainingFocusSeconds: Int",
    "max(0, FSE.focusCountdownSeconds - elapsedSeconds)",
    #"static let routeStone = "494""#,
    #"static let routeCompleteFlag = "6b7""#,
    #"static let routeCrystal = "2b0""#,
    "private var routeVisualProgressFraction: CGFloat",
    "private func focusRouteStonePath(fillScale fs: CGFloat) -> some View",
    "private func focusRouteStoneNode(index: Int, fillScale fs: CGFloat) -> some View",
    "Image(FSE.routeStone)",
    "Image(FSE.routeCrystal)",
    "Image(systemName: \"checkmark\")",
    "ForEach(0..<FSE.routeNodeCount, id: \\.self)",
    "focusRouteCharacter(fillScale: fs)",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing focus countdown/stone route snippet: \(snippet)")
}

let staleSnippets = [
    "Text(formattedElapsed(elapsedSeconds))",
    "private func focusRouteProgressBar(fillScale fs: CGFloat) -> some View",
    "Capsule(style: .continuous)\n                    .fill(Color.black.opacity(0.42))",
    "Image(systemName: \"checkmark.circle.fill\")",
    "Image(systemName: \"diamond.fill\")",
    #"static let routeCharacter = "587f""#,
]

for snippet in staleSnippets where text.contains(snippet) {
    fail("found stale focus route/countup snippet: \(snippet)")
}

print("PASS action focus step countdown and stone route")
