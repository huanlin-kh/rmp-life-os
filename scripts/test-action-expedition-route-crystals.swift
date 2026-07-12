import Foundation

let path = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippet = "private var activeRouteNodeCount: Int {\n        pathCrystalSpots.count\n    }"
guard text.contains(requiredSnippet) else {
    fail("route must render every crystal spot regardless of today's plan count")
}

let staleSnippet = "min(pathCrystalSpots.count, max(1, displayPlanItems.count))"
guard !text.contains(staleSnippet) else {
    fail("route crystal count must not be truncated by today's plan items")
}

print("PASS action expedition route crystals")
