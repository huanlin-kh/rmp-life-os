import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync(
  "mylifeos/mylifeos/Views/StarterGuidePage.swift",
  "utf8",
);

describe("Starter guide Goal Path Architect flow", () => {
  it("automatically enters the dedicated architecture state loop", () => {
    expect(source).toContain("enum GoalDecompositionViewState");
    expect(source).toContain("startGoalDecomposition()");
    expect(source).toContain("await analyzeGoalReadiness(");
    expect(source).toContain("GoalReadinessEngine.evaluate(profile)");
    expect(source).toContain("GoalPathArchitectAIService().generate(");
    expect(source).toContain("GoalPathQualityGate().evaluate(");
    expect(source).not.toContain("GoalDecomposerAIService().decompose(");
    expect(source).not.toContain("GrowthPathCompressorAIService().compress(");
    expect(source).toContain("goalDecompositionRequestID");
  });

  it("persists validated output before unlocking route generation", () => {
    expect(source).toContain("updateAcceptedGoalPathArchitecture(");
    expect(source).toContain("LegacyGoalDecompositionAdapter.make(from: architecture)");
    expect(source).toContain("LegacyGoalDecompositionAdapter.makeSummary(from: architecture)");
    expect(source).toContain("goalDecompositionState = .succeeded(decomposition)");
    expect(source).toContain("decomposition.milestones.map(\\.title)");
  });

  it("offers explicit retry states and removes the local template bypass", () => {
    expect(source).toContain("重新生成");
    expect(source).toContain("重新生成路径");
    expect(source).toContain("正在生成里程碑证据");
    expect(source).not.toContain("starterGuidePathMilestones(goal:");
    expect(source).not.toContain("找出今天能启动的第一步");
  });

  it("requires a successful decomposition before calling route AI", () => {
    const start = source.indexOf(
      "private func generatePathPlanningMapWithAI(",
    );
    const end = source.indexOf(
      "private func starterGuideRouteChatHistory",
      start,
    );
    const method = source.slice(start, end);
    expect(method).toMatch(/case \.succeeded\(let decomposition/);
    expect(method).toMatch(/case \.routeFailed\(let decomposition/);
    expect(method).toContain("else { return }");
    expect(method.indexOf("decomposition.milestones.map(\\.title)")).toBeLessThan(
      method.indexOf("expeditionGenerateLevels("),
    );
  });
});
