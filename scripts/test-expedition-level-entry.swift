import Foundation

let replicaPath = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift"
let layoutPath = "mylifeos/mylifeos/Views/ActionPageLayout.swift"
let replica = try String(contentsOfFile: replicaPath, encoding: .utf8)
let layout = try String(contentsOfFile: layoutPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

guard let headerStart = replica.range(of: "private var headerRow: some View"),
      let headerEnd = replica.range(of: "private var rankBadgeChip", range: headerStart.upperBound..<replica.endIndex)
else {
    fail("missing expedition header row")
}

let header = String(replica[headerStart.lowerBound..<headerEnd.lowerBound])

guard header.contains("Button(action: onOpenGrowth)") else {
    fail("expedition level header must call onOpenGrowth")
}

guard header.contains(".buttonStyle(AEHRPressStyle())") else {
    fail("expedition level header must use the existing press style")
}

guard header.contains("查看等级详情，当前 Lv.") else {
    fail("expedition level header must expose an accessibility label")
}

guard layout.contains("onOpenGrowth: {\n                    showLevelSystemPage = true") else {
    fail("onOpenGrowth must continue to present the full level system page")
}

print("PASS expedition level entry")
