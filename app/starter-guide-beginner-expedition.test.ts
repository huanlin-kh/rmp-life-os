import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const starterSource = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
const homeSource = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");
const actionSource = readFileSync("mylifeos/mylifeos/Views/ActionPageLayout.swift", "utf8");
const intentRouterSource = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift",
  "utf8",
);

function swiftFunctionBody(source: string, signature: string) {
  const start = source.indexOf(signature);
  expect(start).toBeGreaterThanOrEqual(0);
  const open = source.indexOf("{", start);
  let depth = 0;
  for (let i = open; i < source.length; i += 1) {
    const ch = source[i];
    if (ch === "{") depth += 1;
    if (ch === "}") {
      depth -= 1;
      if (depth === 0) return source.slice(open, i + 1);
    }
  }
  throw new Error(`Could not extract Swift function body for ${signature}`);
}

describe("starter guide beginner expedition route", () => {
  it("routes the welcome CTA and skip-goal users into the beginner expedition preview page", () => {
    expect(starterSource).toContain("let onBeginnerExpedition: () -> Void");
    expect(starterSource).toContain("let onBeginnerExpeditionDeferredRoute: () -> Void");
    expect(starterSource).toContain("else if currentStep == 4");
    expect(starterSource).toContain("beginnerExpeditionPage(width: width, height: fullHeight, scale: s, bottomInset: bottomInset)");
    expect(starterSource).toContain("Button(action: goToBeginnerExpeditionStep)");
    expect(starterSource).toContain("private func goToBeginnerExpeditionStep()");
    expect(starterSource).toContain("private func skipGoalToBeginnerExpedition()");
    expect(starterSource).toContain("currentStep = 4");
    expect(starterSource).toContain("Button(action: skipGoalToBeginnerExpedition)");
    expect(starterSource).not.toContain("Button(action: skipGoalToGeneratingStep)");
  });

  it("renders the beginner expedition page with the supplied assets and copy", () => {
    expect(starterSource).toContain('Image("7e14")');
    expect(starterSource).toContain('Image("fff0")');
    expect(starterSource).toContain('imageName: "d04b"');
    expect(starterSource).toContain('imageName: "a612"');
    expect(starterSource).toContain('Image("d7e3")');
    expect(starterSource).toContain('Image("b63")');
    expect(starterSource).toContain('imageName: "97e8"');
    expect(starterSource).toContain('imageName: "0bf5"');
    expect(starterSource).toContain("新手远征模式");
    expect(starterSource).toContain("没关系，先体验一次新手远征");
    expect(starterSource).toContain("今日第一步");
    expect(starterSource).toContain("完成一次一分钟喝水行动");
    expect(starterSource).toContain("完成标准：完成1分钟专注并领取奖励");
    expect(starterSource).toContain("专注1分钟，完成一次行动");
    expect(starterSource).toContain("只需1分钟，前进一步");
    expect(starterSource).not.toContain("完成一次15分钟行动");
    expect(starterSource).not.toContain("完成标准：完成15分钟专注并领取奖励");
    expect(starterSource).not.toContain("专注15分钟，完成一次行动");
    expect(starterSource).not.toContain("只需15分钟，前进一步");
    expect(starterSource).toContain("完成后你将获得");
    expect(starterSource).toContain("行动晶石\\n+1");
    expect(starterSource).toContain("小人前进\\n1 格");
    expect(starterSource).toContain("点亮第一座\\n小岛");
    expect(starterSource).toContain("解锁\\n专属路线");
    expect(starterSource).toContain("开始第一局");
    expect(starterSource).toContain("我已想好目标，生成专属路线");
  });

  it("matches the annotated preview with readable copy and repositioned route assets", () => {
    expect(starterSource).toContain("private func beginnerFontSize(_ size: CGFloat, scale s: CGFloat) -> CGFloat");
    expect(starterSource).toContain("size * s * 0.68");
    expect(starterSource).toContain("beginnerFontSize(35, scale: s)");
    expect(starterSource).toContain(".offset(y: 390 * s)");
    expect(starterSource).toContain(".offset(y: 538 * s)");
    expect(starterSource).toContain(".offset(x: -84 * s, y: -74 * s)");
    expect(starterSource).toContain(".offset(x: -83 * s, y: -18 * s)");
    expect(starterSource).toContain(".offset(x: 37 * s, y: -137 * s)");
    expect(starterSource).toContain(".offset(x: 37 * s, y: -92 * s)");
    expect(starterSource).toContain(".frame(height: 60 * s)");
    expect(starterSource).toContain(".frame(width: 78 * s, height: 90 * s)");
    expect(starterSource).toContain(".frame(width: 62 * s, height: 74 * s)");
    expect(starterSource).toContain(".shadow(color: Color.white.opacity(0.74), radius: 8 * s)");
    expect(starterSource).toContain(".padding(.trailing, 31 * s)");
    expect(starterSource).toContain(".padding(.bottom, max(bottomInset + 4 * s, 18 * s))");
    expect(starterSource).not.toContain(".padding(.bottom, max(bottomInset + 21 * s, 38 * s))");
    expect(starterSource).toContain("if imageName == \"97e8\" { return 46 * s }");
    expect(starterSource).toContain("if imageName == \"d04b\" { return 64 * s }");
    expect(starterSource).toContain("if imageName == \"a612\" { return 66 * s }");
    expect(starterSource).toContain("LinearGradient(");
    expect(starterSource).not.toContain('Image("8afa")');
    expect(starterSource).not.toContain('Image(systemName: "diamond.fill")');
    expect(starterSource).not.toContain("beginnerNodeBadge(number:");
    expect(starterSource).not.toContain("Color.white.opacity(0.30)");
    expect(starterSource).not.toContain("Circle().strokeBorder(Color.white.opacity(0.84)");
  });

  it("seeds the home action route with beginner expedition defaults", () => {
    expect(homeSource).toContain("onBeginnerExpedition: enterBeginnerExpeditionHome");
    expect(homeSource).toContain("private func enterBeginnerExpeditionHome()");
    expect(homeSource).toContain("applicationIntent.prepareBeginnerExpedition()");
    expect(homeSource).not.toContain("TaskItem(");
    expect(intentRouterSource).toContain("func prepareBeginnerExpedition() async -> TaskItem?");
    expect(intentRouterSource).toContain("mainLineGoalTitle: \"新手远征\"");
    expect(intentRouterSource).toContain("name: \"喝一杯水\"");
    expect(intentRouterSource).not.toContain("name: \"完成一次一分钟喝水行动\"");
    expect(intentRouterSource).toContain("completionStandard: \"完成1分钟专注并领取奖励\"");
    expect(intentRouterSource).toContain("estimatedMinutes: 1");
    expect(intentRouterSource).toContain("sourceTitle: \"新手远征\"");
    expect(intentRouterSource).toContain("sourceInsight: \"没关系，先体验一次完整行动闭环。\"");
    expect(homeSource).not.toContain("NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)");
    expect(intentRouterSource).toContain("NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)");
  });

  it("auto-enters the seeded one-minute focus action after starting the beginner expedition", () => {
    const enterBody = swiftFunctionBody(homeSource, "private func enterBeginnerExpeditionHome()");

    expect(homeSource).toContain("@State private var beginnerExpeditionFocusActive = false");
    expect(homeSource).toContain("@State private var beginnerExpeditionFocusPresented = false");
    expect(homeSource).toContain("if beginnerExpeditionFocusActive {");
    expect(homeSource).toContain("homeShell");
    expect(homeSource).toContain(".opacity(beginnerExpeditionFocusPresented ? 1 : 0)");
    expect(homeSource).toContain(".allowsHitTesting(beginnerExpeditionFocusPresented)");
    expect(homeSource).toContain(".zIndex(2)");
    expect(homeSource).toContain("StarterGuidePage(");
    expect(homeSource).toContain(".opacity(beginnerExpeditionFocusPresented ? 0 : 1)");
    expect(homeSource).toContain(".allowsHitTesting(!beginnerExpeditionFocusActive || !beginnerExpeditionFocusPresented)");
    expect(homeSource).toContain(".zIndex(1)");
    expect(homeSource).toContain(".onReceive(NotificationCenter.default.publisher(for: .starterGuideBeginnerExpeditionFocusPresented))");
    expect(homeSource).toContain("beginnerExpeditionFocusPresented = true");
    expect(homeSource).toContain(".onReceive(NotificationCenter.default.publisher(for: .starterGuideBeginnerExpeditionRewardRequested))");
    expect(homeSource).toContain("beginnerExpeditionFocusActive = false");
    expect(homeSource).toContain("beginnerExpeditionFocusPresented = false");
    expect(homeSource).not.toContain(".opacity(0.001)");
    expect(enterBody).toContain("beginnerExpeditionFocusActive = true");
    expect(enterBody).toContain("beginnerExpeditionFocusPresented = false");
    expect(enterBody).not.toContain("hasSeenStarterGuide = true");
    expect(enterBody).not.toContain("showingStarterGuide = false");
    expect(homeSource).toContain("DispatchQueue.main.asyncAfter(deadline: .now() + 0.35)");
    expect(homeSource).toContain("NotificationCenter.default.post(");
    expect(homeSource).toContain("name: .insightRequestAutoStartActionFocus");
    expect(homeSource).toContain("\"taskId\": beginnerTask.id");
    expect(homeSource).toContain("\"stepTitle\": beginnerTask.name");
    expect(homeSource).toContain("\"stepMinutes\": beginnerTask.estimatedMinutes");
    expect(homeSource).toContain("\"source\": \"beginner_expedition\"");
    expect(homeSource).toContain("\"forceAbyss\": true");
  });

  it("locks the beginner expedition auto focus to the drinking-water one-minute countdown", () => {
    const receiverBody = swiftFunctionBody(
      actionSource,
      ".onReceive(NotificationCenter.default.publisher(for: .insightRequestAutoStartActionFocus))"
    );
    const autoEnterBody = swiftFunctionBody(
      actionSource,
      "private func autoEnterFocusBattleFromInsight("
    );
    const beginnerPayloadBody = swiftFunctionBody(
      actionSource,
      "private func persistBeginnerExpeditionFocusPayload("
    );

    expect(receiverBody).toContain('let autoStartSource = (payload["source"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)');
    expect(receiverBody).toContain("autoStartSource: autoStartSource");
    expect(autoEnterBody).toContain('let isBeginnerExpedition = autoStartSource == "beginner_expedition"');
    expect(autoEnterBody).toContain("applicationIntent.setActionAbyssMode(forceAbyss || isBeginnerExpedition)");
    expect(autoEnterBody).not.toContain("gameState.abyssModeEnabled =");
    expect(intentRouterSource).toContain("state.abyssModeEnabled = enabled");
    expect(autoEnterBody).toContain("repairBeginnerExpeditionTaskIfNeeded(taskId: id)");
    expect(autoEnterBody).toContain("persistBeginnerExpeditionFocusPayload(");
    expect(autoEnterBody).toContain("applyConfirmedFocusSetup(minutes: seedMinutes, countdown: isBeginnerExpedition ? true : focusPrefStoresCountdown)");
    expect(autoEnterBody).toContain("flow = .battle");
    expect(actionSource).toContain("name: .starterGuideBeginnerExpeditionFocusPresented");
    expect(actionSource).toContain("dismissVictoryPage()");
    expect(actionSource).toContain("flushPendingBeginnerExpeditionRewardCelebrationIfNeeded()");
    expect(beginnerPayloadBody).toContain('"新手远征"');
    expect(beginnerPayloadBody).toContain('"喝一杯水"');
    expect(beginnerPayloadBody).not.toContain('"完成一次一分钟喝水行动"');
    expect(beginnerPayloadBody).toContain("durationMinutes: 1");
    expect(beginnerPayloadBody).toContain("detailedSOPWorkspaceUnlocked: false");
    expect(beginnerPayloadBody).not.toContain("写出 3 条提薪证据");

    const repairBody = swiftFunctionBody(
      actionSource,
      "private func repairBeginnerExpeditionTaskIfNeeded(taskId: String)"
    );
    expect(repairBody).toContain('tasks[index].name = "喝一杯水"');
    expect(repairBody).toContain("tasks[index].estimatedMinutes = 1");
    expect(repairBody).toContain('tasks[index].sourceTitle = "新手远征"');
    expect(repairBody).toContain('tasks[index].mainLineGoalTitle = "新手远征"');
    expect(repairBody).toContain('tasks[index].attachedModuleTag = "新手远征"');
    expect(repairBody).toContain("persistTasksIfAllowed()");
  });

  it("does not let the default expedition template overwrite the beginner drinking-water task", () => {
    const migrationBody = swiftFunctionBody(
      actionSource,
      "private func migrateExpeditionHomeCardTemplateIfNeeded()"
    );

    expect(migrationBody).toContain("guard !tasks.contains(where: isBeginnerExpeditionTask) else { return }");
    expect(migrationBody.indexOf("guard !tasks.contains(where: isBeginnerExpeditionTask) else { return }")).toBeLessThan(
      migrationBody.indexOf("let pack = makeDefaultActionTasks()")
    );
  });

  it("skips the anti-cheat proof upload page when finishing the beginner expedition", () => {
    const finishBody = swiftFunctionBody(
      actionSource,
      "private func requestFinishTask(early: Bool)"
    );

    expect(finishBody).toContain("needsProofForSettlement = early && !focusSessionIsBeginnerExpedition && elapsedSeconds < threshold");
    expect(finishBody).toContain("if needsProofForSettlement {");
    expect(finishBody).toContain("flow = .proofUpload");
    expect(finishBody).not.toContain("needsProofForSettlement = early && elapsedSeconds < threshold");
  });

  it("celebrates beginner expedition completion on the starter page with a slow confetti reward", () => {
    expect(starterSource).toContain("@State private var beginnerExpeditionActionStarted = false");
    expect(starterSource).toContain("@State private var beginnerRouteCharacterAtCrystal = false");
    expect(starterSource).toContain("@State private var beginnerRewardCrystalCollected = false");
    expect(starterSource).toContain("@State private var showBeginnerRewardConfetti = false");
    expect(starterSource).toContain("Button(action: startBeginnerExpeditionAction)");
    expect(starterSource).toContain(".onReceive(NotificationCenter.default.publisher(for: .starterGuideBeginnerExpeditionRewardRequested))");
    expect(starterSource).toContain("private func triggerBeginnerExpeditionRewardCelebration(showDialogImmediately: Bool = false)");
    expect(starterSource).toContain("ActionCrystalRewardSFX.playConfettiCelebration()");
    expect(starterSource).toContain("SlowBeginnerExpeditionConfettiOverlay");
    expect(starterSource).toContain(".easeOut(duration: 7.2 + Double(index % 6) * 0.36)");
    expect(starterSource).toContain("Image(\"d04b\")");
  });

  it("shows the beginner expedition completion dialog before entering the expedition road", () => {
    const celebrationBody = swiftFunctionBody(starterSource, "private func triggerBeginnerExpeditionRewardCelebration(showDialogImmediately: Bool = false)");
    const dialogBody = swiftFunctionBody(starterSource, "private func beginnerExpeditionCompletionDialog(scale s: CGFloat, width: CGFloat, height: CGFloat) -> some View");
    const enterBody = swiftFunctionBody(starterSource, "private func generateDedicatedRouteAfterBeginnerExpedition()");
    const dismissBody = swiftFunctionBody(starterSource, "private func dismissBeginnerExpeditionCompletionDialog()");

    expect(starterSource).toContain("@State private var showBeginnerExpeditionCompletionDialog = false");
    expect(starterSource).toContain("beginnerExpeditionCompletionDialog(scale: s, width: width, height: height)");
    expect(starterSource).toContain(".zIndex(60)");
    expect(celebrationBody).toContain("showBeginnerExpeditionCompletionDialog = false");
    expect(celebrationBody).toContain("DispatchQueue.main.asyncAfter(deadline: .now() + 3.1)");
    expect(celebrationBody).toContain("showBeginnerExpeditionCompletionDialog = true");
    expect(dialogBody).not.toContain("Color.black.opacity(0.56)");
    expect(dialogBody).toContain("新手远征完成！");
    expect(dialogBody).toContain("是否生成专属路线？");
    expect(dialogBody).toContain("action: generateDedicatedRouteAfterBeginnerExpedition");
    expect(dialogBody).toContain("稍后查看");
    expect(dialogBody).toContain("你已完成新手远征，真正的冒险现在开始。");
    expect(dialogBody).toContain('imageName: "97e8"');
    expect(dialogBody).toContain('imageName: "3c70"');
    expect(dialogBody).toContain('imageName: "6d1"');
    expect(dialogBody).toContain('imageName: "0bf5"');
    expect(dialogBody).toContain("行动晶石\\n+10");
    expect(dialogBody).toContain("能量\\n+1");
    expect(dialogBody).toContain("新手宝箱\\nx1");
    expect(dialogBody).toContain("解锁远征之路");
    expect(enterBody).toContain("showBeginnerExpeditionCompletionDialog = false");
    expect(enterBody).toContain("currentStep = 1");
    expect(dismissBody).toContain("onBeginnerExpeditionDeferredRoute()");
    expect(dismissBody).not.toContain("onSkip()");
  });

  it("shows the expedition road welcome popup on home after the user defers route generation", () => {
    expect(homeSource).not.toContain("@AppStorage(Self.pendingExpeditionRoadWelcomeKey)");
    expect(intentRouterSource).toContain('static let pendingExpeditionWelcome = "pendingExpeditionRoadWelcomeDialogV1"');
    expect(homeSource).toContain("@State private var showExpeditionRoadWelcomeDialog = false");
    expect(homeSource).toContain("onBeginnerExpeditionDeferredRoute: deferBeginnerExpeditionRouteGeneration");
    expect(homeSource).toContain("private func deferBeginnerExpeditionRouteGeneration()");
    expect(homeSource).toContain("applicationIntent.updateLifecycleFlag(.pendingExpeditionRoadWelcome, value: true)");
    expect(homeSource).toContain("if showExpeditionRoadWelcomeDialog || applicationIntent.lifecycleViewState.pendingExpeditionRoadWelcome");
    expect(homeSource).toContain("showExpeditionRoadWelcomeDialog = true");
    expect(homeSource).toContain("applicationIntent.updateLifecycleFlag(.pendingExpeditionRoadWelcome, value: false)");
    expect(homeSource).toContain("expeditionRoadWelcomeDialog");
    expect(homeSource).toContain('Image("fae1")');
    expect(homeSource).toContain(".frame(width: 306 * s, height: 94 * s)");
    expect(homeSource).toContain(".frame(width: 38 * s, height: 1 * s)");
    expect(homeSource).toContain(".font(.system(size: 22 * s, weight: .black))");
    expect(homeSource).toContain(".fixedSize(horizontal: false, vertical: true)");
    expect(homeSource).toContain(".lineLimit(3)");
    expect(homeSource).toContain(".font(.system(size: 12 * s, weight: .semibold))");
    expect(homeSource).toContain(".frame(width: 226 * s, height: 50 * s)");
    expect(homeSource).toContain(".font(.system(size: 17 * s, weight: .black))");
    expect(homeSource).toContain("欢迎进入远征之路");
    expect(homeSource).toContain("你已完成新手远征，第一座小岛已点亮。");
    expect(homeSource).toContain("生成我的专属路线");
    expect(homeSource).toContain("稍后再说");
  });

  it("opens the direction selection flow after tapping generate dedicated route on the home popup", () => {
    const beginBody = swiftFunctionBody(homeSource, "private func beginDedicatedRouteGenerationFromHome()");

    expect(starterSource).toContain("init(");
    expect(starterSource).toContain("initialStep: Int = 0");
    expect(starterSource).toContain("_currentStep = State(initialValue: initialStep)");
    expect(homeSource).toContain("@State private var starterGuideInitialStep = 0");
    expect(homeSource).toContain("initialStep: starterGuideInitialStep");
    expect(beginBody).toContain("starterGuideInitialStep = 1");
    expect(beginBody).toContain("showingStarterGuide = true");
    expect(beginBody).not.toContain("hasSeenStarterGuide = false");
  });

  it("places the beginner character on the framed path and moves it along road waypoints", () => {
    expect(starterSource).toContain("@State private var beginnerRouteCharacterProgress: CGFloat = 0");
    expect(starterSource).toContain("private func beginnerRouteCharacterOffset(scale s: CGFloat) -> CGSize");
    expect(starterSource).toContain("let routePoints: [CGPoint] = [");
    expect(starterSource).toContain("CGPoint(x: -53, y: -63)");
    expect(starterSource).toContain("CGPoint(x: -34, y: -76)");
    expect(starterSource).toContain("CGPoint(x: -7, y: -92)");
    expect(starterSource).toContain("CGPoint(x: 30, y: -116)");
    expect(starterSource).toContain("let progress = min(1, max(0, beginnerRouteCharacterProgress))");
    expect(starterSource).toContain(".offset(beginnerRouteCharacterOffset(scale: s))");
    expect(starterSource).toContain(".animation(.easeInOut(duration: 1.85), value: beginnerRouteCharacterProgress)");
  });
});
