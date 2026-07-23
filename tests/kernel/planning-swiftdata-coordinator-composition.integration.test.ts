import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();
const coordinatorPath = resolve(
  root,
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
);
const dependenciesPath = resolve(
  root,
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowDependencies.swift",
);
const adapterPath = resolve(
  root,
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceProductionComposition.swift",
);

describe("Planning Coordinator persistence composition", () => {
  test("passes Coordinator projection and production-failure behavior", () => {
    const output = execFileSync(
      resolve(root, "scripts/run-planning-swiftdata-coordinator-composition-tests.sh"),
      { cwd: root, encoding: "utf8", timeout: 180_000 },
    );
    expect(output).toContain("11 cases, 21 checks PASS");
  }, 190_000);

  test("default seam composes the lazy persistence bootstrap instead of FileRepository", () => {
    const coordinator = readFileSync(coordinatorPath, "utf8");
    expect(coordinator).not.toMatch(
      /makeDefaultMockFlow\(\)[\s\S]*?repository:\s*PlanningFileRepository\(\)/,
    );
    expect(coordinator).toContain("PlanningPersistenceProductionComposition.makeRepository()"
    );

    const composition = readFileSync(adapterPath, "utf8");
    expect(composition).toContain("PlanningPersistenceBootstrap(");
    expect(composition).toContain("PlanningSwiftDataRepository(modelContainer:");
    expect(composition).toContain("PlanningLegacyMigrationOrchestrator(");
    expect(composition).toMatch(
      /private\s+static\s+let\s+productionRepository\s*:\s*any\s+PlanningAggregateRepository/,
    );
    expect(composition).toMatch(
      /static\s+func\s+makeRepository\(\)\s*->\s*any\s+PlanningAggregateRepository\s*\{\s*productionRepository\s*\}/,
    );
    expect(composition).toMatch(
      /#if\s+PLANNING_SWIFTDATA_COORDINATOR_COMPOSITION_TESTING[\s\S]*?static\s+func\s+makeRepository\(\s*baseDirectory:/,
    );
    expect(composition).not.toMatch(/try!|as\??\s+PlanningSwiftDataRepository/);
    expect(composition).toContain("PlanningUnavailableProductionRepository");
  });

  test("Coordinator publishes only after successful repository load and save", () => {
    const coordinator = readFileSync(coordinatorPath, "utf8");
    const dependencies = readFileSync(dependenciesPath, "utf8");
    expect(dependencies).toContain("protocol PlanningAggregateProjectionPublishing");
    expect(coordinator).toContain("projectionPublisher.publish(loaded)");
    expect(coordinator.match(/projectionPublisher\.publish\(/g)).toHaveLength(3);
  });

  test("Coordinator reports no-mainline separately from list, load, or presenter failure", () => {
    const coordinator = readFileSync(coordinatorPath, "utf8");
    expect(coordinator).toContain("enum PlanningCoordinatorEntryResumeResult");
    expect(coordinator).toContain("case noMainline");
    expect(coordinator).toContain("case resumed");
    expect(coordinator).toContain("case unavailable");
    expect(coordinator).not.toMatch(/resumeLatest\(\)[\s\S]*?try\?\s+await\s+repository\.list/);
    expect(coordinator).toMatch(
      /let presentation = try\? PlanningMockFlowPresenter\.present[\s\S]*?return false/,
    );
  });

  test("projection maps only deterministic aggregate display fields through Task 14 capability", () => {
    const adapter = readFileSync(dependenciesPath, "utf8");
    expect(adapter).toContain("PlanningCoordinatorExpeditionProjectionCapability.publisher");
    expect(adapter).toContain("aggregate.goal.activeRoadmapVersionId");
    expect(adapter).toContain("aggregate.stages.filter");
    expect(adapter).toContain("$0.roadmapId == activeRoadmap.id");
    expect(adapter).toContain("$0.roadmapVersionId == activeRoadmapVersion.id");
    expect(adapter).toContain("aggregate.milestones.filter");
    expect(adapter).toContain("aggregate.steps.filter");
    expect(adapter).toContain("ExpeditionTerritorySnapshot.empty()");
    expect(adapter).not.toMatch(
      /GoalPathArchitecture\(|GoalReadinessProfile\(|goalFingerprint\s*=|chatMessages\s*=/,
    );
  });
});
