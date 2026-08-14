import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const layoutSource = readFileSync("mylifeos/mylifeos/Views/ActionPageLayout.swift", "utf8");
const routeSource = readFileSync("mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift", "utf8");
const containerSource = readFileSync("mylifeos/mylifeos/Views/GamePageContainer.swift", "utf8");
const crystalRewardSfxSource = readFileSync("mylifeos/mylifeos/Support/ActionCrystalRewardSFX.swift", "utf8");
const projectSource = readFileSync("mylifeos/mylifeos.xcodeproj/project.pbxproj", "utf8");
const gameLogicSource = readFileSync("mylifeos/mylifeos/Models/GameLogic.swift", "utf8");
const homeViewSource = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");
const semanticAuthoritySource = readFileSync(
  "mylifeos/mylifeos/Application/Action/ActionExpeditionSemanticStateAuthority.swift",
  "utf8",
);
const semanticStoreSource = readFileSync(
  "mylifeos/mylifeos/Models/ActionExpeditionSemanticStateStore.swift",
  "utf8",
);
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

describe("expedition route completion animation", () => {
  it("routes first-step intents through the injected Product Track semantic authority", () => {
    const mountBody = swiftFunctionBody(
      layoutSource,
      "private func expeditionHomeReplicaMount(",
    );

    expect(mountBody).toContain(
      "failedRouteNodeIndices: applicationIntent.expeditionSemanticState.failedRouteNodeIndices",
    );
    expect(mountBody).toContain("onSelectFirstStepTask: { apply in");
    expect(mountBody).toContain("onSelectFirstStepDuration: { currentMinutes, apply in");
    expect(mountBody).toContain("onStartFocus: { engageAbyss, focusMinutes in");
    expect(mountBody).toContain(
      "startFirstStepFocusFromDialog(engageAbyss: engageAbyss, focusMinutes: focusMinutes)",
    );
    expect(layoutSource).not.toContain("@ObservedObject private var expeditionSemanticStateAuthority");
    expect(layoutSource).toContain("@Environment(\\.applicationIntent) private var applicationIntent");
    expect(intentRouterSource).toContain(
      "private let expeditionSemanticAuthority = ActionExpeditionApplicationComposition.makeSemanticStateAuthority()",
    );
    expect(intentRouterSource).toContain("@Published private(set) var expeditionSemanticState");
    expect(homeViewSource).not.toContain("ActionExpeditionSemanticStateStore(")
    expect(semanticAuthoritySource).not.toMatch(/PlanningCoordinator|PlanningRuntimeCoordinator|Repository|AIService|Kernel/);
    expect(semanticStoreSource).toContain("protocol ActionExpeditionSemanticStatePersisting");
  });

  it("makes route outcomes idempotent without creating a second focus executor", () => {
    expect(semanticAuthoritySource).toContain("markCurrentNodeFailed(expectedProgress:");
    expect(semanticAuthoritySource).toContain("advanceCurrentNodeSuccessfully(expectedProgress:");
    expect(semanticAuthoritySource).toContain("guard snapshot.routeProgressStep == expectedProgress else { return false }");
    expect(layoutSource).toContain("applicationIntent.markCurrentExpeditionNodeFailed(");
    expect(layoutSource).toContain("applicationIntent.advanceCurrentExpeditionNode(");
    expect(intentRouterSource).toContain("self.expeditionSemanticAuthority.markCurrentNodeFailed(");
    expect(intentRouterSource).toContain("self.expeditionSemanticAuthority.advanceCurrentNodeSuccessfully(");
    expect(layoutSource).not.toContain("expeditionSemanticStateAuthority.markCurrentNodeFailed(");
    expect(semanticAuthoritySource).not.toMatch(/startFocus|settle|FocusEngine|CommittedActionStore|FocusRoundStatsStore/);
  });

  it("does not show the debug ladybug button on the expedition home page", () => {
    expect(layoutSource).not.toContain('Image(systemName: showActionDebugTools ? "ladybug.fill" : "ladybug")');
    expect(layoutSource).not.toContain("显示调试工具");
    expect(layoutSource).not.toContain("隐藏调试工具");
  });

  it("shows the current rank badge in the expedition home header", () => {
    expect(routeSource).toContain("var rankIndex: Int = 0");
    expect(routeSource).toContain("private var rankBadgeChip: some View");
    expect(routeSource).toContain("Image(rankBadgeAsset(forRankIndex: model.rankIndex))");
    expect(routeSource).toContain("rankBadgeChip");
    expect(routeSource).toContain("let onOpenRankDetail: () -> Void");
    expect(routeSource).toContain("Button(action: onOpenRankDetail)");
    expect(routeSource).toContain('accessibilityLabel("打开段位详情，当前段位：\\(display.title)")');
    expect(layoutSource).toContain("rankIndex: applicationIntent.actionGameState.rankIndex");
    expect(layoutSource).not.toContain("rankIndex: gameState.rankIndex");

    const rankChipBody = swiftFunctionBody(
      routeSource,
      "private var rankBadgeChip: some View"
    );
    expect(rankChipBody).toContain(
      '.accessibilityLabel("\u6253\u5f00\u6bb5\u4f4d\u8be6\u60c5\uff0c\u5f53\u524d\u6bb5\u4f4d\uff1a\\(display.title)")\n        .id(model.rankIndex)'
    );

    const mountBody = swiftFunctionBody(
      layoutSource,
      "private func expeditionHomeReplicaMount("
    );
    expect(mountBody).toContain("onOpenRankDetail:");
    expect(mountBody).toContain("showLevelSystemPage = false");
    expect(mountBody).toContain("pendingPromotionChallengeAfterRankDetailDismiss = false");
    expect(mountBody).toContain("showActionRankDetailSheet = true");
  });

  it("shows Debug-only level-up and major-rank promotion controls beneath the rank chip", () => {
    expect(routeSource).toContain("let onLevelUpForDebug: () -> Void");
    expect(routeSource).toContain("let onPromoteMajorRankForDebug: () -> Void");
    expect(routeSource).toContain("private var debugProgressionButtons: some View");
    expect(routeSource).toContain("#if DEBUG");
    expect(routeSource).toContain('Text("升级")');
    expect(routeSource).toContain('Text("晋升段位")');
    expect(routeSource).toContain("Button(action: onLevelUpForDebug)");
    expect(routeSource).toContain("Button(action: onPromoteMajorRankForDebug)");
    expect(routeSource).toContain('accessibilityLabel("测试：升级 1 级")');
    expect(routeSource).toContain('accessibilityLabel("测试：晋升下一大段位")');

    const mountBody = swiftFunctionBody(
      layoutSource,
      "private func expeditionHomeReplicaMount("
    );
    expect(mountBody).toContain("onLevelUpForDebug:");
    expect(mountBody).toContain("oneTapLevelUpForPreview()");
    expect(mountBody).toContain("onPromoteMajorRankForDebug:");
    expect(mountBody).toContain("oneTapPromoteMajorRankForPreview()");
    expect(mountBody).not.toContain("oneTapPromoteSubTierForPreview()");
  });

  it("makes the Debug promotion button open the promotion celebration effect", () => {
    const promoteBody = swiftFunctionBody(
      layoutSource,
      "private func oneTapPromoteMajorRankForPreview()"
    );

    expect(promoteBody).toContain("let fromIndex = applicationIntent.actionGameState.rankIndex");
    expect(promoteBody).toContain("let toMajor = min(fromMajor + 1, max(0, GameState.rankConfigs.count - 1))");
    expect(promoteBody).toContain("let targetRankIndex = min(toMajor * subTierCount, totalRankLevels() - 1)");
    expect(promoteBody).toContain("promotedFromRankIndex = fromIndex");
    expect(promoteBody).toContain("promotedToRankIndex = targetRankIndex");
    expect(promoteBody).toContain("promotedRankTitle = rankDisplay(forRankIndex: targetRankIndex).title");
    expect(promoteBody).toContain("promotedToRankAsset = rankBadgeAsset(forRankIndex: targetRankIndex)");
    expect(promoteBody).toContain("userDismissedAutoPromotionRankDetailWhileEligible = true");
    expect(promoteBody).toContain("gameState.dismissPromotionRequirementsGuidanceAlert()");
    expect(promoteBody).toContain("gameState.runMutedPromotionGuidanceEmittingForBatchWrites {");
    expect(promoteBody).not.toContain("DispatchQueue.main.async");
    expect(promoteBody).toContain("applicationIntent.debugPromoteAction(");
    expect(promoteBody).not.toContain("gameState.rankIndex = targetRankIndex");
    expect(intentRouterSource).toContain("state.rankIndex = targetRankIndex");
    expect(promoteBody.indexOf("gameState.dismissPromotionRequirementsGuidanceAlert()")).toBeLessThan(
      promoteBody.indexOf("gameState.competitiveScore = targetScore")
    );
    expect(promoteBody).toContain("showDebugRankPromotionResult = true");
    expect(promoteBody).not.toContain("flow = .promotionCelebrate");
    expect(promoteBody.indexOf("gameState.rankIndex = targetRankIndex")).toBeLessThan(
      promoteBody.indexOf("showDebugRankPromotionResult = true")
    );
    expect(routeSource).toContain(".id(model.rankIndex)");
  });

  it("always refreshes the debug promotion transaction so stale rank state cannot leak into the home badge", () => {
    const promoteBody = swiftFunctionBody(
      layoutSource,
      "private func oneTapPromoteMajorRankForPreview()"
    );

    expect(promoteBody).toContain("let fromIndex = applicationIntent.actionGameState.rankIndex");
    expect(promoteBody).toContain("promotedFromRankIndex = fromIndex");
    expect(promoteBody).toContain("promotedToRankIndex = targetRankIndex");
    expect(promoteBody).toContain("applicationIntent.debugPromoteAction(");
    expect(promoteBody).not.toContain("gameState.rankIndex = targetRankIndex");
    expect(intentRouterSource).toContain("state.rankIndex = targetRankIndex");
    expect(promoteBody).not.toContain("pendingPromotionTargetRankIndex");
    expect(promoteBody).not.toContain("promotionCinematicFinished");
  });

  it("passes the captured promotion target index into celebration pages instead of rereading global rank state", () => {
    expect(layoutSource).toContain("@State private var promotedToRankIndex: Int = 0");

    const debugCoverStart = layoutSource.indexOf(".fullScreenCover(isPresented: $showDebugRankPromotionResult");
    expect(debugCoverStart).toBeGreaterThanOrEqual(0);
    const debugCoverBody = layoutSource.slice(debugCoverStart, debugCoverStart + 1500);
    expect(debugCoverBody).toContain("promotedToRankIndex: promotedToRankIndex");
    expect(debugCoverBody).not.toContain("promotedToRankIndex: gameState.rankIndex");

    const promotionCelebrateStart = layoutSource.indexOf("} else if flow == .promotionCelebrate {");
    expect(promotionCelebrateStart).toBeGreaterThanOrEqual(0);
    const promotionCelebrateBody = layoutSource.slice(promotionCelebrateStart, promotionCelebrateStart + 1500);
    expect(promotionCelebrateBody).toContain("promotedToRankIndex: promotedToRankIndex");
    expect(promotionCelebrateBody).not.toContain("promotedToRankIndex: gameState.rankIndex");
  });

  it("plays shenji.mp3 whenever the rank promotion celebration page appears", () => {
    expect(existsSync("mylifeos/mylifeos/shenji.mp3")).toBe(true);
    expect(projectSource).toContain("shenji.mp3");
    expect(crystalRewardSfxSource).toContain("private static var rankPromotionPlayer: AVAudioPlayer?");
    expect(crystalRewardSfxSource).toContain("static func playRankPromotionCelebration()");
    expect(crystalRewardSfxSource).toContain("Bundle.main.url(forResource: \"shenji\", withExtension: \"mp3\")");

    const promotionPageBody = swiftFunctionBody(
      layoutSource,
      "private struct ActionPromotionCelebratePage: View"
    );
    expect(promotionPageBody).toContain("ActionCrystalRewardSFX.playRankPromotionCelebration()");
    expect(promotionPageBody.indexOf("ActionCrystalRewardSFX.playRankPromotionCelebration()")).toBeLessThan(
      promotionPageBody.indexOf("playConfetti = true")
    );
  });

  it("derives rank promotion comparison badges from rank indexes so badges never disappear", () => {
    const compareBody = swiftFunctionBody(
      layoutSource,
      "private func rankCompareSection(s: CGFloat)"
    );

    expect(compareBody).toContain("asset: rankBadgeAsset(forRankIndex: fromRankIndex)");
    expect(compareBody).toContain("name: rankDisplay(forRankIndex: fromRankIndex).title");
    expect(compareBody).toContain("asset: rankBadgeAsset(forRankIndex: resolvedToRankIndex)");
    expect(compareBody).toContain("name: rankDisplay(forRankIndex: resolvedToRankIndex).title");
    expect(compareBody).not.toContain("asset: fromRankAsset");
    expect(compareBody).not.toContain("asset: toRankAsset");
  });

  it("calculates promotion rewards from the exact target rank so sub-tier promotion rewards are not zero", () => {
    expect(gameLogicSource).toContain("func promotionReward(forTargetRankIndex targetRankIndex: Int) -> RankPromotionReward");
    expect(gameLogicSource).toContain("let subTierMultiplier: [Double] = [1.0, 0.35, 0.55]");
    expect(gameLogicSource).toContain("max(20, Int((Double(majorCoins) * subTierMultiplier[sub]).rounded()))");
    expect(gameLogicSource).not.toContain("target == 0 ? 0");

    const confirmBody = swiftFunctionBody(
      layoutSource,
      "private func confirmPromotionBreakthrough()"
    );
    const debugSubTierBody = swiftFunctionBody(
      layoutSource,
      "private func oneTapPromoteSubTierForPreview()"
    );

    expect(confirmBody).toContain("promotionReward(forTargetRankIndex: nextRankIndex)");
    expect(debugSubTierBody).toContain("promotionReward(forTargetRankIndex: next)");
    expect(debugSubTierBody).not.toContain("promotionRewardForMajorTier(rankMajorTierIndex(forRankIndex: next))");
  });

  it("renders promotion rewards from a resolved target rank so stale zero payloads cannot blank the chest", () => {
    const promotionPageBody = swiftFunctionBody(
      layoutSource,
      "private struct ActionPromotionCelebratePage: View"
    );
    const rewardBody = swiftFunctionBody(
      layoutSource,
      "private func rewardsSection(s: CGFloat)"
    );

    expect(promotionPageBody).toContain("private var resolvedToRankIndex: Int");
    expect(promotionPageBody).toContain("max(fromRankIndex + 1, promotedToRankIndex)");
    expect(promotionPageBody).toContain("private var displayReward: RankPromotionReward");
    expect(promotionPageBody).toContain("promotionReward(forTargetRankIndex: resolvedToRankIndex)");
    expect(rewardBody).toContain("displayReward.goldCoins");
    expect(rewardBody).toContain("displayReward.chestTitle");
    expect(rewardBody).toContain("displayReward.chestCount");
    expect(rewardBody).toContain("displayReward.assetValue");
    expect(rewardBody).not.toContain("chestRewardTitle");
    expect(rewardBody).not.toContain("chestRewardCount");
  });

  it("shows rank promotion ability requirements instead of zero runtime deltas", () => {
    expect(gameLogicSource).toContain("struct RankPromotionAbilityRequirement: Equatable");
    expect(gameLogicSource).toContain("func rankPromotionAbilityRequirement(forRankIndex rankIndex: Int) -> RankPromotionAbilityRequirement");

    const promotionPageBody = swiftFunctionBody(
      layoutSource,
      "private struct ActionPromotionCelebratePage: View"
    );
    expect(promotionPageBody).toContain("rankPromotionAbilityRequirement(forRankIndex: fromRankIndex)");
    expect(promotionPageBody).toContain("rankPromotionAbilityRequirement(forRankIndex: resolvedToRankIndex)");
    expect(promotionPageBody).not.toContain("lastFocusDeltaMinutes");
    expect(promotionPageBody).not.toContain("lastMonsterDelta");
    expect(promotionPageBody).not.toContain("lastGateDelta");
  });

  it("fills promotion ability bars to 100 percent on the completed promotion page", () => {
    const promotionPageBody = swiftFunctionBody(
      layoutSource,
      "private struct ActionPromotionCelebratePage: View"
    );

    expect(promotionPageBody).toContain("private var focusProgress: CGFloat { 1 }");
    expect(promotionPageBody).toContain("private var monstersProgress: CGFloat { 1 }");
    expect(promotionPageBody).toContain("private var gatesProgress: CGFloat { 1 }");
    expect(promotionPageBody).not.toContain("promotionCelebrateAbilityBarProgress(current: focusAfter");
    expect(promotionPageBody).not.toContain("promotionCelebrateAbilityBarProgress(current: monstersAfter");
    expect(promotionPageBody).not.toContain("promotionCelebrateAbilityBarProgress(current: gatesAfter");
  });

  it("uses the 97e8 asset for the yellow route crystals", () => {
    expect(routeSource).toContain('static let goldCrystal = "97e8"');
    expect(routeSource).not.toContain('static let goldCrystal = "e72"');
  });

  it("uses an explicit completion token so the route animation survives victory-page remounts", () => {
    expect(layoutSource).toContain("@State private var expeditionRouteAdvanceToken = 0");
    expect(layoutSource).toContain("@State private var expeditionRouteAdvanceStartRounds: Int?");
    expect(layoutSource).toContain("@State private var expeditionRouteProgressStep = 0");
    expect(layoutSource).toContain("routeAdvanceToken: expeditionRouteAdvanceToken");
    expect(layoutSource).toContain("routeAdvanceStartRounds: expeditionRouteAdvanceStartRounds");
    expect(layoutSource).toContain("routeProgressStep: expeditionRouteProgressStep");
    expect(layoutSource).toContain("triggerExpeditionRouteAdvance(fromRounds:");
    expect(layoutSource).toContain("consumeExpeditionRouteAdvance()");
    expect(routeSource).toContain("let routeAdvanceToken: Int");
    expect(routeSource).toContain("let routeAdvanceStartRounds: Int?");
    expect(routeSource).toContain("let routeProgressStep: Int");
    expect(routeSource).toContain("let onRouteAdvanceAnimationHandled: () -> Void");
    expect(routeSource).toContain(".onChange(of: routeAdvanceToken)");
    expect(routeSource).toContain("handleExplicitRouteAdvanceIfNeeded()");
    expect(routeSource).toContain("[ActionExpeditionHomeReplica] handling route advance token=");
  });

  it("also dispatches a route advance notification because full-screen dismissals can swallow prop-only updates", () => {
    expect(containerSource).toContain("static let actionExpeditionRouteAdvanceRequested = Notification.Name(\"actionExpeditionRouteAdvanceRequested\")");
    expect(layoutSource).toContain("private func postExpeditionRouteAdvanceNotification(token: Int, startRounds: Int, endRounds: Int)");
    expect(layoutSource).toContain("NotificationCenter.default.post(");
    expect(layoutSource).toContain("name: .actionExpeditionRouteAdvanceRequested");
    expect(layoutSource).toContain("\"token\": token");
    expect(layoutSource).toContain("\"startRounds\": startRounds");
    expect(layoutSource).toContain("\"endRounds\": endRounds");
    expect(routeSource).toContain(".onReceive(NotificationCenter.default.publisher(for: .actionExpeditionRouteAdvanceRequested))");
    expect(routeSource).toContain("handleRouteAdvanceNotification(note)");
    expect(routeSource).toContain("private func handleRouteAdvanceNotification(_ note: Notification)");
  });

  it("forces the route canvas to be visible before playing the completion animation", () => {
    const triggerBody = swiftFunctionBody(
      layoutSource,
      "private func triggerExpeditionRouteAdvance(fromRounds startRounds: Int)"
    );
    const performBody = swiftFunctionBody(
      layoutSource,
      "private func performExpeditionRouteAdvance(fromRounds startRounds: Int)"
    );

    expect(triggerBody).toContain("showExpeditionTaskListPage = false");
    expect(triggerBody).toContain("selectedExpeditionListTaskID = nil");
    expect(triggerBody).toContain("pendingExpeditionRouteAdvanceStartRounds = visibleStartRounds");
    expect(triggerBody).toContain("return");
    expect(layoutSource).toContain("private func flushPendingExpeditionRouteAdvanceIfNeeded()");
    expect(layoutSource).toContain("performExpeditionRouteAdvance(fromRounds: startRounds)");
    expect(layoutSource).toContain("expeditionRouteAdvanceStartRounds = startRounds");
    expect(layoutSource).toContain("expeditionRouteProgressStep = max(expeditionRouteProgressStep, startRounds) + 1");
    expect(performBody).toContain("totalCoins += 1");
    expect(performBody).toContain("collected route crystal");
  });

  it("captures route animation progress from the single semantic authority", () => {
    const triggerBody = swiftFunctionBody(
      layoutSource,
      "private func triggerExpeditionRouteAdvance(fromRounds startRounds: Int)"
    );
    const performBody = swiftFunctionBody(
      layoutSource,
      "private func performExpeditionRouteAdvance(fromRounds startRounds: Int)"
    );

    expect(triggerBody).toContain(
      "let visibleStartRounds = applicationIntent.expeditionSemanticState.routeProgressStep",
    );
    expect(performBody).toContain(
      "guard await applicationIntent.advanceCurrentExpeditionNode(",
    );
    expect(performBody).toContain("expectedProgress: startRounds");
    expect(semanticAuthoritySource).toContain(
      "guard snapshot.routeProgressStep == expectedProgress else { return false }",
    );
    expect(layoutSource).not.toContain("@State private var expeditionRouteProgressStep");
  });

  it("flushes pending route animation only after the victory cover is dismissed to home", () => {
    expect(layoutSource).toContain("@State private var pendingExpeditionRouteAdvanceStartRounds: Int?");
    expect(layoutSource).toContain("flushPendingExpeditionRouteAdvanceIfNeeded()");
    expect(layoutSource).toContain("DispatchQueue.main.asyncAfter(deadline: .now() + 0.18)");

    const hostedDismissBody = swiftFunctionBody(
      layoutSource,
      "private func dismissHostedVictorySettlementCover()"
    );
    expect(hostedDismissBody).toContain("showVictorySettlementInFocusCover = false");
    expect(hostedDismissBody).toContain("showFocusStepEntryCover = false");
    expect(hostedDismissBody).toContain("flushPendingExpeditionRouteAdvanceIfNeeded()");
  });

  it("keeps route advance tokens monotonic so repeated settlements are not ignored by the route view", () => {
    const consumeBody = swiftFunctionBody(
      layoutSource,
      "private func consumeExpeditionRouteAdvance()"
    );

    expect(consumeBody).toContain("expeditionRouteAdvanceStartRounds = nil");
    expect(consumeBody).not.toContain("expeditionRouteAdvanceToken = 0");
    expect(layoutSource).toContain("expeditionRouteAdvanceToken += 1");
  });

  it("defers route animation completion callbacks so SwiftUI does not update parent state while resolving the route view", () => {
    const consumeBody = swiftFunctionBody(
      layoutSource,
      "private func consumeExpeditionRouteAdvance()"
    );
    const completionCallbackBody = swiftFunctionBody(
      routeSource,
      "private func notifyRouteAdvanceAnimationHandled()"
    );
    const explicitAdvanceBody = swiftFunctionBody(
      routeSource,
      "private func handleExplicitRouteAdvanceIfNeeded()"
    );
    const notificationAdvanceBody = swiftFunctionBody(
      routeSource,
      "private func handleRouteAdvanceNotification(_ note: Notification)"
    );

    expect(consumeBody).toContain("guard expeditionRouteAdvanceStartRounds != nil else { return }");
    expect(completionCallbackBody).toContain("DispatchQueue.main.async");
    expect(completionCallbackBody).toContain("self.onRouteAdvanceAnimationHandled()");
    expect(explicitAdvanceBody).toContain("notifyRouteAdvanceAnimationHandled()");
    expect(notificationAdvanceBody).toContain("notifyRouteAdvanceAnimationHandled()");
    expect(explicitAdvanceBody).not.toContain("onRouteAdvanceAnimationHandled()");
    expect(notificationAdvanceBody).not.toContain("onRouteAdvanceAnimationHandled()");
  });

  it("keeps the action home mount off the parent route-advance state bridge to avoid AttributeGraph launch cycles", () => {
    const replicaCallStart = layoutSource.indexOf("ActionExpeditionHomeReplica(");
    expect(replicaCallStart).toBeGreaterThanOrEqual(0);
    const replicaCallEnd = layoutSource.indexOf("onStartFocus:", replicaCallStart);
    const replicaMountArgs = layoutSource.slice(replicaCallStart, replicaCallEnd);

    expect(layoutSource).toContain("let stableRouteProgressStep = expeditionCompletedRoundCount(taskRows: taskRows)");
    expect(replicaMountArgs).toContain("safeAreaTop: 54");
    expect(replicaMountArgs).toContain("routeAdvanceToken: 0");
    expect(replicaMountArgs).toContain("routeAdvanceStartRounds: nil");
    expect(replicaMountArgs).toContain(
      "routeProgressStep: applicationIntent.expeditionSemanticState.routeProgressStep",
    );
    expect(replicaMountArgs).toContain(
      "failedRouteNodeIndices: applicationIntent.expeditionSemanticState.failedRouteNodeIndices",
    );
    expect(replicaMountArgs).not.toContain("routeProgressStep: stableRouteProgressStep");
    expect(replicaMountArgs).not.toContain("routeAdvanceToken: expeditionRouteAdvanceToken");
    expect(replicaMountArgs).not.toContain("safeAreaTop: AppSafeAreaInset.keyWindowTop()");
  });

  it("keeps the route replica as a one-way display view without subscribing to the same coin AppStorage as its parent", () => {
    const displayedCrystalsBody = swiftFunctionBody(
      routeSource,
      "private var displayedActionCrystals: Int"
    );

    expect(layoutSource).toContain("private var totalCoins: Int { get { actionPersistence.totalCoins }");
    expect(layoutSource).not.toContain("@AppStorage(\"game_total_coins_v1\")");
    expect(intentRouterSource).toContain('defaults.integer(forKey: "game_total_coins_v1")');
    expect(intentRouterSource).toContain('defaults.set(state.totalCoins, forKey: "game_total_coins_v1")');
    expect(routeSource).not.toContain("@AppStorage(\"game_total_coins_v1\")");
    expect(displayedCrystalsBody).toContain("max(0, model.actionCrystals)");
    expect(displayedCrystalsBody).not.toContain("liveRouteCrystalBalance");
  });

  it("caps persisted route plan steps to the available crystal path nodes before mounting the replica", () => {
    const planItemsBody = swiftFunctionBody(
      layoutSource,
      "private func expeditionRoutePlanItems(for task: ActionTaskItem) -> [ActionExpeditionHomeReplica.PlanItem]"
    );
    const activeNodeCountBody = swiftFunctionBody(
      routeSource,
      "private var activeRouteNodeCount: Int"
    );

    expect(planItemsBody).toContain("let safeTotalSteps = min(max(context.totalSteps, 0), 9)");
    expect(planItemsBody).toContain("guard safeTotalSteps > 0 else { return [] }");
    expect(planItemsBody).toContain("return (0..<safeTotalSteps).map");
    expect(activeNodeCountBody).toContain("min(pathCrystalSpots.count, max(1, displayPlanItems.count))");
  });

  it("type-erases the expedition home replica boundary so SwiftUI does not resolve the whole route page as one generic tree", () => {
    const body = swiftFunctionBody(routeSource, "var body: some View");
    const mountBody = swiftFunctionBody(
      layoutSource,
      "private func expeditionHomeReplicaMount("
    );

    expect(body).toContain("AnyView(routeHomeContent)");
    expect(routeSource).toContain("private var routeHomeContent: some View");
    expect(layoutSource).toContain(") -> AnyView");
    expect(mountBody).toContain("AnyView(");
    expect(mountBody).toContain("ActionExpeditionHomeReplica(");
  });

  it("starts the character at the framed beach position and then moves along collected crystals", () => {
    const characterPositionBody = swiftFunctionBody(
      routeSource,
      "private func characterPosition(viewHeight: CGFloat) -> CGPoint"
    );
    const footPointBody = swiftFunctionBody(
      routeSource,
      "private func routeCharacterFootPoint(progressIndex: Int, viewHeight: CGFloat) -> CGPoint"
    );

    expect(characterPositionBody).toContain("routeCharacterFootPoint(progressIndex: routeStepIndex");
    expect(footPointBody).toContain("screenWidth * 0.425");
    expect(footPointBody).toContain("viewHeight * 0.716");
    expect(footPointBody).toContain("crystalPosition(index: progressIndex - 1");
  });

  it("maps the first completed task to the first crystal instead of skipping ahead by lifetime rounds", () => {
    const normalizedBody = swiftFunctionBody(
      routeSource,
      "private func normalizedRouteStepIndex(for rounds: Int) -> Int"
    );
    const roundChangeBody = swiftFunctionBody(
      routeSource,
      "private func handleRouteRoundChange(oldValue: Int, newValue: Int)"
    );

    expect(normalizedBody).toContain("loopingRouteStepIndex(for: rounds)");
    expect(roundChangeBody).toContain("collectedCrystalIndex(for: newValue)");
    expect(roundChangeBody).toContain("hiddenCrystalIndices.removeAll()");
    expect(roundChangeBody).not.toContain("hiddenCrystalIndices.insert(collectedIndex)");
    expect(roundChangeBody).toContain("flyingCrystalIndex = collectedIndex");
  });

  it("keeps every later settlement moving to a next crystal instead of clamping at the route end", () => {
    const loopingBody = swiftFunctionBody(
      routeSource,
      "private func loopingRouteStepIndex(for rounds: Int) -> Int"
    );
    const collectedBody = swiftFunctionBody(
      routeSource,
      "private func collectedCrystalIndex(for rounds: Int) -> Int"
    );
    const crystalPositionBody = swiftFunctionBody(
      routeSource,
      "private func crystalPosition(index: Int, viewHeight: CGFloat) -> CGPoint"
    );
    const highlightedBody = routeSource.match(
      /private var highlightedCrystalIndex: Int\? \{[\s\S]*?\n    \}/,
    )?.[0];

    expect(loopingBody).toContain("((rounds - 1) % activeRouteNodeSpots.count) + 1");
    expect(collectedBody).toContain("loopingRouteStepIndex(for: rounds) - 1");
    expect(crystalPositionBody).toContain("loopingCrystalIndex(for: index)");
    expect(highlightedBody).toContain("loopingRouteStepIndex(for: routeStepIndex + 1) - 1");
    expect(routeSource).not.toContain("hiddenCrystalIndices.contains(collectedIndex) || hiddenCrystalIndices.count >= activeRouteNodeSpots.count");
    expect(routeSource).not.toContain("min(max(rounds, 0), pathCrystalSpots.count)");
    expect(routeSource).not.toContain("min(max(rounds - 1, 0), pathCrystalSpots.count - 1)");
  });

  it("keeps collected route crystals visible when the home route remounts", () => {
    const syncBody = swiftFunctionBody(
      routeSource,
      "private func syncHiddenCrystalsWithRouteProgress(rounds: Int)"
    );
    const collectedSetBody = swiftFunctionBody(
      routeSource,
      "private func collectedCrystalIndices(for rounds: Int) -> Set<Int>"
    );
    const roundChangeBody = swiftFunctionBody(
      routeSource,
      "private func handleRouteRoundChange(oldValue: Int, newValue: Int)"
    );

    expect(routeSource).toContain("syncHiddenCrystalsWithRouteProgress(rounds: routeProgressStep)");
    expect(routeSource).toContain("let startRounds = routeAdvanceStartRounds ?? max(0, routeProgressStep - 1)");
    expect(routeSource).toContain("syncHiddenCrystalsWithRouteProgress(rounds: startRounds)");
    expect(syncBody).toContain("hiddenCrystalIndices.removeAll()");
    expect(collectedSetBody).toContain("let completedInLoop = rounds % activeRouteNodeSpots.count");
    expect(collectedSetBody).toContain("Set(0..<completedInLoop)");
    expect(roundChangeBody).not.toContain("hiddenCrystalIndices.insert(collectedIndex)");
  });

  it("settles a manually completed task with a positive elapsed second so completion is not logged as failed", () => {
    const settlementBody = swiftFunctionBody(
      layoutSource,
      "private func finalizeTaskSettlement(focusStepVictoryTitle: String? = nil)"
    );

    expect(settlementBody).toContain("let settlementElapsedSeconds = positiveSettlementElapsedSeconds");
    expect(settlementBody).toContain("tasks[idx].actualSeconds = settlementElapsedSeconds");
    expect(settlementBody).toContain("let secs = max(0, settlementElapsedSeconds)");
    expect(settlementBody).toContain("elapsedSeconds: settlementElapsedSeconds");
    expect(settlementBody).not.toContain("tasks[idx].actualSeconds = elapsedSeconds");
  });

  it("plays completion and collection sounds during the crystal route animation", () => {
    expect(routeSource).toContain("import AudioToolbox");
    expect(routeSource).toContain("playRouteAdvanceSound()");
    expect(routeSource).toContain("playCrystalCollectSound()");
    expect(routeSource).toContain("AudioServicesPlaySystemSound");
  });

  it("shows a confetti celebration only after the route crystal is collected", () => {
    const roundChangeBody = swiftFunctionBody(
      routeSource,
      "private func handleRouteRoundChange(oldValue: Int, newValue: Int)"
    );

    expect(routeSource).toContain("@State private var showRouteRewardConfetti = false");
    expect(routeSource).toContain("routeRewardConfettiOverlay");
    expect(routeSource).toContain("private func triggerRouteRewardConfetti()");
    expect(routeSource).toContain("DispatchQueue.main.asyncAfter(deadline: .now() + 3.45)");
    expect(routeSource).toContain(".easeOut(duration: 2.8 + Double(index % 7) * 0.12)");
    expect(routeSource).toContain(".delay(Double(index % 9) * 0.055)");
    expect(roundChangeBody).toContain("playCrystalCollectSound()");
    expect(roundChangeBody).toContain("triggerRouteRewardConfetti()");
    expect(roundChangeBody.indexOf("playCrystalCollectSound()")).toBeLessThan(
      roundChangeBody.indexOf("triggerRouteRewardConfetti()")
    );
  });

  it("uses 12.mp3 as the confetti celebration sound", () => {
    expect(crystalRewardSfxSource).toContain("private static var confettiPlayer: AVAudioPlayer?");
    expect(crystalRewardSfxSource).toContain("static func playConfettiCelebration()");
    expect(crystalRewardSfxSource).toContain("Bundle.main.url(forResource: \"12\", withExtension: \"mp3\")");
    expect(routeSource).toContain("ActionCrystalRewardSFX.playConfettiCelebration()");
  });

  it("plays shengxiao immediately from the crystal claim entry before route animation can be deferred", () => {
    const triggerBody = swiftFunctionBody(
      layoutSource,
      "private func triggerExpeditionRouteAdvance(fromRounds startRounds: Int)"
    );

    expect(crystalRewardSfxSource).toContain("import AVFoundation");
    expect(crystalRewardSfxSource).toContain("private static var player: AVAudioPlayer?");
    expect(crystalRewardSfxSource).toContain("Bundle.main.url(forResource: \"shengxiao\", withExtension: \"mp3\")");
    expect(crystalRewardSfxSource).toContain("let nextPlayer = try AVAudioPlayer(contentsOf: audioURL)");
    expect(crystalRewardSfxSource).toContain("player = nextPlayer");
    expect(triggerBody).toContain("ActionCrystalRewardSFX.play()");
    expect(triggerBody.indexOf("ActionCrystalRewardSFX.play()")).toBeLessThan(
      triggerBody.indexOf("pendingExpeditionRouteAdvanceStartRounds = visibleStartRounds")
    );
  });

  it("keeps beginner-expedition settlement on the starter page instead of playing the generic route home animation", () => {
    const finalizeBody = swiftFunctionBody(
      layoutSource,
      "private func finalizeTaskSettlement(focusStepVictoryTitle: String? = nil)"
    );
    const dismissBody = swiftFunctionBody(
      layoutSource,
      "private func dismissHostedVictorySettlementCover()"
    );

    expect(containerSource).toContain("static let starterGuideBeginnerExpeditionRewardRequested");
    expect(layoutSource).toContain("@State private var pendingBeginnerExpeditionRewardCelebration = false");
    expect(layoutSource).toContain("private func isBeginnerExpeditionTask(_ task: ActionTaskItem) -> Bool");
    expect(layoutSource).toContain("private func flushPendingBeginnerExpeditionRewardCelebrationIfNeeded()");
    expect(finalizeBody).toContain("if isBeginnerExpeditionTask(settledTask)");
    expect(finalizeBody).toContain("pendingBeginnerExpeditionRewardCelebration = true");
    const settlementBranches = finalizeBody.match(
      /if isBeginnerExpeditionTask\(settledTask\) \{([\s\S]*?)\n        \} else if focusAbyssCumulativeFailActivated \{([\s\S]*?)\n        \} else \{([\s\S]*?)\n        \}/,
    );
    expect(settlementBranches).toBeDefined();
    const beginnerBranch = settlementBranches?.[1] ?? "";
    const failureBranch = settlementBranches?.[2] ?? "";
    const successBranch = settlementBranches?.[3] ?? "";
    expect(beginnerBranch).toContain("pendingBeginnerExpeditionRewardCelebration = true");
    expect(beginnerBranch).toContain("settleActiveFocusAsSuccessIfNeeded(taskID: settledTask.id)");
    expect(beginnerBranch).not.toContain("triggerExpeditionRouteAdvance");
    expect(failureBranch).toContain(
      "settleActiveFocusAsFailureIfNeeded(reason: .abyssCovenantFailed)",
    );
    expect(failureBranch).not.toContain("triggerExpeditionRouteAdvance");
    expect(successBranch).toContain("settleActiveFocusAsSuccessIfNeeded(taskID: settledTask.id)");
    expect(successBranch).toContain(
      "triggerExpeditionRouteAdvance(fromRounds: routeAdvanceStartRounds)",
    );
    expect(successBranch.indexOf("settleActiveFocusAsSuccessIfNeeded")).toBeLessThan(
      successBranch.indexOf("triggerExpeditionRouteAdvance"),
    );
    expect(successBranch.match(/triggerExpeditionRouteAdvance/g)).toHaveLength(1);
    expect(dismissBody).toContain("flushPendingBeginnerExpeditionRewardCelebrationIfNeeded()");
    expect(layoutSource).toContain("name: .starterGuideBeginnerExpeditionRewardRequested");
  });

  it("binds displayed route crystal totals to the persisted crystal balance", () => {
    expect(routeSource).toContain("@AppStorage(\"game_total_coins_v1\") private var liveRouteCrystalBalance: Int = 0");
    expect(routeSource).toContain("private var displayedActionCrystals: Int");
    expect(routeSource).toContain("private var displayedTotalCrystals: Int");
    expect(routeSource).toContain("max(model.actionCrystals, liveRouteCrystalBalance)");
    expect(routeSource).toContain("max(model.totalCrystals, liveRouteCrystalBalance)");
    expect(routeSource).toContain("value: displayedActionCrystals");
    expect(routeSource).toContain("value: \"\\(displayedTotalCrystals)\"");
  });

  it("renders the top-left plan card as the main goal card without changing the surrounding route page", () => {
    const planCardBody = swiftFunctionBody(
      routeSource,
      "private var todayPlanCard: some View"
    );

    expect(planCardBody).toContain("Text(\"主线目标\")");
    expect(planCardBody).toContain("Button(action: onEditMainGoal)");
    expect(planCardBody).toContain("Text(model.mainGoalTitle)");
    expect(planCardBody).toContain("Text(model.mainGoalDeadline)");
    expect(planCardBody).toContain("Text(\"总进度\")");
    expect(planCardBody).toContain("Text(\"\\(model.mainGoalProgressPercent)%\")");
    expect(planCardBody).toContain("Text(\"还需 \\(model.crystalsRemaining) 枚晶石\")");
    expect(planCardBody).toContain("mainGoalProgressBar");
    expect(planCardBody).not.toContain("Text(\"今日计划\")");
    expect(planCardBody).not.toContain("displayPlanItems");
    expect(planCardBody).not.toContain("onOpenDailyReview");
    expect(routeSource).toContain("private var lifeRouteHeader: some View");
    expect(routeSource).toContain("todayPlanCard");
  });

  it("toggles an immersive route mode while keeping route crystals visible", () => {
    const body = swiftFunctionBody(
      routeSource,
      "var body: some View"
    );
    const backgroundBody = swiftFunctionBody(
      routeSource,
      "private var backgroundTapSurface: some View"
    );

    expect(routeSource).toContain("@State private var hudPanelsVisible = true");
    expect(routeSource).toContain("private func toggleHUDPanels()");
    expect(backgroundBody).toContain(".contentShape(Rectangle())");
    expect(backgroundBody).toContain(".onTapGesture(perform: toggleHUDPanels)");
    expect(backgroundBody).toContain(".allowsHitTesting(true)");
    expect(body).toContain("if hudPanelsVisible {\n                flyingCrystalOverlay(viewHeight: mapH)");
    expect(body).toContain("if hudPanelsVisible {\n                lifeRouteHeader");
    expect(body).toContain("pathCrystalDecorations(viewHeight: mapH)");
    expect(body).not.toContain("if hudPanelsVisible {\n                pathCrystalDecorations(viewHeight: mapH)");
    expect(body).toContain("routeCharacterTapTargets(viewHeight: mapH)");
    expect(body.indexOf("routeCharacterTapTargets(viewHeight: mapH)")).toBeGreaterThan(
      body.indexOf("if hudPanelsVisible {\n                flyingCrystalOverlay(viewHeight: mapH)")
    );
  });

  it("does not render the extra start-area crystal beside the route character", () => {
    const spotsBody = swiftFunctionBody(
      routeSource,
      "private var pathCrystalSpots: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat)]"
    );
    const spots = [...spotsBody.matchAll(/\((0\.\d+), (0\.\d+), \d+, \d+\)/g)].map((match) => ({
      x: Number(match[1]),
      y: Number(match[2]),
    }));

    expect(spots.length).toBeGreaterThan(8);
    expect(spots).not.toContainEqual(
      expect.objectContaining({
        x: expect.closeTo(0.391, 3),
        y: expect.closeTo(0.634, 3),
      }),
    );
  });

  it("renders the mountain route with visible crystal nodes instead of plate placeholders", () => {
    const decorationsBody = swiftFunctionBody(
      routeSource,
      "private func pathCrystalDecorations(viewHeight: CGFloat) -> some View"
    );

    expect(routeSource).toContain('static let routePlate = "f29"');
    expect(routeSource).toContain('static let routePlateLit = "1e1f"');
    expect(routeSource).toContain('static let routePlateDark = "9210"');
    expect(routeSource).toContain('static let routeCrystalLit = "97e8"');
    expect(routeSource).toContain('static let routeCrystalDark = "97e8"');
    expect(routeSource).toContain("private var activeRouteNodeCount: Int");
    expect(routeSource).toContain("max(pathCrystalSpots.count, displayPlanItems.count)");
    expect(routeSource).toContain("private func routeNodeAsset(index: Int, isCompleted: Bool) -> String");
    expect(routeSource).toContain("return AEHR.routeCrystalLit");
    expect(routeSource).not.toContain("return isCompleted ? AEHR.routePlateLit : AEHR.routePlateDark");
    expect(decorationsBody).not.toContain("routeTrack(viewHeight: viewHeight)");
    expect(routeSource).toContain("ForEach(Array(activeRouteNodeSpots.enumerated()), id: \\.offset)");
    expect(routeSource).toContain("routeStepMarker(index: index, spot: spot, isCompleted: isCompleted, isHighlighted: isHighlighted)");
    expect(routeSource).toContain("activeRouteNodeSpots");
    expect(routeSource).not.toContain("pathCrystalSpots.enumerated()");
  });

  it("passes current main-task focus steps into the route so completed steps do not remove nodes", () => {
    const modelBody = swiftFunctionBody(
      layoutSource,
      "private func expeditionRouteHomeModel(taskRows: [ActionTaskItem], home: ExpeditionHomeSnapshot) -> ActionExpeditionHomeReplica.Model"
    );

    expect(layoutSource).toContain("private func expeditionRoutePlanItems(for task: ActionTaskItem) -> [ActionExpeditionHomeReplica.PlanItem]");
    expect(modelBody).toContain("let routePlanItems = home.mainTask.map { expeditionRoutePlanItems(for: $0) } ?? []");
    expect(modelBody).toContain("todayPlanItems: routePlanItems");
    expect(modelBody).toContain("todayPlanCompletedCount: routePlanItems.filter(\\.isCompleted).count");
    expect(modelBody).not.toContain("let active = taskRows.filter { $0.status != .completed }");
    expect(modelBody).not.toContain("let planRows = taskRows");
  });

  it("keeps an unreached one-step route as visible mountain crystals instead of a hidden bottom node", () => {
    const displayItemsBody = swiftFunctionBody(
      routeSource,
      "private var displayPlanItems: [PlanItem]"
    );
    const completedCountBody = routeSource.match(
      /private var completedRouteNodeCount: Int \{[\s\S]*?\n    \}/,
    )?.[0];
    const spotsBody = swiftFunctionBody(
      routeSource,
      "private var activeRouteNodeSpots: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat)]"
    );
    const pathSpotsBody = swiftFunctionBody(
      routeSource,
      "private var pathCrystalSpots: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat)]"
    );
    const crystalSizes = [...pathSpotsBody.matchAll(/\(0\.\d+, 0\.\d+, (\d+), (\d+)\)/g)].map((match) => ({
      w: Number(match[1]),
      h: Number(match[2]),
    }));

    expect(displayItemsBody).toContain('PlanItem(id: "route-endpoint", title: model.mainGoalTitle, isCompleted: false)');
    expect(displayItemsBody).not.toContain("完成 AI 测试用例修复");
    expect(displayItemsBody).not.toContain("设计关键页面 UI");
    expect(completedCountBody).not.toContain("routeProgressStep");
    expect(crystalSizes.every(({ w, h }) => w >= 32 && h >= 45)).toBe(true);
    expect(spotsBody).toContain("Array(pathCrystalSpots.prefix(count))");
    expect(spotsBody).not.toContain("return [(0.50, 0.845, 76, 88)]");
  });

  it("opens a first-step action card dialog from the route character and action-card button", () => {
    expect(routeSource).toContain("@State private var showFirstStepActionDialog = false");
    expect(routeSource).toContain("private func presentFirstStepActionDialog(source: String = \"unknown\")");
    expect(routeSource).toContain("private func startFirstStepActionFromDialog()");
    expect(routeSource).toContain("print(\"[ActionExpeditionHomeReplica] presentFirstStepActionDialog source=\\(source)\")");
    expect(routeSource).toContain("presentFirstStepActionDialog(source: \"route_character\")");
    expect(routeSource).toContain("presentFirstStepActionDialog(source: \"first_step_hint\")");
    expect(routeSource).toContain("presentFirstStepActionDialog(source: \"action_card_tool\")");
    expect(routeSource).toContain(".onReceive(NotificationCenter.default.publisher(for: .actionRequestOpenFirstStepDialog))");
    expect(routeSource).toContain("presentFirstStepActionDialog(source: source)");
    expect(routeSource).toContain("routeCharacterTapTargets(viewHeight: mapH)");
    expect(routeSource).toContain("private func routeCharacterTapTargets(viewHeight: CGFloat) -> some View");
    expect(routeSource).toContain("backgroundTapSurface");
    expect(routeSource).toContain("private var backgroundTapSurface: some View");
    expect(routeSource).toContain(".allowsHitTesting(true)");
    expect(routeSource).toContain("Button(action: { presentFirstStepActionDialog(source: \"route_character\") })");
    expect(routeSource).toContain("return Button(action: { presentFirstStepActionDialog(source: \"first_step_hint\") }) {\n            HStack");
    expect(routeSource).toContain("toolButton(asset: AEHR.actionCard, label: \"行动卡\", showsDot: true, action: { presentFirstStepActionDialog(source: \"action_card_tool\") })");
    expect(routeSource).toContain(".frame(width: max(glowSize, characterW, AEHR.sp(96, width: screenWidth)), height: max(glowSize, characterH, AEHR.sp(96, width: screenWidth)))");
    expect(routeSource).toContain(".contentShape(Rectangle())");
    expect(routeSource).toContain(".zIndex(12)");
    expect(routeSource).toContain(".zIndex(13)");
    const routeTargetsBody = swiftFunctionBody(
      routeSource,
      "private func routeCharacterTapTargets(viewHeight: CGFloat) -> some View"
    );
    expect(routeTargetsBody).not.toContain(".frame(width: screenWidth, height: screenHeight)");
    expect(routeTargetsBody).toContain("pathCharacterMarker(viewHeight: viewHeight)");
    expect(routeTargetsBody).toContain("firstStepHintOverlay(viewHeight: viewHeight)");
    expect(routeSource.indexOf("routeCharacterTapTargets(viewHeight: mapH)")).toBeLessThan(
      routeSource.indexOf("lifeRouteHeader")
    );
    expect(layoutSource).not.toContain("expeditionRouteCharacterTapProxy");
    expect(layoutSource).not.toContain("parent_route_character_proxy");
    expect(layoutSource).toContain("@State private var suppressExpeditionRouteCharacterTapProxy = false");
    expect(routeSource).toContain("let onFirstStepDialogOverlayActiveChanged: (Bool) -> Void");
    expect(layoutSource).toContain("onFirstStepDialogOverlayActiveChanged: { active in");
    expect(layoutSource).toContain("if suppressExpeditionRouteCharacterTapProxy != active");
    expect(layoutSource).not.toContain(".onReceive(NotificationCenter.default.publisher(for: .actionFirstStepDialogOverlayActiveChanged))");
    expect(routeSource).toContain("if showFirstStepActionDialog");
    expect(routeSource).toContain("firstStepActionDialog");
    expect(routeSource).toContain("let cardW = min(screenWidth - 28, 342 * AEHR.s(screenWidth))");
    expect(routeSource).toContain("return ZStack {");
    expect(routeSource).not.toContain("return ZStack(alignment: .top)");
    expect(routeSource).not.toContain(".padding(.top, safeAreaTop + AEHR.sp(64, width: screenWidth))");
    expect(routeSource).toContain("assetImage(AEHR.firstStepHero,");
    expect(routeSource).toContain("assetImage(AEHR.firstStepDoc,");
    expect(routeSource).toContain("asset: AEHR.firstStepFlag");
    expect(routeSource).toContain("asset: AEHR.firstStepReward");
    expect(routeSource).toContain("Text(\"今日第一步\")");
    expect(routeSource).toContain("Text(\"修复 1 条 AI 测试案例\")");
    expect(routeSource).toContain("Text(\"开始这一局\")");
    expect(routeSource).toContain("@State private var showFirstStepAIBreakdownDialog = false");
    expect(routeSource).toContain("private func postFirstStepDialogOverlayActive(_ isActive: Bool)");
    expect(routeSource).toContain("DispatchQueue.main.async");
    expect(routeSource).toContain("self.onFirstStepDialogOverlayActiveChanged(isActive)");
    expect(routeSource).not.toContain("NotificationCenter.default.post(name: .actionFirstStepDialogOverlayActiveChanged, object: isActive)");
    expect(routeSource).toContain("private func presentFirstStepAIBreakdownDialog()");
    expect(routeSource).toContain("private func dismissFirstStepAIBreakdownDialog()");
    expect(routeSource).toContain("if showFirstStepAIBreakdownDialog");
    expect(routeSource).toContain("firstStepAIBreakdownDialog");
    expect(routeSource).toContain("Button(action: presentFirstStepAIBreakdownDialog)");
    expect(routeSource).toContain("Text(\"你为什么不想做这一步？\")");
    expect(routeSource).toContain("Text(\"告诉我原因，我帮你调整更合适的第一步\")");
    expect(routeSource).toContain("static let aiBreakdownHero = \"749c\"");
    expect(routeSource).toContain("static let aiBreakdownTooHard = \"9a6b\"");
    expect(routeSource).toContain("static let aiBreakdownGuide = \"b31\"");
    expect(routeSource).toContain("static let aiBreakdownPriority = \"e7d8\"");
    expect(routeSource).toContain("static let aiBreakdownSwap = \"e80\"");
    expect(routeSource).toContain("static let aiBreakdownEdit = \"068\"");
    expect(routeSource).toContain("firstStepAIBreakdownOption(index: 1, asset: AEHR.aiBreakdownTooHard, title: \"太难 / 太大\", subtitle: \"我想把它拆成更小一步\")");
    expect(routeSource).toContain("firstStepAIBreakdownOption(index: 2, asset: AEHR.aiBreakdownGuide, title: \"不知道怎么做\", subtitle: \"需要具体步骤和指引\")");
    expect(routeSource).toContain("firstStepAIBreakdownOption(index: 3, asset: AEHR.aiBreakdownPriority, title: \"不是我现在最重要的事\", subtitle: \"帮我重新判断优先级\")");
    expect(routeSource).toContain("firstStepAIBreakdownOption(index: 4, asset: AEHR.aiBreakdownSwap, title: \"我想换一个\", subtitle: \"换一个更合适的第一步\")");
    expect(routeSource).toContain("firstStepAIBreakdownOption(index: 5, asset: AEHR.aiBreakdownEdit, title: \"我自己编辑\", subtitle: \"我想自己调整这一步\")");
    expect(routeSource).toContain("let cardW = min(screenWidth - 36 * modalScale, 358 * modalScale)");
    expect(routeSource).toContain("assetImage(AEHR.aiBreakdownHero, width: 82 * modalScale, height: 58 * modalScale)");
    expect(routeSource).toContain(".padding(.top, 16 * modalScale)");
    expect(routeSource).toContain(".padding(.top, 14 * modalScale)");
    expect(routeSource).toContain(".padding(.bottom, 16 * modalScale)");
    expect(routeSource).toContain(".frame(height: 58 * modalScale)");
    expect(routeSource).toContain("assetImage(asset, width: 52 * modalScale, height: 46 * modalScale)");

    const presentDialogBody = swiftFunctionBody(
      routeSource,
      "private func presentFirstStepActionDialog(source: String = \"unknown\")"
    );
    expect(presentDialogBody).toContain("postFirstStepDialogOverlayActive(true)");
    const dismissDialogBody = swiftFunctionBody(
      routeSource,
      "private func dismissFirstStepActionDialog()"
    );
    expect(dismissDialogBody).toContain("postFirstStepDialogOverlayActive(false)");
    const startDialogBody = swiftFunctionBody(
      routeSource,
      "private func startFirstStepActionFromDialog()"
    );
    expect(startDialogBody).toContain("postFirstStepDialogOverlayActive(false)");

    const firstHintBody = swiftFunctionBody(
      routeSource,
      "private func firstStepHintOverlay(viewHeight: CGFloat) -> some View"
    );
    expect(firstHintBody).not.toContain(".allowsHitTesting(false)");

    const replicaCallStart = layoutSource.indexOf("ActionExpeditionHomeReplica(");
    expect(replicaCallStart).toBeGreaterThanOrEqual(0);
    const onStartFocusStart = layoutSource.indexOf("onStartFocus:", replicaCallStart);
    const onOpenActionCardStart = layoutSource.indexOf("onOpenActionCard:", onStartFocusStart);
    const onStartFocusClosure = layoutSource.slice(onStartFocusStart, onOpenActionCardStart);

    expect(onStartFocusClosure).toContain("showExpeditionTaskListPage = false");
    expect(onStartFocusClosure).toContain("startExpeditionFocusFromHome()");
    expect(onStartFocusClosure).not.toContain("showExpeditionTaskListPage = true");
  });

  it("keeps the global companion pet visible on the action home while hiding only the old bottom bar", () => {
    const syncBody = swiftFunctionBody(
      layoutSource,
      "private func syncBottomBarVisibilityForActionFlow()"
    );
    expect(syncBody).toContain("let hideBarOnExpeditionHome = flow == .main && !showExpeditionTaskListPage");
    expect(syncBody).toContain("postActionOverlayChrome(hideBar: hideBar)");

    const postBody = swiftFunctionBody(
      layoutSource,
      "private func postActionOverlayChrome(hideBar: Bool)"
    );
    expect(postBody).toContain("let hideCompanionOrb = focusImmersive || flow != .main || showFocusStepEntryCover || showSOPAssistCover");
    expect(postBody).toContain("NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: hideCompanionOrb)");
    expect(postBody).not.toContain("NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: suppressChrome)");
  });
});
