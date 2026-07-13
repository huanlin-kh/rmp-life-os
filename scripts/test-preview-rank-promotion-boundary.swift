import Foundation

let path = "mylifeos/mylifeos/Views/ActionPageLayout.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

guard let start = text.range(of: "private func oneTapPromoteMajorRankForPreview()"),
      let end = text.range(of: "private func oneTapPromoteSubTierForPreview()", range: start.upperBound..<text.endIndex)
else {
    fail("missing preview major-rank promotion function")
}

let function = String(text[start.lowerBound..<end.lowerBound])

guard function.contains("let targetRankIndex = min(toMajor * subTierCount, totalRankLevels() - 1)") else {
    fail("preview promotion must target the next major tier")
}

guard function.contains("gameState.rankIndex = targetRankIndex") else {
    fail("preview promotion must commit the target major rank")
}

guard function.contains("rankPromotionCelebrationContext = ActionRankPromotionCelebrationContext(") else {
    fail("preview promotion must present a fresh promotion event payload")
}

if function.contains("flow = .promotionCelebrate") {
    fail("preview promotion must not use the reset-prone inline promotion flow")
}

guard text.contains("onPromoteMajorRankForDebug") else {
    fail("expedition home must expose the major-rank promotion intent")
}

print("PASS preview major rank promotion boundary")
