import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();
const sourcePath = resolve(
  root,
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift",
);

describe("Planning persistence bootstrap integration", () => {
  test("passes authority selection, fail-closed fallback, concurrency, and relaunch matrix", () => {
    const output = execFileSync(
      "bash",
      [resolve(root, "scripts/run-planning-swiftdata-bootstrap-tests.sh")],
      { cwd: root, encoding: "utf8" },
    ).trim();
    expect(JSON.parse(output)).toEqual({
      casesPassed: 19,
      checksPassed: 49,
      failures: [],
    });
  }, 180_000);

  test("bootstrap stays behind frozen and narrow ports", () => {
    const source = readFileSync(sourcePath, "utf8");
    expect(source).not.toContain("import SwiftData");
    expect(source).not.toMatch(/as\??\s+PlanningSwiftDataRepository/);
    expect(source).not.toMatch(/UserDefaults\.(standard|suiteName)|removeObject|\.set\(/);
    expect(source).not.toContain("PlanningLegacyFileSource");
    expect(source).toContain("PlanningAggregateRepository");
    expect(source).toContain("PlanningBootstrapStateProviding");
    expect(source).toContain("PlanningLegacyMigrationRunning");
    expect(source).toContain("runForBootstrap()");
    expect(source).toContain("selectedFallbackEvidence");
    expect(source).toContain("readOnlyRecoveryEvidence");
    expect(source).toContain("Task.checkCancellation()");
    expect(source).toContain(
      "init<Repository: AnyObject & PlanningAggregateRepository>",
    );
    const runner = readFileSync(
      resolve(root, "scripts/run-planning-swiftdata-bootstrap-tests.sh"),
      "utf8",
    );
    expect(runner).toContain("run-planning-legacy-migration-tests.sh");
    expect(runner).toContain("run-planning-swiftdata-repository-tests.sh");
  });
});
