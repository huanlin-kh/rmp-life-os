// @vitest-environment node

import { constants, accessSync, readFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { describe, expect, test } from "vitest";

describe("Planning SwiftData Repository integration", () => {
  test("pins the single-writer repository boundary and fixed Swift runner", () => {
    const source = readFileSync("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift", "utf8");
    const helperPath = "scripts/run-planning-swiftdata-repository-swiftc.sh";
    const helper = readFileSync(helperPath, "utf8");

    expect(source.match(/@ModelActor/g)).toHaveLength(1);
    expect(source).toMatch(/actor\s+PlanningSwiftDataRepository\s*:\s*PlanningAggregateRepository/);
    expect(source).toContain("PlanningPersistenceEngine.makeCommitPlan");
    expect(source).toContain("PlanningPersistenceEncoding.encodeAggregate");
    expect(source).toContain("PlanningPersistenceEncoding.encodeEventDelta");
    expect(source).toContain("PlanningSwiftDataCodec.encode");
    expect(source).toContain("PlanningSwiftDataCodec.decode");
    expect(source.match(/modelContext\.save\(\)/g)).toHaveLength(1);
    expect(source).toContain("modelContext.transaction");
    expect(source).toContain("modelContext.rollback()");
    const saveBody = source.slice(source.indexOf("func save("), source.indexOf("func load("));
    const transactionStart = saveBody.indexOf("modelContext.transaction");
    for (const operation of ["validateSingleMainline", "validatedStoredRecords", "PlanningPersistenceEngine.makeCommitPlan", "immutablePreflight", "deleteCurrentRows", "commitContext()"]) {
      expect(saveBody.indexOf(operation), `${operation} must execute inside the transaction`).toBeGreaterThan(transactionStart);
    }
    const commitHelper = source.slice(source.indexOf("private func commitContext"), source.indexOf("private func codepointLess"));
    expect(commitHelper.match(/modelContext\.save\(\)/g)).toHaveLength(1);
    expect(source).not.toMatch(/FileManager|UserDefaults|SwiftUI|URLSession|CloudKit|OpenAI|Anthropic|Gemini/);
    expect(source).not.toMatch(/ModelContext\s*\(/);

    for (const value of ["-swift-version", "-warnings-as-errors", "-default-isolation", "MainActor", "mktemp -d", "subprocess.TimeoutExpired", "os.killpg", "PlanningPersistenceEngine.swift", "PlanningSwiftDataCodec.swift", "PlanningSwiftDataRepository.swift"]) expect(helper).toContain(value);
    for (const feature of ["DisableOutwardActorInference", "InferSendableFromCaptures", "GlobalActorIsolatedTypesUsability", "MemberImportVisibility", "InferIsolatedConformances", "NonisolatedNonsendingByDefault"]) expect(helper).toContain(feature);
    accessSync(helperPath, constants.X_OK);
  });

  test("runs the real in-memory SwiftData repository suite", () => {
    const result = spawnSync("./scripts/run-planning-swiftdata-repository-tests.sh", [], { encoding: "utf8" });
    expect(result.status, `${result.stdout}${result.stderr}`).toBe(0);
    expect(JSON.parse(result.stdout)).toEqual({ casesPassed: 7, checksPassed: 35, failures: [] });
  }, 75_000);
});
