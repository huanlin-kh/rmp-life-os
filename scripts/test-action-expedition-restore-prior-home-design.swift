import Foundation

let path = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift"
let layoutPath = "mylifeos/mylifeos/Views/ActionPageLayout.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)
let layoutText = try String(contentsOfFile: layoutPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    #"static let pageBg = "0Volu""#,
    "expeditionPageBackground",
    "Image(AEHR.pageBg)",
    #"Text("今日计划")"#,
    #"Text("\(completedTodayPlanCount) / \(todayPlanTargetCount)")"#,
    #"assetImage(AEHR.check, width: AEHR.fz(11, width: screenWidth), height: AEHR.fz(11, width: screenWidth))"#,
    #"static let check = ActionExpeditionHomeAssets.completionMark"#,
    "ActionExpeditionHomeAssets.completionMark",
    #"Text("查看今日复盘")"#,
    #"private var completedTodayPlanCount: Int"#,
    #"private var todayPlanTargetCount: Int"#,
    #"private var restoredTodayPlanItems: [PlanItem]"#,
    #"label: "行动胜率""#,
    "showWinRateDetailSheet",
    "winRateDetailRow(",
    "title: \"专注胜率\"",
    "title: \"契约胜率\"",
    "var focusWinRatePercent: Int",
    "var contractWinRatePercent: Int",
    "ActionWinRateRules.formattedWinRateDisplay(",
    "var actionWinRatePercent: Int",
    "var actionWinRateTotal: Int",
    #"label: "累计局数""#,
    #"label: "连续行动""#,
    #"value: "\(model.consecutiveRounds) 局""#,
    "var consecutiveRounds: Int",
    "showRoundHistorySheet",
    "showRoundDayCalendarSheet",
    "showConsecutiveRecordSheet",
    "showGrowthValueSheet",
    "roundHistorySheet",
    "roundDayCalendarSheet",
    "consecutiveRecordSheet",
    "growthValueSheet",
    #"Text("查看日期任务")"#,
    #"Text("今天的局")"#,
    #"dayActionChip("时间线""#,
    #"dayActionChip("分类""#,
    #"dayActionChip("复盘""#,
    #"Text("热力图")"#,
    "showFocusHeatmapSheet",
    "focusHeatmapSheet",
    "roundHistorySheet\n                .sheet(isPresented: $showRoundDayCalendarSheet",
    #"resourcePill(asset: AEHR.goldCrystal"#,
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing restored expedition home design snippet: \(snippet)")
}

let forbiddenSnippets = [
    #"static let pageBg = "0a34""#,
    #"static let pageBg = "d394""#,
    #"Text("主线目标")"#,
    #"Text("编辑")"#,
    #"Text("总进度")"#,
    #"Text("\(model.mainGoalProgressPercent)%")"#,
    #"Text("还需 \(model.crystalsRemaining) 枚晶石")"#,
    "mainGoalProgressBar",
    #"Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle.fill")"#,
]

for snippet in forbiddenSnippets where text.contains(snippet) {
    fail("old goal-card design should be removed for restored home: \(snippet)")
}

if !layoutText.contains("ActionExpeditionHomeAssets.completionMark") {
    fail("ActionPageLayout completed-task chip must use ActionExpeditionHomeAssets.completionMark")
}
if let overlayStart = layoutText.range(of: "private func completedTasksFloatingButtonOverlay"),
   let overlayEnd = layoutText.range(of: "private func cognitionMainlineToolbar", range: overlayStart.lowerBound..<layoutText.endIndex) {
    let overlayBody = String(layoutText[overlayStart.lowerBound..<overlayEnd.lowerBound])
    if overlayBody.contains(#"Text("✅")"#) {
        fail("completedTasksFloatingButtonOverlay must not use emoji checkmark")
    }
}

if !layoutText.contains("FocusRoundStatsStore.totalStartedCount()") {
    fail("home model must bind 累计局数 to FocusRoundStatsStore.totalStartedCount")
}
if !layoutText.contains("GrowthWinRateSummary.snapshot()") {
    fail("home model must use 7-day GrowthWinRateSummary")
}
if !layoutText.contains("FocusRoundStatsStore.consecutiveSuccessfulCount()") {
    fail("home model must bind 连续行动 to FocusRoundStatsStore.consecutiveSuccessfulCount")
}
if !layoutText.contains("FocusRoundStatsStore.roundHistory()") {
    fail("home model must bind round history for 累计局数 sheet")
}
if !layoutText.contains("FocusRoundStatsStore.highestConsecutiveSuccessfulCount()") {
    fail("home model must bind highest consecutive record sheet")
}
if !layoutText.contains("GrowthValueRules.effectiveMinutes(fromGrowthValue:") {
    fail("home model must bind effective action minutes for growth sheet")
}
if !layoutText.contains("recordFocusRoundSessionStartedIfNeeded()") {
    fail("formal start must increment 累计局数")
}
if !layoutText.contains("recordFocusRoundSettlementOutcome(succeeded:") {
    fail("settlement must update 连续行动 outcomes")
}
if !layoutText.contains("failedRouteNodeIndices: expeditionSemanticStateAuthority.snapshot.failedRouteNodeIndices") {
    fail("home route must bind failed nodes through semantic authority")
}
if !layoutText.contains("onSelectFirstStepTask: { apply in") {
    fail("first-step task selection must have a governed callback")
}
if !layoutText.contains("onSelectFirstStepDuration: { currentMinutes, apply in") {
    fail("first-step duration selection must have a governed callback")
}
if !layoutText.contains("onStartFocus: { engageAbyss, focusMinutes in") {
    fail("first-step start must carry abyss choice and exact duration")
}
if layoutText.contains("consecutiveDays: max(0, gameState.accumulatedActiveDays)") {
    fail("active days must not be labeled as consecutive focus rounds")
}

print("PASS action expedition restored prior home design")
