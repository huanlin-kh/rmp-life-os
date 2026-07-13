import Foundation

let pagePath = "mylifeos/mylifeos/Views/ActionFocusStepMapPage.swift"
let assetPath = "mylifeos/mylifeos/Assets.xcassets/6d4.imageset/Contents.json"
let pageText = try String(contentsOfFile: pagePath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

if !FileManager.default.fileExists(atPath: assetPath) {
    fail("missing 6d4 asset catalog entry")
}

let expectedBackground = #"static let bg = "6d4""#
if !pageText.contains(expectedBackground) {
    fail("ActionFocusStepMapPage background should use asset 6d4")
}

let requiredSnippets = [
    "static let refW: CGFloat = 853",
    "static let refH: CGFloat = 1844",
    "static let routeHeaderTop: CGFloat = 44",
    "static let islandAnchors: [(marker: CGPoint, callout: CGPoint)]",
    "CGPoint(x: 350, y: 1164)",
    "CGPoint(x: 350, y: 824)",
    "CGPoint(x: 350, y: 466)",
    "routeBackButton(fillScale: fs)",
    "routeMedal(stage: stage, fillScale: fs)",
    "stageCalloutPointer(fillScale: fs, isActive: stage.state == .active)",
    "active ? FSM.activeGold : FSM.lockedSilver",
    "Color(red: 1.00, green: 0.74, blue: 0.05)",
    "min(FSM.mapStageCount, max(0, completedStageCount))",
    "min(FSM.mapStageCount, max(0, displayFlagCount - 1))",
    "@State private var localCompletedFlagCount: Int = 0",
    "@State private var flagLightSFXPlayer: AVAudioPlayer?",
    "private var illuminatedFlagCount: Int",
    "private var nextPlayableFlagOrder: Int",
    "advanceOrSettleCurrentRound()",
    "playFlagLightSFX()",
    #"Bundle.main.url(forResource: "sx", withExtension: "mp3")"#,
    "withAnimation(.spring(response: 0.24, dampingFraction: 0.86))",
    "localCompletedFlagCount += 1",
    "illuminatedFlagCount >= FSM.mapStageCount ? \"结算本局\" : \"完成旗帜\"",
    "stage.order <= illuminatedFlagCount",
    "stage.order == nextPlayableFlagOrder ? .active : .locked",
    #"title: "本局进度""#,
    #"value: "\(illuminatedFlagCount)/\(FSM.mapStageCount)""#,
    ".lineLimit(2)",
    "static let mascotSize = CGSize(width: 136, height: 112)",
    "static let tipTop: CGFloat = 1506",
    "static let bottomSheetTop: CGFloat = 1662",
]

for snippet in requiredSnippets where !pageText.contains(snippet) {
    fail("missing pixel target snippet: \(snippet)")
}

let staleSnippets = [
    #"Text("🚩")"#,
    "static let refW: CGFloat = 473",
    #"Text("共 \(max(1, context.totalSteps)) 项清单 · \(FSM.mapStageCount) 个关键阶段 · \(FSM.mapStageCount) 面旗帜")"#,
    ".fill(FSM.focusBlue,",
    #"title: "本周进度""#,
    #"Text("回到专注")"#,
    "max(1, completedStageCount)",
    "case .done: return .completed",
    #"value: "\(roundDisplayProgressCount)/\(FSM.mapStageCount)""#,
    ".lineLimit(1)\n                        .minimumScaleFactor(0.78)"
]

for snippet in staleSnippets where pageText.contains(snippet) {
    fail("found stale map styling snippet: \(snippet)")
}

print("PASS action focus step map background and pixel layout")
