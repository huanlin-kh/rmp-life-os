import Foundation

let homePath = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift"
let tabsPath = "mylifeos/mylifeos/Models/ExpeditionModels.swift"
let homeText = try String(contentsOfFile: homePath, encoding: .utf8)
let tabsText = try String(contentsOfFile: tabsPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let forbiddenHomeSnippets = [
    "winRatePill()",
    "private func winRatePill() -> some View",
    #"Text("🏆")"#,
    #"resourcePill(asset: AEHR.energyCrystal"#,
    #"label: "能量""#,
    #"growthStat(asset: AEHR.growthFlag, w: 56, h: 64, label: "累计晶石""#,
    "displayedTotalCrystals",
]

for snippet in forbiddenHomeSnippets where homeText.contains(snippet) {
    fail("action expedition home should not render win-rate UI: \(snippet)")
}

let requiredHomeSnippets = [
    "resourcePill(asset: AEHR.goldCrystal",
    #"growthStat(asset: AEHR.growthFlag, w: 56, h: 64, label: "行动胜率", value: "0%")"#,
]

for snippet in requiredHomeSnippets where !homeText.contains(snippet) {
    fail("missing action expedition resource snippet: \(snippet)")
}

guard let actionCase = tabsText.range(of: #"case .action: return "0Volu""#) else {
    fail("Action tab full-screen background should use 0Volu")
}

let backgroundFunctionStart = tabsText.range(of: "var fullScreenBackgroundAssetName: String")?.lowerBound ?? tabsText.startIndex
if actionCase.lowerBound < backgroundFunctionStart {
    fail("0Volu action background must be configured in fullScreenBackgroundAssetName")
}

print("PASS action expedition background and top resources")
