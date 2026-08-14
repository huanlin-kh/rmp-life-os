import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T06 AI boundary guard", () => {
  test("keeps active Starter Guide on Coordinator and makes legacy AI body unavailable", () => {
    const source = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
    const active = source.slice(source.indexOf("struct StarterGuidePage"), source.indexOf("struct LegacyStarterGuidePage"));
    expect(active).toContain("PlanningMockFlowContainer");
    expect(active).not.toMatch(/AIService\s*\(|AIProvider\s*\(/);
    expect(source.match(/\bLegacyStarterGuidePage\b/g)).toHaveLength(1);
    expect(source).toContain("struct LegacyStarterGuidePage");
  });
});

describe("MVP-T12 AI entry guard", () => {
  test("exposes only ApplicationIntentRouter to active SwiftUI AI surfaces", () => {
    for (const name of [
      "BlueprintGoalAIResearchPage.swift", "HomeView.swift", "InsightGoalSettingPage.swift",
      "TerritoryPlanningAIChatPage.swift", "TerritoryPlanningDeepDiagnosisPage.swift",
      "TerritoryPlanningPositionAnalysisChatPage.swift", "TerritoryPlanningQuickDirectionPage.swift",
      "TerritoryPlanningResultClarificationDeepPage.swift", "TerritoryPlanningSetSpecificGoalPage.swift",
    ]) {
      const source = readFileSync(`mylifeos/mylifeos/Views/${name}`, "utf8");
      expect(source, name).toContain("@Environment(\\.applicationIntent)");
      expect(source, name).not.toContain("@Environment(\\.applicationAI)");
    }
  });
});
