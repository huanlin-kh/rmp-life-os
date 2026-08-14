import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const admittedViews = [
  "HomeView.swift", "ActionPageLayout.swift", "GamePageContainer.swift",
  "CompanionTodaySessionPickerOverlay.swift", "CompanionReviewAdjustPickerOverlay.swift",
  "ActionFocusStepPage.swift", "ActionFocusStepChecklistPage.swift",
].map((name) => `mylifeos/mylifeos/Views/${name}`);

describe("MVP-T06 UserDefaults key guard", () => {
  test("removes admitted direct business writes from Views", () => {
    for (const path of admittedViews) {
      const source = readFileSync(path, "utf8");
      expect(source, path).not.toMatch(/UserDefaults\.standard\.set\([^\n]*forKey:\s*"(?:action_tasks_v2|action_preferred_main_task_id_v1|game_total_coins_v1|action_focus_daily_target_)/);
    }
  });

  test("centralizes the exact legacy business key policy", () => {
    const source = readFileSync("mylifeos/mylifeos/Application/Legacy/LegacyRuntimeBoundary.swift", "utf8");
    for (const key of ["action_tasks_v2", "action_preferred_main_task_id_v1", "game_total_coins_v1", "action_focus_daily_target_minutes_v1", "action_focus_daily_target_task_id_v1"]) {
      expect(source).toContain(`case ${key.replace(/_([a-z])/g, (_, c) => c.toUpperCase())} = "${key}"`);
    }
    expect(source).toContain("case unknownKey");
  });
});

describe("MVP-T12 Intent persistence guard", () => {
  test("keeps the unified Intent boundary free of direct UserDefaults access", () => {
    for (const path of [
      "mylifeos/mylifeos/Application/Intent/ApplicationIntentHandler.swift",
      "mylifeos/mylifeos/Application/Intent/ApplicationIntentSession.swift",
      "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift",
    ]) {
      expect(readFileSync(path, "utf8"), path).not.toContain("UserDefaults.standard");
    }
  });
});
