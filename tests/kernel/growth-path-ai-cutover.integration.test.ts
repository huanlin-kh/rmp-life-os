import { readFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();

describe("Growth Path AI cutover integration", () => {
  test("carries validated provider audit through the goal-analysis adapter", () => {
    expect(execFileSync("bash", [join(root, "scripts/run-growth-path-ai-generator-tests.sh")], { cwd: root, encoding: "utf8" }).trim()).toBe('{"failures":[],"passed":14}');
  }, 30_000);
  test("composes Growth Path AI only behind the existing Coordinator entry", () => {
    const coordinator = readFileSync(join(root, "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift"), "utf8");
    expect(coordinator).toContain("PlanningGrowthPathAIGenerator(");
    expect(coordinator).toContain("GoalPathArchitectAIService().generateWithAudit");
    expect(coordinator).not.toContain("repository: PlanningGrowthPathAI");
  });
  test("atomically appends generation audit only in the roadmap installation transition", () => {
    const reducer = readFileSync(join(root, "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift"), "utf8");
    expect(reducer).toMatch(/case let \.installRoadmap\(goal, roadmapVersion, roadmap, stages, generationAudit\)/);
    expect(reducer).toContain("aiGenerations: generationAudit.map { aggregate.aiGenerations + [$0] }");
  });
});
