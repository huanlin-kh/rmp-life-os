import Foundation

let supportPath = "mylifeos/mylifeos/Support/PlayerLevelUpSFX.swift"
let layoutPath = "mylifeos/mylifeos/Views/ActionPageLayout.swift"
let projectPath = "mylifeos/mylifeos.xcodeproj/project.pbxproj"
let audioPath = "mylifeos/mylifeos/shenxiao1.mp3"

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

guard FileManager.default.fileExists(atPath: audioPath) else {
    fail("missing shenxiao1.mp3")
}

guard FileManager.default.fileExists(atPath: supportPath) else {
    fail("missing PlayerLevelUpSFX support type")
}

let support = try String(contentsOfFile: supportPath, encoding: .utf8)
guard support.contains("enum PlayerLevelUpSFX"),
      support.contains("static func play()"),
      support.contains("forResource: \"shenxiao1\""),
      support.contains("private static var player: AVAudioPlayer?")
else {
    fail("PlayerLevelUpSFX must own and play shenxiao1.mp3")
}

let layout = try String(contentsOfFile: layoutPath, encoding: .utf8)
guard let handlerStart = layout.range(of: "private func handleLevelUp(from oldLevel: Int, to newLevel: Int, xpGainForDisplay: Int)"),
      let handlerEnd = layout.range(of: "private func", range: handlerStart.upperBound..<layout.endIndex)
else {
    fail("missing level-up single entry point")
}

let handler = String(layout[handlerStart.lowerBound..<handlerEnd.lowerBound])
guard handler.contains("guard newLevel > oldLevel else { return }") else {
    fail("level-up sound must be guarded by a real upward transition")
}
guard handler.components(separatedBy: "PlayerLevelUpSFX.play()").count - 1 == 1 else {
    fail("level-up single entry point must play sound exactly once")
}

let project = try String(contentsOfFile: projectPath, encoding: .utf8)
guard let monitorExceptionsStart = project.range(of: "/* Exceptions for \"mylifeos\" folder in \"DeepFocusMonitor\" target */"),
      let monitorExceptionsEnd = project.range(of: "};", range: monitorExceptionsStart.upperBound..<project.endIndex)
else {
    fail("missing monitor target membership declaration")
}

let monitorExceptions = String(project[monitorExceptionsStart.lowerBound..<monitorExceptionsEnd.upperBound])
guard monitorExceptions.contains("shenxiao1.mp3") else {
    fail("monitor extension must exclude shenxiao1.mp3")
}

print("PASS player level-up sfx")
