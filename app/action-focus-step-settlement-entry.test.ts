import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const focusStepSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionFocusStepPage.swift",
  "utf8",
);

const actionPageSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionPageLayout.swift",
  "utf8",
);

const checklistSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionFocusStepChecklistPage.swift",
  "utf8",
);

const rewardSfxSource = readFileSync(
  "mylifeos/mylifeos/Support/ActionCrystalRewardSFX.swift",
  "utf8",
);

describe("Action focus step settlement entry", () => {
  it("renders focus-step progress as a walking progress bar instead of boxed route nodes", () => {
    expect(focusStepSource).toContain("static let routeWalker = \"587f\"");
    expect(focusStepSource).not.toContain("static let routeWalker = \"c0fa\"");
    expect(focusStepSource).toContain("focusRouteLayer(fillScale: fillScale)");
    expect(focusStepSource).toContain("focusRouteStonePath(fillScale: fs)");
    expect(focusStepSource).toContain("focusRouteCharacter(fillScale: fs)");
    expect(focusStepSource).toContain("private var routeProgressFraction: CGFloat");
    expect(focusStepSource).toContain("private func focusRouteStonePath(fillScale fs: CGFloat)");
    expect(focusStepSource).toContain("private func focusRouteCharacter(fillScale fs: CGFloat)");
    expect(focusStepSource).toContain("private func focusRouteCharacterTarget(fillScale fs: CGFloat)");
    expect(focusStepSource).toContain("static let routeProgressStartX: CGFloat = 62");
    expect(focusStepSource).toContain("static let routeProgressWidth: CGFloat = 354");
    expect(focusStepSource).toContain("static let routeProgressHeight: CGFloat = 8");
    expect(focusStepSource).toContain("static let routeCenterY: CGFloat = 786");
    expect(focusStepSource).toContain("static let routeCharacterSize = CGSize(width: 84, height: 128)");
    expect(focusStepSource).toContain("let completed = CGFloat(effectiveCompletedStepIndices.count)");
    expect(focusStepSource).toContain("let progress = completed / total");
    expect(focusStepSource).not.toContain("let walking = (completed + 0.5) / total");
    expect(focusStepSource).toContain("let x = FSE.pt(FSE.routeProgressStartX + FSE.routeProgressWidth * min(max(progress, 0), 1), scale: fs)");

    expect(focusStepSource).not.toContain("static let pit = \"155e\"");
    expect(focusStepSource).not.toContain("FocusSoilPitAssetView");
    expect(focusStepSource).not.toContain("soilPitsRow(fillScale:");
    expect(focusStepSource).not.toContain("FocusRouteNodeAssetView");
    expect(focusStepSource).not.toContain("focusRouteNodeButton(");
    expect(focusStepSource).not.toContain("focusRouteNodeAsset(");
  });

  it("keeps both completed-state CTAs wired to settlement", () => {
    expect(focusStepSource).toContain("点按完成并进入结算");
    expect(focusStepSource).toContain("private func sessionCompleteButton");
    expect(focusStepSource).toContain("private var canEnterSettlement: Bool");
    expect(focusStepSource).toMatch(
      /if allStepsComplete \{\s+guard canEnterSettlement else \{ return \}\s+onEnterSettlement\(elapsedSeconds\)\s+\} else \{/,
    );
    expect(focusStepSource).toMatch(
      /private func sessionCompleteButton[\s\S]*?return Button \{\s+guard enabled else \{ return \}\s+onEnterSettlement\(elapsedSeconds\)\s+\} label: \{/,
    );

    const completeButton = focusStepSource.match(
      /private func sessionCompleteButton[\s\S]*?\n    \}/,
    )?.[0];
    expect(completeButton).toBeDefined();
    expect(completeButton).toContain(".disabled(!enabled)");
  });

  it("prepares victory settlement before dismissing the focus cover to prevent tap-through", () => {
    const finalize = actionPageSource.match(
      /private func finalizeFocusStepEntrySessionComplete[\s\S]*?\n    \}/,
    )?.[0];

    expect(finalize).toBeDefined();
    expect(finalize).toContain("finalizeTaskSettlement(");
    expect(finalize).toContain("showVictorySettlementInFocusCover = true");
    expect(finalize).toContain("flow = .victory");
    expect(finalize!.indexOf("finalizeTaskSettlement(")).toBeLessThan(
      finalize!.indexOf("flow = .victory"),
    );
    expect(finalize).not.toContain("dismissFocusStepEntryCoverForVictoryTransition()");
  });

  it("presents victory settlement from inside the active focus-step cover", () => {
    expect(actionPageSource).toContain("@State private var showVictorySettlementInFocusCover = false");
    expect(actionPageSource).toContain("private func focusStepEntryCoverContent(scale: CGFloat) -> some View");
    expect(actionPageSource).toContain(".fullScreenCover(isPresented: $showVictorySettlementInFocusCover");
    expect(actionPageSource).toContain("handleFocusCoverVictorySettlementDismissed()");
    expect(actionPageSource).toContain("victorySettlementPage(scale: scale, hostedInFocusCover: true)");
    expect(actionPageSource).toContain("focusStepEntryCoverContent(scale: scale)");
    expect(actionPageSource).toContain("private func victorySettlementPage(scale: CGFloat, hostedInFocusCover: Bool = false) -> some View");
  });

  it("plays jiangli.mp3 when the victory page advances from the small-win popup into loot", () => {
    const advanceSummary = actionPageSource.match(
      /private func advanceFromTaskSummaryPopup[\s\S]*?\n    \}/,
    )?.[0];

    expect(rewardSfxSource).toContain("private static var victoryLootPlayer: AVAudioPlayer?");
    expect(rewardSfxSource).toContain("static func playVictoryLootReward()");
    expect(rewardSfxSource).toContain("Bundle.main.url(forResource: \"jiangli\", withExtension: \"mp3\")");
    expect(rewardSfxSource).toContain("victoryLootPlayer = nextPlayer");
    expect(advanceSummary).toBeDefined();
    expect(advanceSummary).toContain("ActionCrystalRewardSFX.playVictoryLootReward()");
    expect(advanceSummary!.indexOf("ActionCrystalRewardSFX.playVictoryLootReward()")).toBeLessThan(
      advanceSummary!.indexOf("showingTaskSummaryPopup = false"),
    );
  });

  it("clears the completed focus-entry snapshot when hosted victory settlement closes", () => {
    const hostedDismiss = actionPageSource.match(
      /private func dismissHostedVictorySettlementCover[\s\S]*?\n    \}/,
    )?.[0];

    expect(hostedDismiss).toBeDefined();
    expect(hostedDismiss).toContain("showVictorySettlementInFocusCover = false");
    expect(hostedDismiss).toContain("showFocusStepEntryCover = false");
    expect(hostedDismiss).toContain("focusEntryTask = nil");
    expect(hostedDismiss).toContain("activeTaskID = nil");
    expect(hostedDismiss).toContain("focusStepUIRefreshToken += 1");
  });

  it("forces direct task settlement calls to switch the active focus cover to victory", () => {
    const finalizeTaskSettlement = actionPageSource.match(
      /private func finalizeTaskSettlement[\s\S]*?\n    \}/,
    )?.[0];

    expect(finalizeTaskSettlement).toBeDefined();
    expect(finalizeTaskSettlement).toContain("if showFocusStepEntryCover {");
    expect(finalizeTaskSettlement).toContain("showVictorySettlementInFocusCover = true");
    expect(finalizeTaskSettlement).toContain("print(\"[ActionPageLayout] finalizeTaskSettlement show victory in focus cover activeTaskID=\\(settledTask.id)\")");
  });

  it("does not turn a completed checklist cover dismiss into an exit-to-main", () => {
    const dismissHandler = actionPageSource.match(
      /private func handleFocusStepEntryCoverDismissed[\s\S]*?\n    \}/,
    )?.[0];

    expect(dismissHandler).toBeDefined();
    expect(dismissHandler).toContain("flow == .victory || victoryAllChecklistStepsComplete");

    const completedChecklistGuard = dismissHandler!.match(
      /if flow == \.victory \|\| victoryAllChecklistStepsComplete \{[\s\S]*?\n        \}/,
    )?.[0];

    expect(completedChecklistGuard).toBeDefined();
    expect(completedChecklistGuard).toContain("return");
    expect(completedChecklistGuard).not.toContain("exitFocusStepEntry(returningToMain: true)");
  });

  it("auto-settles success when leaving focus after all checklist steps are done", () => {
    const exitFn = actionPageSource.match(
      /private func exitFocusStepEntry\(returningToMain: Bool\) \{[\s\S]*?\n    private func /,
    )?.[0];

    expect(exitFn).toBeDefined();
    expect(exitFn).toContain("focusSessionReadyForSuccessSettlement(");
    expect(exitFn).toContain("finalizeFocusStepEntrySessionComplete(");
    expect(exitFn).toContain(
      "focusSessionReadyForSuccessSettlement(taskId: resolvedTaskId)",
    );
    // 全清单完成回主页绝不能再记失败，否则连续行动 / 成长值被冲成 0。
    expect(exitFn!.indexOf("focusSessionReadyForSuccessSettlement")).toBeLessThan(
      exitFn!.indexOf("recordFocusRoundSettlementOutcome(succeeded: false)"),
    );
  });

  it("only records growth/round settlement when a formal focus session was started", () => {
    const record = actionPageSource.match(
      /private func recordFocusRoundSettlementOutcome\(succeeded: Bool\) \{[\s\S]*?\n    \}/,
    )?.[0];

    expect(record).toBeDefined();
    expect(record).toContain("guard focusRoundStartRecordedForSession");
    expect(record).toContain("FocusRoundStatsStore.hasOpenSession()");
    expect(record).toContain("reconcileGrowthValueFromFocusRoundEvents()");
  });

  it("prepares victory content when an already-completed checklist enters settlement again", () => {
    const manualEntry = actionPageSource.match(
      /private func enterFocusStepSettlementManually[\s\S]*?\n    \}/,
    )?.[0];

    expect(manualEntry).toBeDefined();
    const completedTaskBranch = manualEntry!.match(
      /if tasks\[idx\]\.status == \.completed \{[\s\S]*?\n        \}/,
    )?.[0];

    expect(completedTaskBranch).toBeDefined();
    expect(completedTaskBranch).toContain("presentVictoryForAlreadyCompletedFocusStep");
    expect(completedTaskBranch).not.toContain("if flow != .victory");
  });

  it("recovers focus-entry snapshot tasks instead of silently returning from settlement", () => {
    const manualEntry = actionPageSource.match(
      /private func enterFocusStepSettlementManually[\s\S]*?\n    \}/,
    )?.[0];

    expect(manualEntry).toBeDefined();
    expect(actionPageSource).toContain("private func ensureFocusStepSettlementTaskInPool(taskId: String, fallbackTask: ActionTaskItem? = nil) -> Int?");
    expect(manualEntry).toContain("guard let idx = ensureFocusStepSettlementTaskInPool(taskId: taskId, fallbackTask: fallbackTask) else");
    expect(manualEntry).not.toContain("guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }");
    expect(actionPageSource).toContain("tasks.append(snapshot)");
  });

  it("passes the rendered focus-entry task into settlement so visible completed pages do not lose their task", () => {
    expect(actionPageSource).toContain("enterFocusStepSettlementManually(taskId: taskId, sessionElapsedSeconds: sessionElapsedSeconds, fallbackTask: task)");
    expect(actionPageSource).toContain("private func enterFocusStepSettlementManually(taskId: String, sessionElapsedSeconds: Int, fallbackTask: ActionTaskItem? = nil)");
    expect(actionPageSource).toContain("private func ensureFocusStepSettlementTaskInPool(taskId: String, fallbackTask: ActionTaskItem? = nil) -> Int?");

    const recovery = actionPageSource.match(
      /private func ensureFocusStepSettlementTaskInPool[\s\S]*?\n    \}/,
    )?.[0];

    expect(recovery).toBeDefined();
    expect(recovery).toContain("fallbackTask");
    expect(recovery).toContain("first(where: { $0.id == taskId })");
  });

  it("synthesizes a settlement task from persisted SOP payload when transient task snapshots are gone", () => {
    const recovery = actionPageSource.match(
      /private func ensureFocusStepSettlementTaskInPool[\s\S]*?\n    \}/,
    )?.[0];

    expect(recovery).toBeDefined();
    expect(actionPageSource).toContain("private func makeRecoveredFocusStepSettlementTask(taskId: String) -> ActionTaskItem?");
    expect(recovery).toContain("makeRecoveredFocusStepSettlementTask(taskId: taskId)");
    expect(actionPageSource).toContain("ActionSOPAssistPersistence.load(taskId: taskId)");
    expect(actionPageSource).toContain("attachedCardSteps: stepTitles");
    expect(actionPageSource).toContain("print(\"[ActionPageLayout] enterFocusStepSettlementManually recovered persisted SOP task taskId=\\(taskId)\")");
  });

  it("keeps already-completed repeat settlements hosted inside the focus cover", () => {
    const alreadyCompleted = actionPageSource.match(
      /private func presentVictoryForAlreadyCompletedFocusStep[\s\S]*?\n    \}/,
    )?.[0];

    expect(alreadyCompleted).toBeDefined();
    expect(alreadyCompleted).toContain("showVictorySettlementInFocusCover = true");
    expect(alreadyCompleted).not.toContain("dismissFocusStepEntryCoverForVictoryTransition()");
  });

  it("keeps route rewards advancing when repeat settlements reuse an already-completed task", () => {
    const alreadyCompleted = actionPageSource.match(
      /private func presentVictoryForAlreadyCompletedFocusStep[\s\S]*?\n    \}/,
    )?.[0];

    expect(alreadyCompleted).toBeDefined();
    expect(alreadyCompleted).toContain("let routeAdvanceStartRounds = expeditionRouteProgressStep");
    expect(alreadyCompleted).toContain("triggerExpeditionRouteAdvance(fromRounds: routeAdvanceStartRounds)");
  });

  it("removes the large checklist panel background while keeping the banner and task rows", () => {
    const stepsCard = checklistSource.match(
      /private func stepsCard[\s\S]*?\n    private func bannerHeader/,
    )?.[0];
    const stepRow = checklistSource.match(
      /private func stepRow[\s\S]*?\n    private func stepStatusColumn/,
    )?.[0];

    expect(stepsCard).toBeDefined();
    expect(stepsCard).toContain("bannerHeader(fillScale: fs)");
    expect(stepsCard).toContain("scrollableStepsPanel(fillScale: fs)");
    expect(stepsCard).not.toContain("FSCL.cardWhite");
    expect(stepsCard).not.toContain("FSCL.cardSky");
    expect(stepsCard).not.toContain(".shadow(color: .black.opacity(0.12)");

    expect(stepRow).toBeDefined();
    expect(stepRow).toContain(".fill(Color.white.opacity(0.96))");
  });

  it("gates step completion behind task duration or proof and renders bottom action buttons", () => {
    expect(focusStepSource).toContain("let taskEstimatedMinutes: Int");
    expect(focusStepSource).toContain("private var requiredFocusSeconds: Int");
    expect(focusStepSource).toContain("max(1, taskEstimatedMinutes) * 60");
    expect(focusStepSource).toContain("private var canCompleteStep: Bool");
    expect(focusStepSource).toContain("elapsedSeconds >= requiredFocusSeconds");
    expect(focusStepSource).toContain("currentStepProofUploaded");
    expect(focusStepSource).toContain('Text("完成步骤")');
    expect(focusStepSource).toContain('"提交凭证"');
    expect(focusStepSource).toContain("private func bottomStepActionBar(fillScale fs: CGFloat)");
    expect(focusStepSource).toContain("AntiCheatProofCaptureControls(");
    expect(focusStepSource).not.toContain("static let focusCountdownSeconds: Int = 15 * 60");
    expect(focusStepSource).not.toContain('Text("已经完成")');

    expect(actionPageSource).toContain("taskEstimatedMinutes: planMinutes");
    expect(focusStepSource).toContain("private var canEnterSettlement: Bool");
    expect(focusStepSource).toContain("private func sessionCompleteButton(fillScale fs: CGFloat)");
    expect(focusStepSource).toContain('Text("完成")');
  });

  it("warns in red when the beach focus-step page is left and reopened", () => {
    expect(focusStepSource).toContain("@Environment(\\.scenePhase) private var scenePhase");
    expect(focusStepSource).toContain("@State private var pendingScreenSwitchWarning = false");
    expect(focusStepSource).toContain("@State private var showScreenSwitchWarning = false");
    expect(focusStepSource).toContain("private func handleScreenSwitchScenePhase(_ phase: ScenePhase)");
    expect(focusStepSource).toContain("pendingScreenSwitchWarning = true");
    expect(focusStepSource).toContain("showScreenSwitchWarning = true");
    expect(focusStepSource).toContain("focusStepScreenSwitchWarningLayer(fillScale: fillScale)");
    expect(focusStepSource).toContain("Text(\"切屏警告\")");
    expect(focusStepSource).toContain("exclamationmark.triangle.fill");
    expect(focusStepSource).toContain("Color(red: 0.92, green: 0.12, blue: 0.12)");
    expect(focusStepSource).toContain("Text(\"我知道了\")");
  });
});
