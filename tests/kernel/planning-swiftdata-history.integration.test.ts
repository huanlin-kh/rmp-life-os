// @vitest-environment node

import { constants, accessSync, readFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { describe, expect, test } from "vitest";

describe("Planning SwiftData history integration", () => {
  test("pins the internal migration port and read-only fresh verifier", () => {
    const repository = readFileSync("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift", "utf8");
    const verifier = readFileSync("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataFreshVerifier.swift", "utf8");
    const helperPath = "scripts/run-planning-swiftdata-history-swiftc.sh";
    const helper = readFileSync(helperPath, "utf8");

    expect(repository).toMatch(/PlanningMigrationImporting/);
    for (const method of ["importValidatedAggregate", "verifyPreparedImport", "completePreparedImport", "discardPreparedImport", "currentMigrationLedger", "recordFailedImport", "recordCompletedSourceConflict"]) expect(repository).toContain(method);
    expect(verifier.match(/ModelContext\s*\(/g)).toHaveLength(2);
    expect(verifier.match(/autosaveEnabled = false/g)).toHaveLength(2);
    expect(verifier).toContain("ownedRecordIDs");
    expect(verifier).not.toMatch(/context\.(?:insert|delete|save)\(|context\.transaction\s*\{/);
    expect(repository.match(/@ModelActor/g)).toHaveLength(1);
    expect(repository).toContain("rollbackAndRefetchCurrentMigrationRecord");
    expect(repository.match(/try rollbackAndRefetchCurrentMigrationRecord\(\)/g)).toHaveLength(2);
    expect(repository).not.toMatch(/FileManager|UserDefaults|SwiftUI|URLSession|CloudKit|OpenAI|Anthropic|Gemini/);
    for (const value of ["-swift-version", "-warnings-as-errors", "-default-isolation", "MainActor", "mktemp -d", "subprocess.TimeoutExpired", "os.killpg", "PlanningSwiftDataFreshVerifier.swift"]) expect(helper).toContain(value);
    accessSync(helperPath, constants.X_OK);
  });

  test("runs the real in-memory history and import suite", () => {
    const result = spawnSync("./scripts/run-planning-swiftdata-history-tests.sh", [], { encoding: "utf8" });
    expect(result.status, `${result.stdout}${result.stderr}`).toBe(0);
    expect(JSON.parse(result.stdout)).toEqual({ casesPassed: 30, checksPassed: 179, failures: [] });
  }, 75_000);
});
