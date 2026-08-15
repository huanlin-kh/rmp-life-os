import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const paths = [
  "mylifeos/mylifeos/DeepFocus/ViewModels/DeepFocusAppSelectionViewModel.swift",
  "mylifeos/mylifeos/DeepFocus/ViewModels/DeepFocusFlowViewModel.swift",
  "mylifeos/mylifeos/DeepFocus/Views/DeepFocusAppSelectionView.swift",
  "mylifeos/mylifeos/DeepFocus/Views/DeepFocusFlowView.swift",
  ...[
    "ActionPageLayout", "BlueprintGoalAIResearchPage", "BlueprintPageLayout",
    "DragonLairTerritoryDetailPage", "GamePageContainer", "HomeView",
    "InsightGoalSettingPage", "InsightPageLayout", "InsightSOPTacticsAdjustView",
    "ProblemArchiveWorkspacePage", "SOPDetailView", "StarterGuidePage",
    "TerritoryPlanningAIChatPage", "TerritoryPlanningBlueprintGeneratedPage",
    "TerritoryPlanningBlueprintGeneratingPage", "TerritoryPlanningDeepDiagnosisPage",
    "TerritoryPlanningPositionAnalysisChatPage", "TerritoryPlanningQuickDirectionPage",
    "TerritoryPlanningResultClarificationDeepPage", "TerritoryPlanningSetSpecificGoalPage",
  ].map((name) => `mylifeos/mylifeos/Views/${name}.swift`),
];

describe("MVP-T13 SwiftUI safe ViewState architecture", () => {
  it.each(paths)("does not render raw technical errors in %s", (path) => {
    const source = readFileSync(path, "utf8");
    expect(source, path).not.toContain("localizedDescription");
    expect(source, path).not.toMatch(/Text\([^\n]*(?:error as NSError|debugDescription|stackTrace)/);
  });

  it("keeps one Application state/error authority behind the T12 router", () => {
    const router = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift", "utf8");
    const state = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift", "utf8");
    expect(router).toContain("operationViewState");
    expect(router).toContain("safeErrorMessage(for error: Error)");
    expect(state).toContain("final class ApplicationIntentViewState");
    expect(state).toContain("private(set) var state");
    expect(state).not.toContain("error.localizedDescription");
  });
});

describe("MVP-T14 safe production projection exception", () => {
  it("exposes immutable production projection without raw technical errors", () => {
    const state = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift", "utf8");
    const router = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift", "utf8");
    expect(state).toContain("struct ProductionFlowApplicationViewState: Equatable");
    expect(router).toContain("@Published private(set) var productionFlowViewState");
    expect(state).not.toContain("localizedDescription");
  });
});
