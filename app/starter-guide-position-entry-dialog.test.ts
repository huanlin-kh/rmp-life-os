import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const starterSource = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
const homeSource = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");
const blueprintSource = readFileSync("mylifeos/mylifeos/Views/BlueprintPageLayout.swift", "utf8");
const intentRouterSource = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift",
  "utf8",
);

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
  it("arms positioning only after the persisted route is confirmed by the user", () => {
    expect(starterSource).toContain("let onRouteGenerated: () -> Void");
    expect(starterSource).toContain("onRouteGenerated: @escaping () -> Void");
    expect(homeSource).toContain("onRouteGenerated: completeStarterGuideRouteGeneration");

    const publishBody = swiftFunctionBody(
      starterSource,
      "private func publishStarterGuideRoute(",
    );
    expect(publishBody).toContain("guard routePublishRequestID == requestID, !levels.isEmpty else { return }");
    expect(publishBody.indexOf("ExpeditionBlueprintStore.shared.setGeneratedLevels(levels, for: .expedition)"))
      .toBeLessThan(publishBody.indexOf("presentGrowthPathConfirmation("));
    expect(publishBody).not.toContain("onRouteGenerated()");

    const positioningBody = swiftFunctionBody(
      starterSource,
      "private func startPositioningFromGrowthPath()",
    );
    expect(positioningBody).toContain("guard currentStep == 5");
    expect(positioningBody).toContain("isStartingPositioning = true");
    expect(positioningBody).toContain("onRouteGenerated()");

    const completionBody = swiftFunctionBody(
      homeSource,
      "private func completeStarterGuideRouteGeneration()",
    );
    expect(completionBody).toContain("applicationIntent.updateLifecycleFlag(.pendingStarterGuidePositionEntry, value: false)");
    expect(completionBody).toContain("applicationIntent.updateLifecycleFlag(.starterGuideSeen, value: true)");
    expect(completionBody).toContain("showingStarterGuide = false");
    expect(completionBody).toContain("startStarterGuideStartingPointAI()");

    const deferredBody = swiftFunctionBody(
      homeSource,
      "private func deferBeginnerExpeditionRouteGeneration()",
    );
    expect(deferredBody).not.toContain("pendingStarterGuidePositionEntryDialog");
  });

  it("removes the intermediate position-entry popup and consumes any leftover pending state", () => {
    expect(homeSource).not.toContain("pendingStarterGuidePositionEntryDialogKey");
    expect(homeSource).not.toContain("@AppStorage");
    expect(intentRouterSource).toContain('static let pendingPositionEntry = "pendingStarterGuidePositionEntryDialogV1"');
    expect(intentRouterSource).toContain("pendingStarterGuidePositionEntry: defaults.bool(forKey: LifecycleKey.pendingPositionEntry)");
    expect(homeSource).toContain("consumePendingStarterGuidePositionEntryIfNeeded()");
    expect(homeSource).not.toContain("starterGuidePositionEntryDialog(width:");
    expect(homeSource).not.toContain('Text("航向已经清晰")');
    expect(homeSource).not.toContain('Text("开始定位当前位置")');
    expect(homeSource).not.toContain("终点已确定");
    expect(homeSource).not.toContain("确认我的起点");

    const consumeBody = swiftFunctionBody(
      homeSource,
      "private func consumePendingStarterGuidePositionEntryIfNeeded()",
    );
    expect(consumeBody).toContain("guard applicationIntent.lifecycleViewState.pendingStarterGuidePositionEntry else { return }");
    expect(consumeBody).toContain("applicationIntent.updateLifecycleFlag(.pendingStarterGuidePositionEntry, value: false)");
    expect(consumeBody).toContain("startStarterGuideStartingPointAI()");
  });

  it("starts the Starting Point AI before opening Blueprint", () => {
    expect(homeSource).not.toContain("private func beginStarterGuidePositioning()");

    const startBody = swiftFunctionBody(homeSource, "private func startStarterGuideStartingPointAI()");
    expect(startBody).toContain("applicationIntent.startingPointContext()");
    expect(startBody).not.toContain("ExpeditionBlueprintStore.shared");
    expect(intentRouterSource).toContain("let snapshot = ExpeditionBlueprintStore.shared.snapshot(for: .expedition)");
    expect(intentRouterSource).toContain("guard let decomposition = snapshot.goalDecomposition");
    expect(startBody).toContain("applicationIntent.startPositioning(");
    expect(startBody).not.toContain("applicationAI.startPositioning(");
    expect(startBody).not.toContain("StartingPointAIService().start(");
    expect(startBody).toContain('openSecondaryPage(.blueprint, source: "starter_guide_position_entry")');

    const finishBody = swiftFunctionBody(homeSource, "private func finishStartingPointPositioning(_ position: StartingPointCurrentPosition)");
    expect(finishBody).toContain("starterGuidePositionEntryID = UUID()");
    expect(finishBody).toContain('openSecondaryPage(.blueprint, source: "starter_guide_position_entry_ai_located")');
    expect(homeSource).toContain("starterGuidePositionEntryID: starterGuidePositionEntryID");
    expect(homeSource).toContain("onStarterGuidePositionEntryConsumed: { starterGuidePositionEntryID = nil }");
  });

  it("restores the persisted expedition goal and enters the existing locate-position page", () => {
    expect(blueprintSource).toContain("var starterGuidePositionEntryID: UUID?");
    expect(blueprintSource).toContain("var onStarterGuidePositionEntryConsumed: () -> Void = {}");
    expect(blueprintSource).toContain(".task(id: starterGuidePositionEntryID)");

    const entryBody = swiftFunctionBody(
      blueprintSource,
      "private func presentStarterGuidePositionEntryIfNeeded()",
    );
    expect(entryBody).toContain("guard starterGuidePositionEntryID != nil else { return }");
    expect(entryBody).toContain("let snapshot = applicationIntent.expeditionSnapshot(for: .expedition)");
    expect(entryBody).toContain("applicationIntent.expeditionDisplayName(for: .expedition)");
    expect(entryBody).not.toContain("ExpeditionBlueprintStore.shared");
    expect(intentRouterSource).toContain("func expeditionSnapshot(for source: TaskItemSource)");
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
  });
});
