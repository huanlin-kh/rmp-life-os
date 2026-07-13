import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const viewPath =
  "mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift";
const viewSource = existsSync(viewPath) ? readFileSync(viewPath, "utf8") : "";
const starterSource = readFileSync(
  "mylifeos/mylifeos/Views/StarterGuidePage.swift",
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

describe("starter guide growth path confirmation", () => {
  it("renders every visual section in one fixed sea-island screen", () => {
    expect(existsSync(viewPath)).toBe(true);
    const backgroundBody = swiftFunctionBody(
      viewSource,
      "private func growthPathBackground(",
    );
    expect(backgroundBody).toContain('Image("5aa")');
    expect(backgroundBody).toContain(".scaledToFill()");
    expect(backgroundBody).not.toContain("LinearGradient(");
    expect(backgroundBody).not.toContain('Image("0c9f")');
    expect(viewSource).not.toContain('Image("7f11")');
    expect(viewSource).not.toContain("ScrollView(.vertical");
    expect(viewSource).toContain('Text("AI 已理解你的目标")');
    expect(viewSource).toContain('title: "你的目标"');
    expect(viewSource).toContain('title: "AI 理解的成长路径"');
    expect(viewSource).toContain('title: "下一步"');
    expect(viewSource).toContain('Text("开始定位我的起点")');
    expect(viewSource).toContain('Text("预计回答 2～5 个问题")');
  });

  it("renders the captured goal, period and validated compressed growth stages", () => {
    expect(viewSource).toContain("let goal: String");
    expect(viewSource).toContain("let completionPeriod: String");
    expect(viewSource).toContain("let summaryPath: SummaryGrowthPath");
    expect(viewSource).toContain("Text(goal)");
    expect(viewSource).toContain("Text(completionPeriod)");
    expect(viewSource).toContain("ForEach(Array(summaryPath.summaryPath.enumerated())");
    expect(viewSource).toContain("node.title");
    expect(viewSource).not.toContain("levels: [ExpeditionGeneratedLevel]");
    expect(viewSource).not.toContain("level.title");
    expect(viewSource).not.toContain("产品设计");
    expect(viewSource).not.toContain("核心开发");
    expect(viewSource).not.toContain("正式发布");
  });

  it("uses compact single-screen metrics and the complete 3f30 asset", () => {
    expect(viewSource).toContain('Image("3f30")');
    expect(viewSource).toContain(".scaledToFit()");
    expect(viewSource).toContain("size: 24 * s");
    expect(viewSource).toContain("size: 16 * s");
    expect(viewSource).toContain("size: 18 * s");
    expect(viewSource).toContain("size: 14 * s");
    expect(viewSource).toContain("width: 36 * s, height: 36 * s");
    expect(viewSource).toContain("height: 50 * s");
  });

  it("keeps the complete card stack below the island building", () => {
    expect(viewSource).toContain(
      "private let islandBuildingClearance: CGFloat = 78",
    );

    const titleIndex = viewSource.indexOf("titleSection(scale: s)");
    const clearanceIndex = viewSource.indexOf(
      ".frame(height: islandBuildingClearance * s)",
    );
    const goalCardIndex = viewSource.indexOf("goalCard(scale: s)");

    expect(titleIndex).toBeGreaterThanOrEqual(0);
    expect(clearanceIndex).toBeGreaterThan(titleIndex);
    expect(goalCardIndex).toBeGreaterThan(clearanceIndex);
  });

  it("persists route levels and publishes the compressed path before Position AI", () => {
    expect(starterSource).toContain("currentStep == 5");
    expect(starterSource).toContain("StarterGuideGrowthPathConfirmationView(");

    const publishBody = swiftFunctionBody(
      starterSource,
      "private func publishStarterGuideRoute(",
    );
    expect(publishBody.indexOf("setGeneratedLevels(levels, for: .expedition)"))
      .toBeLessThan(publishBody.indexOf("presentGrowthPathConfirmation("));
    expect(publishBody).not.toContain("onRouteGenerated()");
    expect(publishBody).toContain("goal: goal");
    expect(publishBody).toContain("completionPeriod: period");
    expect(publishBody).toContain("summaryPath: summaryPath");
  });

  it("uses one guarded CTA to enter the existing Position AI flow", () => {
    const startBody = swiftFunctionBody(
      starterSource,
      "private func startPositioningFromGrowthPath()",
    );
    expect(startBody).toContain("guard currentStep == 5");
    expect(startBody).toContain("!isStartingPositioning");
    expect(startBody).toContain("!growthPathSummary.summaryPath.isEmpty");
    expect(startBody).toContain("isStartingPositioning = true");
    expect(startBody).toContain("onRouteGenerated()");
  });
});
