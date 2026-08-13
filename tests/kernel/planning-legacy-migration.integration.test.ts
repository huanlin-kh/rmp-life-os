import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();
const sourcePath = resolve(root, "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyMigration.swift");

describe("Planning legacy migration integration", () => {
  test("passes the two-phase source-selection and crash-recovery matrix", () => {
    const output = execFileSync(
      "bash",
      [resolve(root, "scripts/run-planning-legacy-migration-tests.sh")],
      { cwd: root, encoding: "utf8" },
    ).trim();
    expect(JSON.parse(output)).toEqual({ casesPassed: 43, checksPassed: 177, failures: [] });
  }, 180_000);

  test("orchestrator stays behind ports and does not import or cast SwiftData", () => {
    const source = readFileSync(sourcePath, "utf8");
    expect(source).not.toContain("import SwiftData");
    expect(source).not.toMatch(/as\??\s+PlanningSwiftDataRepository/);
    expect(source).toContain("PlanningMigrationImporting");
    expect(source).toContain("PlanningLegacyFileSourcePort");
    expect(source).toContain("PlanningLegacyUserDefaultsSourcePort");
    expect(source).toContain("PlanningLegacyMigrationPlanning");
    expect(source).toContain("PlanningLegacyMigrationRunning");
    expect(source).toContain("runForBootstrap()");
    expect(source).toContain("selectedFallbackEvidence");
    expect(source).toContain("readOnlyRecoveryEvidence");
    expect(source).toContain("fileSource.fallbackRepository()");
    expect(source).toContain("case .completed, .failed:");
    expect(source).toContain("allowedEvidence = nil");
    expect(source).toContain("currentMigrationLedger()");
    expect(source).toContain("legacyReconciliationWarning");
    const migrate = source.slice(
      source.indexOf("private func migrate("),
      source.indexOf("private func start("),
    );
    expect(migrate).toContain("planner.planTransition(ledger: ledger, request: request)");
    expect(migrate).not.toContain("switch ledger.status");
    for (const action of [
      ".start", ".candidateSetDrift", ".completedNoOp",
      ".recordCompletedSourceConflict", ".conflictNoOp", ".resumeFailedCleanup",
      ".retryFailed",
      ".restartChangedStarted", ".resumeStarted", ".contractRejected",
    ]) expect(migrate).toContain(`case ${action}`);
    expect(source).not.toMatch(/removeObject|\.set\(/);
  });
});
