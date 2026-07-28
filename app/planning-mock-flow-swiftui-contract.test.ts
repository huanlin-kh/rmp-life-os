// @vitest-environment node

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

import { describe, expect, test } from "vitest";

const repoRoot = fileURLToPath(new URL("../", import.meta.url));
const viewRoot = join(repoRoot, "mylifeos/mylifeos/Views/PlanningMockFlow");

const pages = [
  ["PlanningMockGoalInputPage.swift", "PlanningMockGoalInputPresentation"],
  ["PlanningMockGoalUnderstandingPage.swift", "PlanningMockGoalUnderstandingPresentation"],
  ["PlanningMockStageSelectionPage.swift", "PlanningMockStageSelectionPresentation"],
  ["PlanningMockPositionFollowUpPage.swift", "PlanningMockPositionFollowUpPresentation"],
  ["PlanningMockQuestGenerationPage.swift", "PlanningMockQuestGenerationPresentation"],
  ["PlanningMockCurrentQuestPage.swift", "PlanningMockCurrentQuestPresentation"],
  ["PlanningMockMilestonesPage.swift", "PlanningMockMilestonesPresentation"],
  ["PlanningMockStepsPage.swift", "PlanningMockStepsPresentation"],
  ["PlanningMockTodayActionPage.swift", "PlanningMockTodayActionPresentation"],
] as const;

describe("Planning Mock Flow SwiftUI source contract", () => {
  test.each(pages)("%s accepts only %s plus callbacks", (file, dto) => {
    const source = readFileSync(join(viewRoot, file), "utf8");
    expect(source).toContain(`let presentation: ${dto}`);
    expect(source).not.toMatch(/PlanningContractAggregate|PlanningMockGenerating|PlanningAggregateRepository/);
    expect(source).not.toMatch(/上架 RMP Life OS|收集20条跨领域失败案例/);
  });

  test("routes all actions through the Coordinator and contains no infrastructure", () => {
    const files = ["PlanningMockFlowContainer.swift", "PlanningMockFlowSharedViews.swift", ...pages.map(([file]) => file)];
    const source = files.map((file) => readFileSync(join(viewRoot, file), "utf8")).join("\n");

    expect(source).toContain("coordinator.send(");
    expect(source).toContain("switch coordinator.viewState.presentation");
    expect(source).not.toMatch(/PlanningFileRepository|FileManager|UserDefaults|SwiftData|URLSession/);
    expect(source).not.toMatch(/PathStagePlanningAIService|StartingPointAIService|TerritoryPlanning\w*AIService/);
    expect(source).not.toMatch(/\.status\s*=|aggregateVersion\s*=/);
    expect(source).not.toContain("asyncAfter");
  });
});
