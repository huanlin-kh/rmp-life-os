import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T06 production target guard", () => {
  test("keeps Next.js outside Swift product composition", () => {
    const root = readFileSync("mylifeos/mylifeos/mylifeosApp.swift", "utf8");
    expect(root).not.toMatch(/Next|MockRepository|Fixture|Preview/);
    expect(root).toContain("ApplicationCompositionRoot.live()");
    expect(root.match(/ApplicationCompositionRoot\.live\(\)/g)).toHaveLength(1);
    expect(root).toContain(".environment(\\.applicationIntent, applicationCompositionRoot.intentRouter)");
    expect(root).not.toContain(".environment(\\.applicationAI");
  });

  test("keeps direct business dependencies outside the Exact T12 SwiftUI surfaces", () => {
    for (const name of [
      "BlueprintGoalAIResearchPage.swift", "BlueprintPageLayout.swift",
      "DragonLairTerritoryDetailPage.swift", "HomeView.swift", "InsightGoalSettingPage.swift",
      "SOPDetailView.swift", "TerritoryPlanningAIChatPage.swift",
      "TerritoryPlanningDeepDiagnosisPage.swift", "TerritoryPlanningPositionAnalysisChatPage.swift",
      "TerritoryPlanningQuickDirectionPage.swift", "TerritoryPlanningResultClarificationDeepPage.swift",
      "TerritoryPlanningSetSpecificGoalPage.swift", "ProblemArchiveWorkspacePage.swift",
      "ActionPageLayout.swift", "InsightPageLayout.swift", "GamePageContainer.swift",
    ]) {
      const source = readFileSync(`mylifeos/mylifeos/Views/${name}`, "utf8");
      expect(source, name).not.toContain("@Environment(\\.applicationAI)");
      expect(source, name).not.toMatch(/\bApplicationAICapability\s*\(/);
      expect(source, name).not.toMatch(/\bUserDefaultsProblemArchiveRepository\s*\(/);
      expect(source, name).not.toMatch(/\bVersionCommit\b/);
    }
  });

  test("keeps legacy View unreachable from production composition", () => {
    const source = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
    const active = source.slice(source.indexOf("struct StarterGuidePage"), source.indexOf("struct LegacyStarterGuidePage"));
    expect(active).toContain("PlanningMockFlowContainer");
    expect(source.match(/\bLegacyStarterGuidePage\b/g)).toHaveLength(1);
  });
});

describe("MVP-T13 production ViewState guard", () => {
  test("keeps safe ViewState behind the existing Application router", () => {
    const router = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift", "utf8");
    const state = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift", "utf8");
    expect(router).toContain("operationViewState");
    expect(state).not.toMatch(/UserDefaults\.standard|ModelContext\(|Repository\(/);
  });
});

describe("MVP-T14 production surface guard", () => {
  test("keeps representative production flows on the existing Intent entry", () => {
    for (const name of ["BasePageLayout.swift", "HonorHallPageLayout.swift", "MyPartnerPageLayout.swift"]) {
      const source = readFileSync(`mylifeos/mylifeos/Views/${name}`, "utf8");
      expect(source, name).toContain("@Environment(\\.applicationIntent)");
      expect(source, name).toContain("applicationIntent.productionFlowViewState");
      expect(source, name).not.toMatch(/UserDefaults\.standard|@AppStorage/);
    }
  });
});
