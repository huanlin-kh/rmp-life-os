import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const pageFiles = [
  {
    name: "verification goal",
    token: "TSPLG",
    source: readFileSync(
      "mylifeos/mylifeos/Views/TerritoryPlanningSetSpecificGoalPage.swift",
      "utf8",
    ),
  },
  {
    name: "growth path",
    token: "TPGP",
    source: readFileSync(
      "mylifeos/mylifeos/Views/TerritoryPlanningGrowthPathPage.swift",
      "utf8",
    ),
  },
  {
    name: "locate position",
    token: "TPLP",
    source: readFileSync(
      "mylifeos/mylifeos/Views/TerritoryPlanningLocatePositionPage.swift",
      "utf8",
    ),
  },
  {
    name: "obstacle",
    token: "TPOB",
    source: readFileSync(
      "mylifeos/mylifeos/Views/TerritoryPlanningObstaclePage.swift",
      "utf8",
    ),
  },
];

describe("territory planning secondary page chrome", () => {
  it.each(pageFiles)("uses 0Volu as the full screen background on $name", ({ source }) => {
    expect(source).toContain('static let pageBg = "0Volu"');
    expect(source).toContain("Image(");
    expect(source).toContain(".scaledToFill()");
    expect(source).toContain(".ignoresSafeArea()");
  });

  it.each(pageFiles)("keeps a working back button on $name", ({ source, token }) => {
    expect(source).toContain("let onBack: () -> Void");
    expect(source).toContain("Button(action: onBack)");
    expect(source).toContain('Image(systemName: "chevron.left")');
    expect(source).toContain(`.buttonStyle(${token}PressStyle())`);
    expect(source).toContain('.accessibilityLabel("返回")');
  });
});
