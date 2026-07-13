import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const pagePath = "mylifeos/mylifeos/Views/RankPromotionCinematicOverlay.swift";
const layoutPath = "mylifeos/mylifeos/Views/ActionPageLayout.swift";

describe("rank promotion result presentation", () => {
  it("removes the gold-light cinematic component", () => {
    expect(existsSync(pagePath)).toBe(false);
  });

  it("opens the existing promotion result directly", () => {
    const source = readFileSync(layoutPath, "utf8");
    expect(source).not.toContain("case promotionCinematic");
    expect(source).not.toContain("RankPromotionCinematicOverlay(");
    expect(source).not.toContain("beginPromotionCinematic(");
    expect(source).toContain("@State private var rankPromotionCelebrationContext: ActionRankPromotionCelebrationContext?");
    expect(source).toContain(".fullScreenCover(item: $rankPromotionCelebrationContext");
    expect(source).toContain("rankPromotionCelebrationContext = ActionRankPromotionCelebrationContext(");
    expect(source).not.toContain("@State private var showDebugRankPromotionResult = false");
    expect(source).toContain("gameState.rankIndex = next");
    expect(source).toContain("flow = .promotionCelebrate");
  });
});
