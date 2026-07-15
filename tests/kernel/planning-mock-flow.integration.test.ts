// @vitest-environment node

import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

import { describe, expect, test } from "vitest";

const repoRoot = fileURLToPath(new URL("../../", import.meta.url));
const runner = join(repoRoot, "scripts/run-planning-mock-flow-integration-tests.sh");
const mockFlowRoot = join(repoRoot, "mylifeos/mylifeos/Models/PlanningMockFlow");

describe("Planning Mock Flow integration", () => {
  test("passes all sixteen deterministic Swift integration scenarios", () => {
    const output = execFileSync(runner, [], {
      cwd: repoRoot,
      encoding: "utf8",
      timeout: 60_000,
      maxBuffer: 1024 * 1024,
    }).trim();

    expect(output).toBe('{"failures":[],"passed":16}');
  }, 60_000);

  test("keeps PlanningCoordinator as the single orchestration entry", () => {
    const source = readFileSync(join(mockFlowRoot, "PlanningCoordinator.swift"), "utf8");
    expect(source).toContain("final class PlanningCoordinator");
    expect(source).toContain("PlanningMockFlowEngine.transition");
    expect(source).toContain("PlanningMockDomainReducer.reduce");
    expect(source).toContain("repository.save");
  });

  test("keeps runtime boundaries injected and offline", () => {
    const files = [
      "PlanningMockFlowDependencies.swift",
      "PlanningMockScenarioCatalog.swift",
      "PlanningMockAdapter.swift",
      "PlanningMockFlowPresenter.swift",
      "PlanningCoordinator.swift",
    ];
    const source = files
      .map((file) => readFileSync(join(mockFlowRoot, file), "utf8"))
      .join("\n");

    for (const forbidden of [
      "URLSession",
      "PathStagePlanningAIService",
      "GoalProfileAnalysisAIService",
      "UserDefaults",
      "SwiftData",
      "@unchecked Sendable",
    ]) {
      expect(source).not.toContain(forbidden);
    }
    expect(source).toContain("protocol PlanningMockGenerating");
    expect(source).toContain("protocol PlanningClock");
    expect(source).toContain("protocol PlanningMockTodayActionLinking");
  });
});
