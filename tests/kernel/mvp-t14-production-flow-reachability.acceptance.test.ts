import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

export const productionFlowViews = [
  "ActionExpeditionHomeReplica.swift",
  "ActionFocusStepChecklistPage.swift",
  "ActionFocusStepPage.swift",
  "AlliancePageContent.swift",
  "BackpackPageLayout.swift",
  "BasePageLayout.swift",
  "BlueprintLevelRoutePage.swift",
  "CognitiveCardDetailView.swift",
  "CompanionReviewAdjustPickerOverlay.swift",
  "CompanionTodaySessionPickerOverlay.swift",
  "CottageDecorationModePageLayout.swift",
  "HonorHallPageLayout.swift",
  "HonorReviewPageLayout.swift",
  "InsightBeautyPlanSOPView.swift",
  "InsightBlockageWorkbenchView.swift",
  "InsightFeedbackAdjustPage.swift",
  "InsightGrowthRecordView.swift",
  "InsightThreeStepReframeView.swift",
  "InsightTodayExecutionPage.swift",
  "InsightTroubleDetailView.swift",
  "MyCottagePageLayout.swift",
  "MyPartnerPageLayout.swift",
  "RankPromotionPosterView.swift",
  "SeaBreezeShopPageLayout.swift",
] as const;

describe("MVP-T14 production reachability inventory", () => {
  test("freezes exactly the 24 admitted production surfaces", () => {
    expect(new Set(productionFlowViews).size).toBe(24);
    for (const file of productionFlowViews) {
      const path = `mylifeos/mylifeos/Views/${file}`;
      expect(existsSync(path), path).toBe(true);
      const production = readFileSync(path, "utf8").split(/#Preview\b/)[0];
      expect(production, `${file} must consume the single Application entry`).toContain(
        "applicationIntent",
      );
    }
  });

  test("keeps the isolated legacy starter guide outside T14", () => {
    const starter = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
    expect(starter).toContain("LegacyStarterGuidePage");
    expect(productionFlowViews).not.toContain("StarterGuidePage.swift" as never);
  });
});
