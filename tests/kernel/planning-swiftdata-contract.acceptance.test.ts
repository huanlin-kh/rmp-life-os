import { constants, accessSync, readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

import { describe, expect, test } from "vitest";

import { PLANNING_SWIFTDATA_KNOWLEDGE } from "../../src/core/planning-swiftdata-knowledge-library";
import {
  PLANNING_SWIFTDATA_CONTRACT_SCHEMA,
  validatePlanningSwiftDataContractFixture,
  validatePlanningSwiftDataContractPayload,
  validateCompletedSourceConflictRequest,
  validateFailedImportRequest,
  type PlanningBootstrapStateProviding,
  type PlanningCompletedSourceConflictRequest,
  type PlanningFailedImportRequest,
  type PlanningImportRequest,
  type PlanningMigrationLedger,
  type PlanningMigrationImporting,
  type PlanningMigrationSourceConflict,
  type PlanningRedactedError,
  type PlanningSwiftDataContractFixture,
} from "../../src/core/planning-swiftdata-contract";
import type { PlanningAggregate } from "../../src/core/planning-contract/types";

const fixtureRoot = "tests/fixtures/planning-swiftdata";
type Equal<Left, Right> = (<T>() => T extends Left ? 1 : 2) extends (<T>() => T extends Right ? 1 : 2) ? true : false;
type Assert<Condition extends true> = Condition;
type MigrationPortKeysAreExact = Assert<Equal<
  keyof PlanningMigrationImporting,
  "importValidatedAggregate" | "verifyPreparedImport" | "completePreparedImport" | "discardPreparedImport"
    | "currentMigrationLedger" | "recordFailedImport" | "recordCompletedSourceConflict"
>>;
type FailedRequestFieldsAreExact = Assert<Equal<keyof PlanningFailedImportRequest,
  "schemaVersion" | "migrationId" | "sourceFingerprint" | "destinationFingerprint"
    | "selectedGoalId" | "candidateSetFingerprint" | "preparedAt" | "failure"
>>;
type ConflictRequestFieldsAreExact = Assert<Equal<keyof PlanningCompletedSourceConflictRequest,
  "schemaVersion" | "migrationId" | "observedSourceFingerprint"
>>;
type BootstrapPortKeysAreExact = Assert<Equal<keyof PlanningBootstrapStateProviding, "bootstrapState">>;
type StartedLedgerFieldsAreExact = Assert<Equal<
  Pick<Extract<PlanningMigrationLedger, { status: "started" }>, "ownedRecordIds" | "verifiedAt" | "completedAt" | "failure" | "conflict">,
  { ownedRecordIds: [string, ...string[]]; verifiedAt: null; completedAt: null; failure: null; conflict: null }
>>;
type CompletedLedgerFieldsAreExact = Assert<Equal<
  Pick<Extract<PlanningMigrationLedger, { status: "completed" }>, "ownedRecordIds" | "verifiedAt" | "completedAt" | "failure" | "conflict">,
  { ownedRecordIds: [string, ...string[]]; verifiedAt: string; completedAt: string; failure: null; conflict: null }
>>;
type FailedLedgerFieldsAreExact = Assert<Equal<
  Pick<Extract<PlanningMigrationLedger, { status: "failed" }>, "ownedRecordIds" | "verifiedAt" | "completedAt" | "failure" | "conflict">,
  { ownedRecordIds: string[]; verifiedAt: null; completedAt: null; failure: PlanningRedactedError; conflict: null }
>>;
type ConflictLedgerFieldsAreExact = Assert<Equal<
  Pick<Extract<PlanningMigrationLedger, { status: "conflict" }>, "ownedRecordIds" | "verifiedAt" | "completedAt" | "failure" | "conflict">,
  { ownedRecordIds: [string, ...string[]]; verifiedAt: string; completedAt: string; failure: null; conflict: PlanningMigrationSourceConflict }
>>;
const typeCoverage: [
  MigrationPortKeysAreExact,
  BootstrapPortKeysAreExact,
  StartedLedgerFieldsAreExact,
  CompletedLedgerFieldsAreExact,
  FailedLedgerFieldsAreExact,
  ConflictLedgerFieldsAreExact,
  FailedRequestFieldsAreExact,
  ConflictRequestFieldsAreExact,
] = [true, true, true, true, true, true, true, true];

describe("Planning SwiftData Contract acceptance", () => {
  test("accepts all valid fixtures and rejects all invalid fixtures", () => {
    const caseIds: string[] = [];
    for (const name of readdirSync(join(fixtureRoot, "valid")).sort()) {
      const fixture = JSON.parse(readFileSync(join(fixtureRoot, "valid", name), "utf8")) as PlanningSwiftDataContractFixture;
      expect(validatePlanningSwiftDataContractFixture(fixture), name).toEqual({ ok: true, errors: [] });
      caseIds.push(fixture.caseId);
      expect(validatePlanningSwiftDataContractPayload(fixture.payload), name).toEqual({ ok: true, errors: [] });
    }
    for (const name of readdirSync(join(fixtureRoot, "invalid")).sort()) {
      const fixture = JSON.parse(readFileSync(join(fixtureRoot, "invalid", name), "utf8")) as PlanningSwiftDataContractFixture;
      expect(validatePlanningSwiftDataContractFixture(fixture), name).toEqual({ ok: true, errors: [] });
      caseIds.push(fixture.caseId);
    }
    expect(caseIds.sort()).toEqual([
      "completed-migration-source-conflict",
      "immutable-id-collision-overwrite-policy",
      "multi-file-selection-conflict",
      "partial-prepared-import-no-owned-rows",
      "user-defaults-only-read-only-fallback",
      "user-defaults-only-unavailable",
      "user-defaults-only-writable-fallback-forbidden",
    ].sort());
    expect(typeCoverage).toEqual([true, true, true, true, true, true, true, true]);
  });

  test("reuses the frozen aggregate type and Knowledge authority", () => {
    const compileOnly = (aggregate: PlanningAggregate): PlanningImportRequest["aggregate"] => aggregate;
    expect(typeof compileOnly).toBe("function");
    expect(PLANNING_SWIFTDATA_CONTRACT_SCHEMA.rowOwnershipField).toBe(
      PLANNING_SWIFTDATA_KNOWLEDGE.migration.rowOwnershipField,
    );
    expect(PLANNING_SWIFTDATA_CONTRACT_SCHEMA.verificationContext).toBe(
      PLANNING_SWIFTDATA_KNOWLEDGE.migration.verificationContext,
    );
  });

  test("official Planning TypeScript file list includes Contract and Knowledge modules", () => {
    const result = spawnSync(process.execPath, [
      join(process.cwd(), "node_modules/typescript/bin/tsc"),
      "--listFilesOnly", "-p", "tsconfig.planning.json",
    ], { encoding: "utf8" });
    expect(result.status, `${result.stdout}${result.stderr}`).toBe(0);
    expect(result.stdout).toContain("src/core/planning-swiftdata-contract/index.ts");
    expect(result.stdout).toContain("src/core/planning-swiftdata-knowledge-library/index.ts");
  });

  test("pins the Swift Contract mirror, validator surface, shared fixtures, and compiler runner", () => {
    const mirrorPath = "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataMigrationContract.swift";
    const helperPath = "scripts/run-planning-swiftdata-swiftc.sh";
    const runnerPath = "scripts/run-planning-swiftdata-contract-tests.sh";
    const swiftTestPath = "scripts/test-planning-swiftdata-contract.swift";
    const mirror = readFileSync(mirrorPath, "utf8");
    const helper = readFileSync(helperPath, "utf8");
    const runner = readFileSync(runnerPath, "utf8");
    const swiftTest = readFileSync(swiftTestPath, "utf8");

    for (const symbol of [
      "PlanningSwiftDataLegacySourceKind",
      "PlanningSwiftDataMigrationStatus",
      "PlanningSwiftDataBootstrapStateKind",
      "PlanningSwiftDataSemanticIdentity",
      "PlanningSwiftDataSourceDescriptor",
      "PlanningSwiftDataSourceSelectionPayload",
      "PlanningSwiftDataImportRequest",
      "PlanningSwiftDataFailedImportRequest",
      "PlanningSwiftDataCompletedSourceConflictRequest",
      "PlanningSwiftDataImportPlan",
      "PlanningSwiftDataMigrationSourceConflict",
      "PlanningSwiftDataMigrationLedger",
      "PlanningSwiftDataBootstrapState",
      "PlanningSwiftDataRedactedError",
      "PlanningSwiftDataImportReceipt",
      "PlanningSwiftDataContractFixtureExpectation",
      "PlanningSwiftDataContractFixture",
      "PlanningSwiftDataMigrationContractValidator",
      "validatePayload",
      "validateFixture",
      "deriveArchitectureAndStageIdentity",
      "validateFailedImportRequest",
      "validateCompletedSourceConflictRequest",
    ]) expect(mirror).toContain(symbol);
    for (const contractType of [
      "sourceDescriptor", "importRequest", "failedImportRequest",
      "completedSourceConflictRequest", "selectionResult", "importPlan", "migrationLedger",
      "migrationSourceConflict", "bootstrapState", "redactedError", "importReceipt",
    ]) expect(mirror).toContain(`case \"${contractType}\"`);
    expect(mirror).toContain("PlanningContractAggregate");
    expect(mirror).not.toMatch(/import\s+SwiftData|\bRepository\b|FileManager|UserDefaults\.|URLSession|SwiftUI|OpenAI|Anthropic|Gemini/);

    expect(helper).toContain('"xcrun", "--sdk", "macosx", "swiftc"');
    for (const flag of ["-swift-version", "-warnings-as-errors", "-default-isolation", "MainActor"]) {
      expect(helper).toContain(`\"${flag}\"`);
    }
    for (const feature of [
      "DisableOutwardActorInference", "InferSendableFromCaptures", "GlobalActorIsolatedTypesUsability",
      "MemberImportVisibility", "InferIsolatedConformances", "NonisolatedNonsendingByDefault",
    ]) expect(helper).toContain(feature);
    expect(helper).toContain("mktemp -d");
    expect(helper).toContain("subprocess.TimeoutExpired");
    expect(helper).toContain("os.killpg");
    expect(helper).toContain("PlanningContractModels.swift");
    expect(runner).toContain("run-planning-swiftdata-swiftc.sh");
    expect(swiftTest).toContain("validateFixture");
    expect(swiftTest).toContain('for group in [\"valid\", \"invalid\"]');
    accessSync(helperPath, constants.X_OK);
    accessSync(runnerPath, constants.X_OK);

    expect(readdirSync(join(fixtureRoot, "valid")).sort()).toEqual([
      "changed-source-conflict.json",
      "multi-file-conflict.json",
      "user-defaults-only-read-only.json",
      "user-defaults-only-unavailable.json",
    ]);
    expect(readdirSync(join(fixtureRoot, "invalid")).sort()).toEqual([
      "immutable-id-collision.json",
      "partial-prepared-import.json",
      "user-defaults-only-failure.json",
    ]);
  });

  test("runs the Swift mirror against the shared fixtures and critical non-fixture branches", () => {
    const result = spawnSync("./scripts/run-planning-swiftdata-contract-tests.sh", [], { encoding: "utf8" });
    expect(result.status, `${result.stdout}${result.stderr}`).toBe(0);
    expect(JSON.parse(result.stdout)).toEqual({
      criticalPassed: 21,
      validPassed: 4,
      invalidRejected: 3,
      failures: [],
    });
  }, 35_000);
});
