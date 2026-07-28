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

describe("action growth detail sheets", () => {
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
    expect(layoutSource).toContain("highestConsecutiveRounds: FocusRoundStatsStore.highestConsecutiveSuccessfulCount()");
    expect(layoutSource).toContain("consecutiveStreakRanks: FocusRoundStatsStore.rankedConsecutiveStreaks()");
    expect(layoutSource).toContain("roundHistory: FocusRoundStatsStore.roundHistory()");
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
    expect(homeSource).toContain('static let consecutiveRecordBadge = "ab"');
    expect(homeSource).toContain("AEHR.consecutiveRecordBadge");
    expect(homeSource).toContain("consecutiveStreakRankRow");
    expect(homeSource).toContain("var consecutiveStreakRanks: [FocusConsecutiveStreakRank]");
    expect(homeSource).toContain("Text(\"代表你已完成：\")");
    expect(homeSource).toContain('static let growthValueBadge = "b31"');
    expect(homeSource).toContain("AEHR.growthValueBadge");
    expect(homeSource).toContain('Text("查看日期任务")');
    expect(homeSource).toContain('Text("今天的局")');
    expect(homeSource).toContain('dayActionChip("时间线"');
    expect(homeSource).toContain('dayActionChip("分类"');
    expect(homeSource).toContain('dayActionChip("复盘"');
    expect(homeSource).toContain("case .review");
    expect(homeSource).toContain("isReviewMode");
    expect(homeSource).toContain("dayRoundsReviewSourceList");
    expect(homeSource).toContain('Text("当日专注时长来源")');
    expect(homeSource).toContain("heatmapDurationSourceRow");
    expect(homeSource).toContain("enum DayListMode");
    expect(homeSource).toContain("showCategoryPicker");
    expect(homeSource).toContain("timelineRoundRow");
    expect(homeSource).toContain("FocusRoundDayViewRules.timelineSorted");
    expect(homeSource).toContain("FocusRoundDayViewRules.summarizeCategory");
    expect(homeSource).toContain("FocusRoundDayViewRules.formatHeatmapHours");
    expect(homeSource).toContain("FocusRoundDayViewRules.completedFocusMinutesByDayKey");
    expect(homeSource).toContain("FocusRoundDayViewRules.completedFocusSources");
    // 日期任务列表/时间线只展示已完成局，不展示未完成。
    expect(homeSource).toContain(
      "FocusRoundDayViewRules.timelineSorted(selectedDayCompletedFocusRounds)",
    );
    expect(homeSource).toContain("ForEach(selectedDayCompletedFocusRounds)");
    expect(homeSource).toContain("这一天没有已完成的专注局");
    expect(homeSource).toContain(
      'Text("\\(dayLabel) · \\(selectedDayCompletedFocusRounds.count) 局")',
    );
    expect(roundStatsSource).toContain("let startedAt: TimeInterval");
    expect(roundStatsSource).toContain("startedAt: event.startedAt");
    // Nested presentation: calendar sheet must attach to roundHistorySheet content
    expect(homeSource).toMatch(
      /roundHistorySheet\s*\.sheet\(isPresented: \$showRoundDayCalendarSheet/,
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
    // 复盘热力图日期数字须与时间线日历同一 dayFontSize，禁止单独用更小字号。
    const calendarStart = homeSource.indexOf("private var roundMonthCalendar");
    const calendarBody = homeSource.slice(
      calendarStart,
      homeSource.indexOf("private struct RoundCalendarDayCell"),
    );
    expect(calendarBody).toContain("if isReviewMode");
    expect(calendarBody).toMatch(
      /if isReviewMode \{[\s\S]*?Text\("\\\(cell\.day\)"\)[\s\S]*?size: dayFontSize/,
    );
    expect(calendarBody).not.toMatch(
      /if isReviewMode \{[\s\S]*?Text\("\\\(cell\.day\)"\)[\s\S]*?AEHR\.fz\(15, width: screenWidth\)/,
    );
  });

  it("records concrete task titles for each round", () => {
    expect(layoutSource).toContain("patchFocusRoundTaskTitleIfNeeded()");
    expect(layoutSource).toContain("FocusRoundStatsStore.patchLatestSessionTaskTitle");
    expect(layoutSource).toContain("taskTitle: title.isEmpty ? nil : title");
    expect(roundStatsSource).toContain("missingTaskTitleFallback");
    expect(roundStatsSource).toContain("isMissingTaskTitle");
    expect(roundStatsSource).toContain("roundHistory(\n        forDayKey");
    expect(layoutSource).toContain("daysWithRounds: FocusRoundStatsStore.daysWithRounds()");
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
    expect(growthSheetBody).toContain("AEHR.growthValueBadge");
    expect(growthSheetBody).toContain(
      "RoundedRectangle(cornerRadius: AEHR.pt(16, width: screenWidth), style: .continuous)",
    );
    // b31 sits to the right of the duration hero line.
    const durationLine = growthSheetBody.indexOf('Text("\\(durationLabel)有效行动")');
    const badgeAfterDuration = growthSheetBody.indexOf("AEHR.growthValueBadge", durationLine);
    expect(badgeAfterDuration).toBeGreaterThan(durationLine);
  });

  it("shows round status badges 0002 completed and 11cd unfinished on history rows", () => {
    expect(homeSource).toContain('static let roundStatusCompleted = "0002"');
    expect(homeSource).toContain('static let roundStatusUnfinished = "11cd"');
    const rowStart = homeSource.indexOf("private func roundHistoryRow");
    const rowBody = homeSource.slice(
      rowStart,
      homeSource.indexOf("private var consecutiveRecordSheet"),
    );
    expect(rowBody).toContain("AEHR.roundStatusCompleted");
    expect(rowBody).toContain("AEHR.roundStatusUnfinished");
    expect(rowBody).toContain('item.statusLabel == "完成"');
    expect(rowBody).toContain('item.statusLabel == "未完成"');
  });
});
