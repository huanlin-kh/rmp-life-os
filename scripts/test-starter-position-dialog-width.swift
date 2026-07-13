import Foundation

let path = "mylifeos/mylifeos/Views/HomeView.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

if text.contains("private func starterGuidePositionEntryDialog") {
    fail("starter position entry dialog should be removed")
}

if text.contains("Text(\"航向已经清晰\")") || text.contains("Text(\"开始定位当前位置\")") {
    fail("starter position entry dialog copy should be removed")
}

if !text.contains("consumePendingStarterGuidePositionEntryIfNeeded()") {
    fail("missing pending position-entry consumer")
}

if !text.contains("startStarterGuideStartingPointAI()") {
    fail("missing starting-point AI entry")
}

print("PASS starter position dialog removed")
