import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const starterSource = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
const homeSource = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");
const blueprintSource = readFileSync("mylifeos/mylifeos/Views/BlueprintPageLayout.swift", "utf8");

function swiftFunctionBody(source: string, signature: string) {
  const start = source.indexOf(signature);
  expect(start).toBeGreaterThanOrEqual(0);
  const open = source.indexOf("{", start);
  let depth = 0;
  for (let index = open; index < source.length; index += 1) {
    if (source[index] === "{") depth += 1;
    if (source[index] === "}") depth -= 1;
    if (depth === 0) return source.slice(open + 1, index);
  }
  throw new Error(`Could not extract Swift function body for ${signature}`);
}

describe("starter guide position entry dialog", () => {
  it("hands confirmed completion to the Coordinator-backed planning flow", () => {
    expect(starterSource).toContain("let onRouteGenerated: () -> Void");
    expect(starterSource).toContain("onRouteGenerated: @escaping () -> Void");
    const activeStarter = starterSource.slice(0, starterSource.indexOf("struct LegacyStarterGuidePage"));
    expect(activeStarter).toContain("PlanningMockFlowContainer(onTodayActionConfirmed: onRouteGenerated)");
    expect(homeSource).toContain("onRouteGenerated: completeStarterGuideRouteGeneration");

    const completionBody = swiftFunctionBody(
      homeSource,
      "private func completeStarterGuideRouteGeneration()",
    );
    expect(completionBody).toContain("hasSeenStarterGuide = true");
    expect(completionBody).toContain("showingStarterGuide = false");
    expect(completionBody).toContain('openSecondaryPage(.blueprint, source: "starter_guide_completed")');
    expect(completionBody).not.toContain("startStarterGuideStartingPointAI()");

    const deferredBody = swiftFunctionBody(
      homeSource,
      "private func deferBeginnerExpeditionRouteGeneration()",
    );
    expect(deferredBody).not.toContain("pendingStarterGuidePositionEntryDialog");
  });

  it("removes the intermediate position-entry popup and its pending state", () => {
    expect(homeSource).not.toContain("pendingStarterGuidePositionEntryDialogKey");
    expect(homeSource).not.toContain("pendingStarterGuidePositionEntryDialog");
    expect(homeSource).not.toContain("consumePendingStarterGuidePositionEntryIfNeeded");
    expect(homeSource).not.toContain("starterGuidePositionEntryDialog(width:");
    expect(homeSource).not.toContain('Text("航向已经清晰")');
    expect(homeSource).not.toContain('Text("开始定位当前位置")');
    expect(homeSource).not.toContain("终点已确定");
    expect(homeSource).not.toContain("确认我的起点");

  });

  it("does not start a second Home-owned positioning flow", () => {
    expect(homeSource).not.toContain("private func beginStarterGuidePositioning()");
    expect(homeSource).not.toContain("startStarterGuideStartingPointAI");
    expect(homeSource).not.toContain("finishStartingPointPositioning");
    expect(homeSource).not.toContain("StartingPointAIService");
    expect(homeSource).not.toContain("starterGuidePositionEntryID:");
    expect(homeSource).not.toContain("onStarterGuidePositionEntryConsumed:");
  });

  it("keeps the legacy locate-position seam inert unless explicitly addressed", () => {
    expect(blueprintSource).toContain("var starterGuidePositionEntryID: UUID?");
    expect(blueprintSource).toContain("var onStarterGuidePositionEntryConsumed: () -> Void = {}");
    expect(blueprintSource).toContain(".task(id: starterGuidePositionEntryID)");

    const entryBody = swiftFunctionBody(
      blueprintSource,
      "private func presentStarterGuidePositionEntryIfNeeded()",
    );
    expect(entryBody).toContain("guard starterGuidePositionEntryID != nil else { return }");
    expect(entryBody).toContain("let store = ExpeditionBlueprintStore.shared");
    expect(entryBody).toContain("let snapshot = store.snapshot(for: .expedition)");
    expect(entryBody).toContain("guard !goal.isEmpty,");
    expect(entryBody).toContain("let decomposition = snapshot.goalDecomposition,");
    expect(entryBody).toContain("!decomposition.milestones.isEmpty");
    expect(entryBody).toContain("TerritoryPlanningDraft.from(snapshot: snapshot, territoryName: territoryName)");
    expect(entryBody).toContain("draft.specificGoal = goal");
    expect(entryBody).toContain("decomposition.milestones.enumerated().map");
    expect(entryBody).toContain("subtitle: milestone.completionCriteria");
    expect(entryBody).toContain("goals: milestone.evidence");
    expect(entryBody).toContain("planningFlowStep = .locatePosition");
    expect(entryBody).toContain("isPlanningFlowCoverShown = true");
    expect(entryBody).toContain("onStarterGuidePositionEntryConsumed()");
    expect(homeSource).not.toContain("starterGuidePositionEntryID = UUID()");
  });
});
