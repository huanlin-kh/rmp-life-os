import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const router = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift", "utf8",
);
const viewState = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift", "utf8",
);

describe("MVP-T14 business-equivalence preservation", () => {
  test("keeps the accepted persistence keys behind an immutable Application projection", () => {
    const keys = [
      "game_total_coins_v1", "game_gems_v1", "base_display_name_v1",
      "action_tasks_v2", "cottage_decoration_layout_v1", "cottage_level_v1",
      "partner_hunger_value_v1", "partner_hunger_last_update_ts_v1",
      "partner_last_feed_ts_v1", "partner_confide_count_today_v1",
      "insightTamingMonsters.v1", "user_total_focus_seconds_v1",
      "user_total_focus_minutes_v1", "game_milestone_certificates_v2",
    ];
    for (const key of keys) expect(router, key).toContain(key);
    expect(viewState).toContain("struct ProductionFlowApplicationViewState");
    expect(router).toContain("@Published private(set) var productionFlowViewState");
  });

  test("owns the remaining write operations in the existing Router", () => {
    for (const method of [
      "saveCottageDecorationLayout", "feedCompanion", "recordCompanionConfide",
      "saveHonorTasks", "saveHonorCertificates", "saveHonorFocusTrendHours",
    ]) {
      expect(router).toContain(`func ${method}`);
    }
    expect(router).toContain("var legacyChildViewProjection: ApplicationCognitionIntentBoundary");
  });
});
