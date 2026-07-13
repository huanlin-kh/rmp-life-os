import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync(
  "mylifeos/mylifeos/Views/TerritoryPlanningGrowthPathPage.swift",
  "utf8",
);

describe("TerritoryPlanningGrowthPathPage hit testing", () => {
  it("does not disable hit testing on the footer button container", () => {
    const bottomOverlay = source.match(
      /\.overlay\(alignment: \.bottom\) \{([\s\S]*?)\n            \}\n            \.frame\(width:/,
    )?.[1];

    expect(bottomOverlay).toBeDefined();
    expect(bottomOverlay).toContain("footerButtons(scale: s)");

    const afterFooterButtons = bottomOverlay!.slice(
      bottomOverlay!.indexOf("footerButtons(scale: s)"),
    );

    expect(afterFooterButtons).not.toContain(".allowsHitTesting(false)");
  });

  it("keeps stage cluster hit testing scoped to the visible tap targets", () => {
    const clusterBody = source.match(
      /private func stageMarkerCluster\([\s\S]*?\n    \}\n\n    private func selectStage/,
    )?.[0];

    expect(clusterBody).toBeDefined();
    expect(clusterBody).not.toMatch(
      /\n        \}\n        \.allowsHitTesting\(tappable\)\n    \}/,
    );
  });
});
