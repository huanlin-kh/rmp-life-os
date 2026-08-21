import { readFileSync } from "node:fs";

import { describe, expect, it } from "vitest";

const layoutSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionPageLayout.swift",
  "utf8",
);
const homeSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift",
  "utf8",
);
const roundStatsSource = readFileSync(
  "mylifeos/mylifeos/Models/FocusRoundStatsRules.swift",
  "utf8",
);
const growthRulesSource = readFileSync(
  "mylifeos/mylifeos/Models/GrowthValueRules.swift",
  "utf8",
);
const intentRouterSource = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift",
  "utf8",
);

describe("action growth detail sheets", () => {
  it("binds expedition streaks to settled focus rounds rather than active days", () => {
    const modelStart = layoutSource.indexOf("private func expeditionRouteHomeModel(");
    const modelEnd = layoutSource.indexOf("private func expeditionRoutePlanItems", modelStart);
    const modelBody = layoutSource.slice(modelStart, modelEnd);

    expect(modelBody).toContain(
      "consecutiveRounds: applicationIntent.focusRoundViewState().consecutiveRounds",
    );
    expect(modelBody).toContain(
      "highestConsecutiveRounds: applicationIntent.focusRoundViewState().highestConsecutiveRounds",
    );
    expect(modelBody).not.toContain("FocusRoundStatsStore.");
    expect(intentRouterSource).toContain("consecutiveRounds: FocusRoundStatsStore.consecutiveSuccessfulCountForDisplay()");
    expect(intentRouterSource).toContain("highestConsecutiveRounds: FocusRoundStatsStore.highestConsecutiveSuccessfulCountForDisplay()");
    expect(modelBody).not.toContain("consecutiveDays:");
    expect(modelBody).not.toContain("consecutiveRounds: applicationIntent.actionGameState.accumulatedActiveDays");
  });

  it("persists round history and highest consecutive streak", () => {
    expect(roundStatsSource).toContain("struct FocusRoundHistoryItem");
    expect(roundStatsSource).toContain("highestConsecutiveSuccessfulRounds");
    expect(roundStatsSource).toContain("rankedConsecutiveStreaks");
    expect(roundStatsSource).toContain("struct FocusConsecutiveStreakRank");
    expect(roundStatsSource).toContain("🥇");
    expect(roundStatsSource).toContain("🥈");
    expect(roundStatsSource).toContain("🥉");
    expect(roundStatsSource).toContain("roundHistory(from events:");
    expect(roundStatsSource).toContain("taskTitle: String");
    expect(roundStatsSource).toContain("highestConsecutiveSuccessfulCount");
    expect(roundStatsSource).toContain("static func roundHistory(");
  });

  it("binds growth detail data in expedition home model", () => {
    expect(layoutSource).toContain("highestConsecutiveRounds: applicationIntent.focusRoundViewState().highestConsecutiveRounds");
    expect(layoutSource).toContain("consecutiveStreakRanks: applicationIntent.focusRoundViewState().consecutiveStreakRanks");
    expect(layoutSource).toContain("roundHistory: applicationIntent.focusRoundViewState().roundHistory");
    expect(layoutSource).not.toMatch(/FocusRoundStatsStore\.(?:highestConsecutiveSuccessfulCount|rankedConsecutiveStreaks|roundHistory)\(/);
    expect(intentRouterSource).toContain("consecutiveStreakRanks: FocusRoundStatsStore.rankedConsecutiveStreaksForDisplay()");
    expect(intentRouterSource).toContain("roundHistory: FocusRoundStatsStore.roundHistoryForDisplay()");
    expect(layoutSource).toContain(
      "effectiveActionMinutes: GrowthValueRules.effectiveMinutes(fromGrowthValue: GrowthValueStore.total())",
    );
    expect(layoutSource).toContain("taskTitle: activeFocusRoundTaskTitle()");
    expect(layoutSource).toContain("plannedMinutes: committedFocusPlanMinutes");
  });

  it("opens detail sheets from growth stats", () => {
    expect(homeSource).toContain("showRoundHistorySheet");
    expect(homeSource).toContain("showRoundDayCalendarSheet");
    expect(homeSource).toContain("showConsecutiveRecordSheet");
    expect(homeSource).toContain("showGrowthValueSheet");
    expect(homeSource).toContain("roundHistorySheet");
    expect(homeSource).toContain("roundDayCalendarSheet");
    expect(homeSource).toContain("consecutiveRecordSheet");
    expect(homeSource).toContain("growthValueSheet");
    expect(homeSource).toContain("Text(\"最高连续行动\")");
    expect(homeSource).toContain("consecutiveStreakRankRow");
    expect(homeSource).toContain("var consecutiveStreakRanks: [FocusConsecutiveStreakRank]");
    expect(homeSource).toContain("Text(\"代表你已完成：\")");
    expect(homeSource).toContain('Text("查看日期任务")');
    expect(homeSource).toContain('Text("今天的局")');
    expect(homeSource).toContain('dayActionChip("时间线"');
    expect(homeSource).toContain('dayActionChip("分类"');
    expect(homeSource).toContain('dayActionChip("复盘"');
    expect(homeSource).toContain('Text("热力图")');
    expect(homeSource).toContain("enum DayListMode");
    expect(homeSource).toContain("showFocusHeatmapSheet");
    expect(homeSource).toContain("showCategoryPicker");
    expect(homeSource).toContain("timelineRoundRow");
    expect(homeSource).toContain("FocusRoundDayViewRules.timelineSorted");
    expect(homeSource).toContain("FocusRoundDayViewRules.summarizeCategory");
    expect(homeSource).toContain("FocusRoundDayViewRules.formatHeatmapHours");
    expect(homeSource).toContain("focusHeatmapSheet");
    expect(roundStatsSource).toContain("let startedAt: TimeInterval");
    expect(roundStatsSource).toContain("startedAt: event.startedAt");
    // Nested presentation: calendar sheet must attach to roundHistorySheet content
    expect(homeSource).toMatch(
      /roundHistorySheet\s*\.sheet\(isPresented: \$showRoundDayCalendarSheet/,
    );
    expect(homeSource).toMatch(
      /\.sheet\(isPresented: \$showFocusHeatmapSheet\)[\s\S]*focusHeatmapSheet/,
    );
    // Calendar takes ~half the sheet height; day cells scale to fill that frame
    const calendarSheetStart = homeSource.indexOf("private var roundDayCalendarSheet");
    const calendarSheetBody = homeSource.slice(
      calendarSheetStart,
      homeSource.indexOf("private var dayRoundsDefaultList"),
    );
    expect(calendarSheetBody).toContain("geo.size.height * 0.5");
    expect(calendarSheetBody).toMatch(/\.frame\(height: calendarHeight\)/);
    expect(homeSource).toContain("dayFontSize");
    expect(homeSource).toContain("monthFontSize");
    expect(homeSource).toMatch(/AEHR\.fz\(32, width: screenWidth\)/);
    expect(homeSource).toMatch(/Circle\(\)\s*\.fill\(accent\)/);
    expect(homeSource).toContain("GrowthValueRules.formattedEffectiveActionDuration");
    expect(homeSource).toContain("var roundHistory: [FocusRoundHistoryItem]");
    expect(homeSource).toContain("var daysWithRounds: Set<String>");
    expect(homeSource).toContain("var highestConsecutiveRounds: Int");
    expect(homeSource).toContain("var effectiveActionMinutes: Int");
  });

  it("records concrete task titles for each round", () => {
    expect(layoutSource).toContain("patchFocusRoundTaskTitleIfNeeded()");
    expect(layoutSource).toContain("applicationIntent.patchFocusRoundTaskTitle(");
    expect(layoutSource).not.toContain("FocusRoundStatsStore.patchLatestSessionTaskTitle");
    expect(intentRouterSource).toContain("FocusRoundStatsStore.patchLatestSessionTaskTitle(title, plannedMinutes: plannedMinutes)");
    expect(layoutSource).toContain("taskTitle: title.isEmpty ? nil : title");
    expect(roundStatsSource).toContain("missingTaskTitleFallback");
    expect(roundStatsSource).toContain("isMissingTaskTitle");
    expect(roundStatsSource).toContain("roundHistory(\n        forDayKey");
    expect(layoutSource).toContain("daysWithRounds: applicationIntent.focusRoundViewState().daysWithRounds");
  });

  it("formats growth value duration for the detail sheet", () => {
    expect(growthRulesSource).toContain("formattedEffectiveActionDuration");
    expect(growthRulesSource).toContain("effectiveMinutes(fromGrowthValue");
    const growthSheetStart = homeSource.indexOf("private var growthValueSheet");
    const growthSheetBody = homeSource.slice(
      growthSheetStart,
      homeSource.indexOf("private func growthDetailDismissButton"),
    );
    expect(growthSheetBody).toContain("let heroFontSize = AEHR.fz(34, width: screenWidth)");
    expect(growthSheetBody).toContain('Text("成长值 \\(liveGrowthValue)")');
    expect(growthSheetBody).toContain(".font(.system(size: heroFontSize, weight: .black))");
    expect(growthSheetBody).toContain('Text("\\(durationLabel)有效行动")');
    expect(growthSheetBody).toContain(
      "RoundedRectangle(cornerRadius: AEHR.pt(16, width: screenWidth), style: .continuous)",
    );
  });
});
