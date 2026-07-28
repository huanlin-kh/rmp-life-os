import { readFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join } from "node:path";
import { describe, expect, test } from "vitest";
import { validatePlanningAICandidate } from "../../src/core/planning-contract";

const root = process.cwd();

describe("Growth Path AI cutover integration", () => {
  test("carries validated provider audit through the goal-analysis adapter", () => {
    expect(execFileSync("bash", [join(root, "scripts/run-growth-path-ai-generator-tests.sh")], { cwd: root, encoding: "utf8" }).trim()).toBe('{"failures":[],"passed":14}');
  }, 30_000);
  test("rejects incomplete or failed audits before Roadmap persistence", () => {
    const report = JSON.parse(execFileSync("bash", [join(root, "scripts/run-growth-path-ai-cutover-tests.sh")], { cwd: root, encoding: "utf8" })) as {
      failures: string[];
      passed: number;
      invalidSaveCounts: Record<string, number>;
      generation: Record<string, unknown>;
    };
    expect(report.failures).toEqual([]);
    expect(report.passed).toBe(13);
    expect(Object.keys(report.invalidSaveCounts)).toHaveLength(12);
    expect(Object.values(report.invalidSaveCounts)).toEqual(Array(12).fill(1));
  }, 60_000);
  test("persists the canonical 21-field AIGeneration with a valid complete candidate", () => {
    const report = JSON.parse(execFileSync("bash", [join(root, "scripts/run-growth-path-ai-cutover-tests.sh")], { cwd: root, encoding: "utf8" })) as {
      generation: Record<string, unknown>;
    };
    expect(Object.keys(report.generation).sort()).toEqual([
      "completedAt", "createdAt", "entityVersion", "goalId", "id", "latencyMs", "model",
      "outputSchemaVersion", "parsedCandidate", "promptVersion", "providerRequestId", "rawResponse",
      "requestFingerprint", "responsibility", "retryCount", "schemaVersion", "startedAt", "status",
      "targetId", "updatedAt", "validationResult",
    ].sort());
    expect(validatePlanningAICandidate(report.generation.parsedCandidate).ok).toBe(true);
    expect(report.generation.validationResult).toEqual({
      knowledgeVersion: "knowledge.v1",
      ok: true,
      errors: [],
    });
  }, 60_000);
  test("composes Growth Path AI only behind the existing Coordinator entry", () => {
    const coordinator = readFileSync(join(root, "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift"), "utf8");
    expect(coordinator).toContain("PlanningGrowthPathAIGenerator(");
    expect(coordinator).toContain("GoalPathArchitectAIService().generateWithAudit");
    expect(coordinator).not.toContain("repository: PlanningGrowthPathAI");
  });
  test("atomically appends generation audit only in the roadmap installation transition", () => {
    const reducer = readFileSync(join(root, "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift"), "utf8");
    expect(reducer).toMatch(/case let \.installRoadmap\(goal, roadmapVersion, roadmap, stages, generationAudit\)/);
    expect(reducer).toContain("generationAudit: PlanningJSONValue");
    expect(reducer).toContain("aiGenerations: aggregate.aiGenerations + [generationAudit]");
    expect(reducer).not.toContain("generationAudit.map");
  });
  test("requires every Growth Path generation to carry an audit while later responsibilities delegate unchanged", () => {
    const generator = readFileSync(join(root, "mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift"), "utf8");
    const adapter = readFileSync(join(root, "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockAdapter.swift"), "utf8");
    expect(generator).toContain("let generationAudit: PlanningMockGenerationAudit\n");
    expect(generator).toContain("generationAudit: PlanningMockGenerationAudit\n");
    expect(generator).not.toContain("generationAudit: PlanningMockGenerationAudit?");
    expect(adapter).toContain("response.responsibility == .goalAnalysis");
    expect(adapter).toMatch(/generationAudit: response\.responsibility == \.goalAnalysis[\s\S]*?: nil/);
  });
});
