import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const productionFlowViews = [
  "ActionExpeditionHomeReplica.swift", "ActionFocusStepChecklistPage.swift",
  "ActionFocusStepPage.swift", "AlliancePageContent.swift", "BackpackPageLayout.swift",
  "BasePageLayout.swift", "BlueprintLevelRoutePage.swift", "CognitiveCardDetailView.swift",
  "CompanionReviewAdjustPickerOverlay.swift", "CompanionTodaySessionPickerOverlay.swift",
  "CottageDecorationModePageLayout.swift", "HonorHallPageLayout.swift",
  "HonorReviewPageLayout.swift", "InsightBeautyPlanSOPView.swift",
  "InsightBlockageWorkbenchView.swift", "InsightFeedbackAdjustPage.swift",
  "InsightGrowthRecordView.swift", "InsightThreeStepReframeView.swift",
  "InsightTodayExecutionPage.swift", "InsightTroubleDetailView.swift",
  "MyCottagePageLayout.swift", "MyPartnerPageLayout.swift",
  "RankPromotionPosterView.swift", "SeaBreezeShopPageLayout.swift",
] as const;

function productionSource(file: string): string {
  return readFileSync(`mylifeos/mylifeos/Views/${file}`, "utf8").split(/#Preview\b/)[0];
}

function forbiddenLines(source: string): string[] {
  return source.split("\n").filter((line) => {
    const trimmed = line.trim();
    if (trimmed.startsWith("//")) return false;
    if (trimmed.includes("@AppStorage") && !trimmed.includes("AppAppearanceStore.modeKey")) return true;
    return /@EnvironmentObject[^\n]*GameState|@ObservedObject[^\n]*(CognitionViewModel|ExpeditionBlueprintStore)|\bCognitionViewModel\b|\bLegacyRuntimeBoundary\b|\bUserDefaults\.standard\b|\bProMembershipStore\.(activatePro|deactivatePro)\b|\bMainLineTaskFocusPrefsStore\.save\b/.test(line);
  });
}

describe("MVP-T14 production View source guard", () => {
  test("rejects direct writable authority and service calls from every admitted View", () => {
    const failures = productionFlowViews.flatMap((file) =>
      forbiddenLines(productionSource(file)).map((line) => `${file}: ${line.trim()}`),
    );
    expect(failures).toEqual([]);
  });

  test("does not let comments or string decoys satisfy the boundary", () => {
    const decoy = [
      "// @EnvironmentObject private var gameState: GameState",
      "let message = \"applicationIntent\"",
      "@AppStorage(\"game_total_coins_v1\") private var coins = 0",
    ].join("\n");
    expect(forbiddenLines(decoy)).toEqual([
      "@AppStorage(\"game_total_coins_v1\") private var coins = 0",
    ]);
  });
});
