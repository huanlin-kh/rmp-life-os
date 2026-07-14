import { describe, expect, it } from "vitest";

import {
  formatHeatmapHours,
  inferTaskCategory,
  minutesByDayKey,
  summarizeCategory,
  timelineSorted,
} from "./focus-round-day-view-rules";

describe("FocusRoundDayViewRules", () => {
  it("infers categories from task titles with custom fallback", () => {
    expect(inferTaskCategory("准备提薪证据")).toBe("事业");
    expect(inferTaskCategory("陪孩子写作业")).toBe("家庭");
    expect(inferTaskCategory("和伴侣沟通一次")).toBe("情感");
    expect(inferTaskCategory("跑步30分钟")).toBe("健康");
    expect(inferTaskCategory("清理一个阻塞项")).toBe("自定义");
  });

  it("sorts timeline ascending by startedAt", () => {
    const items = [
      { id: "b", startedAt: 200, taskTitle: "后" },
      { id: "a", startedAt: 100, taskTitle: "先" },
    ];
    expect(timelineSorted(items).map((x) => x.id)).toEqual(["a", "b"]);
  });

  it("formats heatmap hours from minutes", () => {
    expect(formatHeatmapHours(0)).toBe("");
    expect(formatHeatmapHours(60)).toBe("1h");
    expect(formatHeatmapHours(156)).toBe("2.6h");
  });

  it("aggregates planned minutes by dayKey", () => {
    expect(
      minutesByDayKey([
        { dayKey: "2026-07-14", plannedMinutes: 60 },
        { dayKey: "2026-07-14", plannedMinutes: 30 },
        { dayKey: "2026-07-13", plannedMinutes: 90 },
      ]),
    ).toEqual({ "2026-07-14": 90, "2026-07-13": 90 });
  });

  it("summarizes category completion and duration", () => {
    const summary = summarizeCategory(
      [
        { taskTitle: "跑步", plannedMinutes: 30, settled: true, succeeded: true },
        { taskTitle: "跑步", plannedMinutes: 20, settled: true, succeeded: false },
        { taskTitle: "开会", plannedMinutes: 60, settled: false, succeeded: false },
      ],
      "健康",
    );
    expect(summary).toEqual({
      category: "健康",
      completedCount: 1,
      incompleteCount: 1,
      inProgressCount: 0,
      totalPlannedMinutes: 50,
      itemCount: 2,
    });
  });
});
