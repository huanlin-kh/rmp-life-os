import { readFileSync } from "node:fs";
import { execFile } from "node:child_process";
import { join } from "node:path";
import { promisify } from "node:util";
import { beforeAll, describe, expect, test } from "vitest";
import { validatePlanningAICandidate } from "../../src/core/planning-contract";

const root = process.cwd();
const execFileAsync = promisify(execFile);
interface CutoverReport {
  failures: string[];
  passed: number;
  directAttackCount: number;
  productionChainPassed: boolean;
  productionLoadCount: number;
  productionLoadedMatchesMemory: boolean;
  providerRequestCount: number;
  invalidSaveCounts: Record<string, number>;
  directInvalidSaveCounts: Record<string, number>;
  generation: Record<string, unknown>;
  productionGeneration: Record<string, unknown>;
}
let generatorOutput = "";
let cutoverReport: CutoverReport;

describe("Growth Path AI cutover integration", () => {
  beforeAll(async () => {
    const generator = await execFileAsync("bash", [join(root, "scripts/run-growth-path-ai-generator-tests.sh")], {
      cwd: root, encoding: "utf8", timeout: 120_000, maxBuffer: 10 * 1024 * 1024,
    });
    generatorOutput = generator.stdout.trim();
    const cutover = await execFileAsync("bash", [join(root, "scripts/run-growth-path-ai-cutover-tests.sh")], {
      cwd: root, encoding: "utf8", timeout: 150_000, maxBuffer: 10 * 1024 * 1024,
    });
    cutoverReport = JSON.parse(cutover.stdout) as CutoverReport;
  }, 180_000);

  test("carries validated provider audit through the goal-analysis adapter", () => {
    expect(generatorOutput).toBe('{"failures":[],"passed":14}');
  });
  test("rejects incomplete or failed audits before Roadmap persistence", () => {
    expect(cutoverReport.failures).toEqual([]);
    expect(cutoverReport.passed).toBe(58);
    expect(cutoverReport.directAttackCount).toBe(43);
    expect(Object.keys(cutoverReport.invalidSaveCounts)).toHaveLength(12);
    expect(Object.values(cutoverReport.invalidSaveCounts)).toEqual(Array(12).fill(1));
    expect(Object.keys(cutoverReport.directInvalidSaveCounts)).toHaveLength(43);
    expect(Object.values(cutoverReport.directInvalidSaveCounts)).toEqual(Array(43).fill(0));
  });
  test("drives the real service, generator, Coordinator, and atomic persistence through local mock transport", () => {
    expect(cutoverReport.productionChainPassed).toBe(true);
    expect(cutoverReport.productionLoadCount).toBe(1);
    expect(cutoverReport.productionLoadedMatchesMemory).toBe(true);
    expect(cutoverReport.providerRequestCount).toBe(1);
  });
  test("persists the canonical 21-field AIGeneration with a valid complete candidate", () => {
    expect(Object.keys(cutoverReport.generation).sort()).toEqual([
      "completedAt", "createdAt", "entityVersion", "goalId", "id", "latencyMs", "model",
      "outputSchemaVersion", "parsedCandidate", "promptVersion", "providerRequestId", "rawResponse",
      "requestFingerprint", "responsibility", "retryCount", "schemaVersion", "startedAt", "status",
      "targetId", "updatedAt", "validationResult",
    ].sort());
    expect(validatePlanningAICandidate(cutoverReport.generation.parsedCandidate).ok).toBe(true);
    expect(cutoverReport.generation.validationResult).toEqual({
      knowledgeVersion: "1.0.0",
      generationId: "request:submit-valid:goal_analysis",
      ok: true,
      errors: [],
    });
  });
  test("reports the production-chain generation from the Coordinator's single request", () => {
    const production = cutoverReport.productionGeneration;
    expect(Object.keys(production).sort()).toEqual([
      "completedAt", "createdAt", "entityVersion", "goalId", "id", "latencyMs", "model",
      "outputSchemaVersion", "parsedCandidate", "promptVersion", "providerRequestId", "rawResponse",
      "requestFingerprint", "responsibility", "retryCount", "schemaVersion", "startedAt", "status",
      "targetId", "updatedAt", "validationResult",
    ].sort());
    expect(production.model).toBe("local-cutover-model");
    expect(production.providerRequestId).toBe("provider-e2e-1");
    expect(production.rawResponse).toContain("产品范围锁定");
    expect(production.validationResult).toEqual({
      knowledgeVersion: "1.0.0",
      generationId: "request:submit-production-chain:goal_analysis",
      ok: true,
      errors: [],
    });
    expect(validatePlanningAICandidate(production.parsedCandidate).ok).toBe(true);
    expect(production.parsedCandidate).toEqual(expect.objectContaining({
      originalText: "上架 RMP Life OS",
      stages: expect.arrayContaining([expect.objectContaining({ id: "stage-1", title: "产品范围锁定" })]),
    }));
  });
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
