import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();
const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
const frozenScope = new Set([
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockAdapter.swift",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift",
  "mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift",
]);

function source(path: string): string {
  return readFileSync(join(root, path), "utf8");
}

describe("Growth Path AI cutover architecture acceptance", () => {
  test("has an explicit PASSED review for this exception without authorizing M7", () => {
    const review = source("docs/GrowthPathAICutoverArchitectureReview.md");
    expect(review).toContain("Status: PASSED");
    expect(review).toContain("Milestone: CBP4-CUTOVER-EX1");
    expect(review).toContain("five authorized source files");
    expect(review).toMatch(/M7[^\n]*(?:locked|not authorized)/i);
  });

  test("changes no frozen product path outside the reviewed five-file scope", () => {
    const changed = execFileSync(
      "git",
      ["diff", "--name-only", foundation, "--"],
      { cwd: root, encoding: "utf8" },
    ).trim().split(/\r?\n/).filter(Boolean);
    const frozenProductChanges = changed.filter((path) =>
      path.startsWith("mylifeos/mylifeos/Models/PlanningMockFlow/")
      || path === "mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift"
      || path.startsWith("mylifeos/mylifeos/Views/"));

    expect(frozenProductChanges.every((path) => frozenScope.has(path))).toBe(true);
    expect(frozenProductChanges.some((path) => path.startsWith("mylifeos/mylifeos/Views/"))).toBe(false);
  });

  test("keeps PlanningCoordinator as the only production composition entry", () => {
    const coordinator = source("mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift");
    const adapter = source("mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift");

    expect(coordinator.match(/PlanningGrowthPathAIGenerator\(/g)).toHaveLength(1);
    expect(coordinator).toContain("#if os(iOS)");
    expect(adapter).toContain("guard request.metadata.responsibility == .goalAnalysis else");
    expect(adapter).toContain("return try await downstream.generate(request)");
  });

  test("keeps raw provider diagnostics out of public Planning ViewState", () => {
    const contract = source("mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift");
    const viewState = contract.slice(
      contract.indexOf("nonisolated struct PlanningMockFlowViewState"),
      contract.indexOf("nonisolated struct PlanningMockStageCandidate"),
    );

    expect(viewState).not.toMatch(/rawResponse|providerRequestId|generationAudit|modelIdentifier/);
  });

  test("commits roadmap and audit in one reducer transition and fails stale writes before mutation", () => {
    const reducer = source("mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift");
    const staleGuard = reducer.indexOf("guard expectedAggregateVersion == aggregate.aggregateVersion");
    const switchMutation = reducer.indexOf("switch mutation");
    const atomicAppend = reducer.indexOf("aiGenerations: aggregate.aiGenerations + [generationAudit]");

    expect(staleGuard).toBeGreaterThan(-1);
    expect(staleGuard).toBeLessThan(switchMutation);
    expect(atomicAppend).toBeGreaterThan(switchMutation);
    expect(reducer).toContain("roadmapVersions: [roadmapVersion]");
    expect(reducer).toContain("aiGenerations: aggregate.aiGenerations + [generationAudit]");
  });

  test("preserves the existing public service API while exposing an internal audited result", () => {
    const service = source("mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift");

    expect(service).toContain("func generate(");
    expect(service).toContain("func generateWithAudit(");
    expect(service).toContain("try await generateWithAudit(");
    expect(service).toContain("providerRequestId: http.value(forHTTPHeaderField: \"x-request-id\")");
  });

  test("passes the deterministic Swift cutover generator integration", () => {
    expect(execFileSync(
      "bash",
      [join(root, "scripts/run-growth-path-ai-generator-tests.sh")],
      { cwd: root, encoding: "utf8" },
    ).trim()).toBe('{"failures":[],"passed":14}');
  }, 30_000);
});
