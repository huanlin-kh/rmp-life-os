import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { spawnSync } from "node:child_process";

import ts from "typescript";
import { describe, expect, test } from "vitest";

import {
  PLANNING_SWIFTDATA_CONTRACT_SCHEMA,
  deriveArchitectureAndStageIdentity,
  validateBootstrapState,
  validateCompletedSourceConflictRequest,
  validateFailedImportRequest,
  validatePlanningSwiftDataContractFixture,
  validateImportRequest,
  validateMigrationLedger,
  validatePlanningSwiftDataContractPayload,
  validateSelectionResult,
  validateImportReceipt,
  validateImportPlan,
  validateMigrationSourceConflict,
  validateRedactedError,
  validateSourceDescriptor,
} from ".";

const source = {
  schemaVersion: "1.0.0",
  sourceKind: "file_repository",
  sourceId: "goal-active",
  sourceFingerprint: "a".repeat(64),
  candidateSetFingerprint: "b".repeat(64),
  goalId: "goal-active",
  goalStatus: "active",
  aggregateVersion: 8,
  eventHistoryFingerprint: "e".repeat(64),
  eventCount: 0,
  lastEventAggregateVersion: null,
  validity: "valid",
  semanticIdentity: {
    normalizedGoalText: "ship product",
    goalFingerprint: "c".repeat(64),
    architectureAndStageIdentity: "stage-1",
  },
} as const;

describe("Planning SwiftData migration Contract", () => {
  test("recursively scans every production file and keeps the Contract pure", () => {
    const files = listProductionFiles("src/core/planning-swiftdata-contract");
    expect(files.length).toBeGreaterThan(0);
    for (const path of files) {
      expect(contractPurityViolations(readFileSync(path, "utf8"), path), basename(path)).toEqual([]);
    }
  });

  test("strictly typechecks every recursively enumerated production file", () => {
    const files = listProductionFiles("src/core/planning-swiftdata-contract");
    const result = runStrictTypeCheck(files);
    expect(result.status, result.output).toBe(0);
  });

  test("recursive strict typecheck rejects a future unexported nested type error", () => {
    const root = mkdtempSync(join(tmpdir(), "planning-contract-typecheck-"));
    try {
      mkdirSync(join(root, "nested"));
      writeFileSync(join(root, "index.ts"), "export {};\n");
      writeFileSync(join(root, "nested/typed-bad.ts"), 'export const count: number = "wrong";\n');
      const files = listProductionFiles(root);
      expect(files.some((file) => file.endsWith("nested/typed-bad.ts"))).toBe(true);
      const result = runStrictTypeCheck(files);
      expect(result.status).not.toBe(0);
      expect(result.output).toContain("nested/typed-bad.ts");
      expect(result.output).toContain("TS2322");
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  });

  test("fails closed on a symlink anywhere in the Contract module tree", () => {
    const root = mkdtempSync(join(tmpdir(), "planning-contract-"));
    try {
      mkdirSync(join(root, "outside"));
      writeFileSync(join(root, "outside/io.ts"), 'globalThis["fetch"]();\n');
      symlinkSync(join(root, "outside"), join(root, "linked"));
      expect(() => listProductionFiles(root)).toThrow("symbolic link is forbidden");
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  });
  test("locks versioned sources, states, warnings, errors, and crash transitions", () => {
    expect(PLANNING_SWIFTDATA_CONTRACT_SCHEMA).toMatchObject({
      version: "1.0.0",
      sourceKinds: ["verified_swiftdata", "file_repository", "user_defaults_expedition"],
      migrationStates: ["started", "completed", "failed", "conflict"],
      bootstrapStates: [
        "bootstrapping", "swiftdata_ready", "file_repository_fallback",
        "user_defaults_read_only", "read_only_recovery", "unavailable",
      ],
      nonBlockingWarning: "legacyReconciliationWarning",
      blockingConflict: "selectionConflict",
      rowOwnershipField: "migrationId",
      verificationContext: "fresh_context",
      changedAfterCompletionOutcome: "migrationSourceConflict",
    });
    expect(PLANNING_SWIFTDATA_CONTRACT_SCHEMA.crashTransitions).toHaveLength(6);
  });

  test("validates a versioned File source and rejects invalid candidates", () => {
    expect(validatePlanningSwiftDataContractPayload({ contractType: "sourceDescriptor", ...source })).toEqual({ ok: true, errors: [] });
    expect(validatePlanningSwiftDataContractPayload({ contractType: "sourceDescriptor", ...source, validity: "invalid" }).errors).toContain("SOURCE_NOT_VALIDATED");
  });

  test("requires exact source event continuity", () => {
    expect(validateSourceDescriptor({ ...source, eventCount: 0, lastEventAggregateVersion: 1 }).errors).toContain(
      "INVALID_EVENT_CONTINUITY",
    );
    expect(validateSourceDescriptor({ ...source, eventCount: 1, lastEventAggregateVersion: null }).errors).toContain(
      "INVALID_EVENT_CONTINUITY",
    );
    expect(validateSourceDescriptor({ ...source, eventCount: 1, lastEventAggregateVersion: 9 }).errors).toContain(
      "INVALID_EVENT_CONTINUITY",
    );
    expect(validateSourceDescriptor({ ...source, eventCount: 1, lastEventAggregateVersion: 8 })).toEqual({
      ok: true,
      errors: [],
    });
  });

  test("distinguishes blocking selection conflict from non-blocking reconciliation warning", () => {
    expect(validateSelectionResult({ kind: "selectionConflict", blocking: true, candidateSourceIds: ["a", "b"], candidateSetFingerprint: "b".repeat(64) })).toEqual({ ok: true, errors: [] });
    expect(validateSelectionResult({ kind: "legacyReconciliationWarning", blocking: false, selected: source, legacySourceId: "legacy" })).toEqual({ ok: true, errors: [] });
    expect(validateSelectionResult({ kind: "selectionConflict", blocking: false, candidateSourceIds: ["a", "b"], candidateSetFingerprint: "b".repeat(64) }).ok).toBe(false);
  });

  test("requires fresh-context verification before a completed receipt", () => {
    expect(validateImportReceipt({ kind: "verified", migrationId: "m1", verifiedFingerprint: "a".repeat(64), verificationContext: "fresh_context" })).toEqual({ ok: true, errors: [] });
    expect(validateImportReceipt({ kind: "verified", migrationId: "m1", verifiedFingerprint: "a".repeat(64), verificationContext: "writer_context" }).ok).toBe(false);
    expect(validateImportReceipt({ kind: "completed", migrationId: "m1", completedFingerprint: "a".repeat(64), verifiedFingerprint: "a".repeat(64) })).toEqual({ ok: true, errors: [] });
  });

  test("requires migration ownership and a frozen CBP1 aggregate import", () => {
    const request = {
      schemaVersion: "1.0.0",
      migrationId: "migration-stable-1",
      source,
      aggregate: { id: "goal-active", schemaVersion: "1.0.0", aggregateVersion: 8 },
      expectedDestinationFingerprint: "d".repeat(64),
      rowOwnershipField: "migrationId",
    };
    expect(validateImportRequest(request).errors).toContain("CBP1_AGGREGATE_INVALID");
  });

  test("reuses frozen CBP1 validation and binds source identity/version to the aggregate", () => {
    const aggregateFixture = JSON.parse(readFileSync("tests/fixtures/planning/valid/full-aggregate.json", "utf8")).value;
    const boundSource = {
      ...source,
      sourceId: "goal-1",
      goalId: "goal-1",
      semanticIdentity: {
        ...source.semanticIdentity,
        normalizedGoalText: aggregateFixture.goal.normalizedText,
        architectureAndStageIdentity: deriveArchitectureAndStageIdentity(aggregateFixture),
      },
    };
    const request = {
      schemaVersion: "1.0.0", migrationId: "migration-stable-1", source: boundSource,
      aggregate: aggregateFixture, expectedDestinationFingerprint: "d".repeat(64), rowOwnershipField: "migrationId",
    };
    expect(validateImportRequest(request)).toEqual({ ok: true, errors: [] });
    expect(validateImportRequest({ ...request, source: { ...boundSource, goalId: "other" } }).errors).toContain(
      "AGGREGATE_ID_MISMATCH",
    );
    expect(validateImportRequest({ ...request, source: { ...boundSource, aggregateVersion: 7 } }).errors).toContain(
      "AGGREGATE_VERSION_MISMATCH",
    );
    expect(validateImportRequest({ ...request, source: { ...boundSource, goalStatus: "paused" } }).errors).toContain(
      "GOAL_STATUS_MISMATCH",
    );
    expect(validateImportRequest({
      ...request,
      source: {
        ...boundSource,
        semanticIdentity: { ...boundSource.semanticIdentity, normalizedGoalText: "drifted" },
      },
    }).errors).toContain("NORMALIZED_GOAL_TEXT_MISMATCH");
    expect(validateImportRequest({
      ...request,
      source: {
        ...boundSource,
        semanticIdentity: { ...boundSource.semanticIdentity, architectureAndStageIdentity: "drifted" },
      },
    }).errors).toContain("ARCHITECTURE_STAGE_IDENTITY_MISMATCH");
    expect(validateImportRequest({
      ...request,
      aggregate: {
        ...aggregateFixture,
        stages: aggregateFixture.stages.map((stage: { id: string }) => stage.id === "stage-2"
          ? { ...stage, title: "drifted stage" }
          : stage),
      },
    }).errors).toContain("ARCHITECTURE_STAGE_IDENTITY_MISMATCH");
    const pausedAggregate = { ...aggregateFixture, goal: { ...aggregateFixture.goal, status: "paused" } };
    expect(validateImportRequest({ ...request, aggregate: pausedAggregate, source: { ...boundSource, goalStatus: "paused" } })).toEqual({
      ok: true,
      errors: [],
    });
    expect(validateImportRequest({
      ...request,
      aggregate: { ...aggregateFixture, stages: [...aggregateFixture.stages, aggregateFixture.stages[0]] },
    }).errors).toContain(
      "CBP1_AGGREGATE_INVALID",
    );
  });

  test("derives canonical architecture and stage identity without IDs, timestamps, or physical order", () => {
    const aggregate = JSON.parse(readFileSync("tests/fixtures/planning/valid/full-aggregate.json", "utf8")).value;
    const identity = deriveArchitectureAndStageIdentity(aggregate);
    expect(identity).toBe(JSON.stringify({
      pathType: "linear",
      stages: [
        { order: 1, title: "阶段 1", stateBefore: "前 1", stateAfter: "后 1", status: "completed" },
        { order: 2, title: "阶段 2", stateBefore: "前 2", stateAfter: "后 2", status: "current" },
        { order: 3, title: "阶段 3", stateBefore: "前 3", stateAfter: "后 3", status: "upcoming" },
      ],
      currentStageOrder: 2,
    }));
    expect(deriveArchitectureAndStageIdentity({ ...aggregate, stages: [...aggregate.stages].reverse() })).toBe(identity);
    expect(deriveArchitectureAndStageIdentity({
      ...aggregate,
      goal: { ...aggregate.goal, activeRoadmapVersionId: null },
    })).toBe(JSON.stringify({ pathType: null, stages: [], currentStageOrder: null }));
  });

  test("validates two-phase ledgers and rejects partial prepared imports", () => {
    const started = {
      schemaVersion: "1.0.0", migrationId: "migration-stable-1", status: "started",
      sourceFingerprint: "a".repeat(64), destinationFingerprint: "d".repeat(64),
      selectedGoalId: "goal-active", candidateSetFingerprint: "b".repeat(64),
      ownedRecordIds: ["goal-active", "event-1"], preparedAt: "2026-07-22T00:00:00.000Z",
      verifiedAt: null, completedAt: null, failure: null, conflict: null,
    };
    expect(validateMigrationLedger(started)).toEqual({ ok: true, errors: [] });
    expect(validateMigrationLedger({ ...started, ownedRecordIds: [] }).errors).toContain(
      "INVALID_ID_ARRAY",
    );
    expect(validateMigrationLedger({
      ...started,
      status: "failed",
      ownedRecordIds: [],
      failure: { category: "migrationFailure", code: "CLEANED", retryable: true, messageKey: "planning.migration.failed" },
    })).toEqual({ ok: true, errors: [] });
  });

  test("requires completed authority and redacts underlying failures", () => {
    expect(validateBootstrapState({ kind: "swiftdata_ready", migrationId: "m1", ledgerStatus: "started" }).errors).toContain(
      "READY_REQUIRES_COMPLETED",
    );
    expect(validateRedactedError({ category: "migrationFailure", code: "READ_BACK_MISMATCH", retryable: true, messageKey: "planning.migration.failed" })).toEqual({ ok: true, errors: [] });
    expect(validateRedactedError({ category: "migrationFailure", code: "X", retryable: true, messageKey: "x", rawError: "disk path" }).errors).toContain(
      "UNKNOWN_KEYS",
    );
  });

  test("deep-freezes the complete schema graph", () => {
    expectFrozen(PLANNING_SWIFTDATA_CONTRACT_SCHEMA);
    expect(() => {
      (PLANNING_SWIFTDATA_CONTRACT_SCHEMA.crashTransitions as unknown as Array<unknown>).push({});
    }).toThrow(TypeError);
  });

  test("validates import plan collision policy and independent migration source conflict", () => {
    const plan = {
      migrationId: "m1", selectedGoalId: "goal-1", sourceFingerprint: "a".repeat(64),
      destinationFingerprint: "b".repeat(64), candidateSetFingerprint: "c".repeat(64),
      preserveAggregateVersion: true, preserveEventHistory: true,
      immutableCollisionPolicy: "reject", collisionOutcome: "atomic_rollback",
      operations: ["validate", "insert_owned_rows", "write_started_ledger"],
    };
    expect(validateImportPlan(plan)).toEqual({ ok: true, errors: [] });
    expect(validateImportPlan({ ...plan, immutableCollisionPolicy: "overwrite" }).errors).toContain("IMMUTABLE_COLLISION_POLICY");

    const conflict = {
      migrationId: "m1", selectedGoalId: "goal-1", completedAt: "2026-07-22T00:00:00.000Z",
      completedSourceFingerprint: "a".repeat(64), observedSourceFingerprint: "d".repeat(64),
      candidateSetFingerprint: "c".repeat(64), blocking: true, readOnly: true, overwriteAllowed: false,
    };
    expect(validateMigrationSourceConflict(conflict)).toEqual({ ok: true, errors: [] });
    expect(validateMigrationSourceConflict({ ...conflict, observedSourceFingerprint: conflict.completedSourceFingerprint }).errors).toContain("SOURCE_NOT_CHANGED");
  });

  test("validates minimal internal failure and completed-source-conflict requests", () => {
    const failed = {
      schemaVersion: "1.0.0", migrationId: "m1",
      sourceFingerprint: "a".repeat(64), destinationFingerprint: "b".repeat(64),
      selectedGoalId: "goal-1", candidateSetFingerprint: "c".repeat(64),
      preparedAt: "2026-07-22T00:00:00.000Z",
      failure: { category: "migrationFailure", code: "VERIFY", retryable: true, messageKey: "planning.failed" },
    };
    expect(validateFailedImportRequest(failed)).toEqual({ ok: true, errors: [] });
    expect(validatePlanningSwiftDataContractPayload({
      contractType: "failedImportRequest", ...failed,
    })).toEqual({ ok: true, errors: [] });
    expect(validateFailedImportRequest({ ...failed, rawError: "/private/store" }).errors).toContain("UNKNOWN_KEYS");

    const conflict = {
      schemaVersion: "1.0.0", migrationId: "m1",
      observedSourceFingerprint: "d".repeat(64),
    };
    expect(validateCompletedSourceConflictRequest(conflict)).toEqual({ ok: true, errors: [] });
    expect(validatePlanningSwiftDataContractPayload({
      contractType: "completedSourceConflictRequest", ...conflict,
    })).toEqual({ ok: true, errors: [] });
    expect(validateCompletedSourceConflictRequest({ ...conflict, observedSourceFingerprint: "D".repeat(64) }).errors).toContain("INVALID_FINGERPRINT");
    expect(validateCompletedSourceConflictRequest({ ...conflict, completedAt: "caller-owned" }).errors).toContain("UNKNOWN_KEYS");
  });

  test.each([
    ["source unknown key", () => validatePlanningSwiftDataContractPayload({ contractType: "sourceDescriptor", ...source, extra: true }), "UNKNOWN_KEYS"],
    ["source whitespace id", () => validatePlanningSwiftDataContractPayload({ contractType: "sourceDescriptor", ...source, sourceId: "  " }), "INVALID_ID"],
    ["source completed", () => validatePlanningSwiftDataContractPayload({ contractType: "sourceDescriptor", ...source, goalStatus: "completed" }), "SOURCE_INELIGIBLE"],
    ["source uppercase fingerprint", () => validatePlanningSwiftDataContractPayload({ contractType: "sourceDescriptor", ...source, sourceFingerprint: "A".repeat(64) }), "INVALID_FINGERPRINT"],
    ["conflict duplicate candidates", () => validateSelectionResult({ kind: "selectionConflict", blocking: true, candidateSourceIds: ["a", "a"], candidateSetFingerprint: "b".repeat(64) }), "DUPLICATE_IDS"],
    ["warning same source", () => validateSelectionResult({ kind: "legacyReconciliationWarning", blocking: false, selected: source, legacySourceId: source.sourceId }), "SOURCES_MUST_DIFFER"],
    ["warning missing selected descriptor", () => validateSelectionResult({ kind: "legacyReconciliationWarning", blocking: false, selectedSourceId: "a", legacySourceId: "legacy" }), "UNKNOWN_KEYS"],
    ["bootstrap writable user defaults", () => validateBootstrapState({ kind: "user_defaults_read_only", deterministicGoalId: "goal-1", writable: true }), "UNKNOWN_KEYS"],
    ["redacted nested secret", () => validateRedactedError({ category: "migrationFailure", code: "X", retryable: true, messageKey: "x", diagnostic: { token: "secret" } }), "UNKNOWN_KEYS"],
    ["prepared duplicate owned ids", () => validateImportReceipt({ kind: "prepared", migrationId: "m1", destinationFingerprint: "a".repeat(64), ownedRecordIds: ["x", "x"] }), "DUPLICATE_IDS"],
    ["discarded blank id", () => validateImportReceipt({ kind: "discarded", migrationId: "m1", discardedOwnedRecordIds: [" "], retryAllowed: true }), "INVALID_ID"],
  ])("rejects reviewer attack: %s", (_name, attack, code) => {
    expect(attack().errors).toContain(code);
  });

  test("rejects ledger unknown keys, duplicate ownership, illegal cross-state fields, and timestamp order", () => {
    const completed = {
      schemaVersion: "1.0.0", migrationId: "m1", status: "completed",
      sourceFingerprint: "a".repeat(64), destinationFingerprint: "b".repeat(64),
      selectedGoalId: "goal-1", candidateSetFingerprint: "c".repeat(64), ownedRecordIds: ["goal-1"],
      preparedAt: "2026-07-22T00:00:00.000Z", verifiedAt: "2026-07-22T00:01:00.000Z",
      completedAt: "2026-07-22T00:02:00.000Z", failure: null, conflict: null,
    };
    expect(validateMigrationLedger({ ...completed, extra: true }).errors).toContain("UNKNOWN_KEYS");
    expect(validateMigrationLedger({ ...completed, ownedRecordIds: ["x", "x"] }).errors).toContain("DUPLICATE_IDS");
    expect(validateMigrationLedger({ ...completed, verifiedAt: "2026-07-22T00:03:00.000Z" }).errors).toContain("INVALID_TIMESTAMP_ORDER");
    expect(validateMigrationLedger({ ...completed, failure: { category: "migrationFailure", code: "X", retryable: true, messageKey: "x" } }).errors).toContain("INVALID_COMPLETED_FIELDS");
    expect(validateMigrationLedger({ ...completed, status: "failed", ownedRecordIds: [], verifiedAt: null, completedAt: null, failure: null }).errors).toContain("INVALID_FAILURE");
    expect(() => validateMigrationLedger({ ...completed, preparedAt: "2026-99-22T00:00:00.000Z" })).not.toThrow();
    expect(validateMigrationLedger({ ...completed, preparedAt: "2026-99-22T00:00:00.000Z" }).errors).toContain(
      "INVALID_TIMESTAMP",
    );
  });

  test("enforces exact keys and cross-fields for every bootstrap and receipt variant", () => {
    expect(validateBootstrapState({ kind: "bootstrapping", extra: true }).errors).toContain("UNKNOWN_KEYS");
    expect(validateBootstrapState({ kind: "file_repository_fallback", selectedGoalId: "goal-1", retryPending: false }).errors).toContain("RETRY_PENDING_REQUIRED");
    expect(validateBootstrapState({ kind: "read_only_recovery", reason: "selectionConflict", writable: false }).errors).toContain("UNKNOWN_KEYS");
    expect(validateBootstrapState({ kind: "unavailable", error: { category: "unknown", code: "X", retryable: true, messageKey: "x" } }).errors).toContain("INVALID_UNAVAILABLE_ERROR");
    expect(validateImportReceipt({ kind: "verified", migrationId: "m1", verifiedFingerprint: "a".repeat(64), verificationContext: "fresh_context", extra: true }).errors).toContain("UNKNOWN_KEYS");
    expect(validateImportReceipt({ kind: "completed", migrationId: "m1", verifiedFingerprint: "a".repeat(64), completedFingerprint: "b".repeat(64) }).errors).toContain("FINGERPRINT_MISMATCH");
    expect(validateImportReceipt({ kind: "discarded", migrationId: "m1", discardedOwnedRecordIds: [], retryAllowed: true })).toEqual({ ok: true, errors: [] });
  });

  test("validates exact fixture wrappers and binds expected reason codes to payload validation", () => {
    const valid = {
      fixtureVersion: "1.0.0",
      caseId: "read-only",
      expected: { valid: true, reasonCode: null },
      payload: { contractType: "bootstrapState", kind: "user_defaults_read_only", deterministicGoalId: "goal-1" },
    };
    expect(validatePlanningSwiftDataContractFixture(valid)).toEqual({ ok: true, errors: [] });
    expect(validatePlanningSwiftDataContractFixture({ ...valid, extra: true }).errors).toContain("UNKNOWN_KEYS");
    expect(validatePlanningSwiftDataContractFixture({ ...valid, expected: { valid: false, reasonCode: "UNKNOWN_KEYS" } }).errors).toContain(
      "FIXTURE_EXPECTATION_MISMATCH",
    );
    const invalid = {
      ...valid,
      caseId: "writable-forbidden",
      expected: { valid: false, reasonCode: "UNKNOWN_KEYS" },
      payload: { ...valid.payload, writable: true },
    };
    expect(validatePlanningSwiftDataContractFixture(invalid)).toEqual({ ok: true, errors: [] });
    expect(validatePlanningSwiftDataContractFixture({ ...invalid, expected: { valid: false, reasonCode: "INVALID_ID" } }).errors).toContain(
      "FIXTURE_REASON_MISMATCH",
    );
  });
});

function expectFrozen(value: unknown, seen = new Set<object>()): void {
  if (value === null || typeof value !== "object" || seen.has(value)) return;
  seen.add(value);
  expect(Object.isFrozen(value)).toBe(true);
  for (const child of Object.values(value)) expectFrozen(child, seen);
}

function listProductionFiles(root: string): string[] {
  const files: string[] = [];
  const visit = (directory: string): void => {
    for (const entry of readdirSync(directory, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
      const path = join(directory, entry.name);
      if (entry.isSymbolicLink()) throw new Error(`symbolic link is forbidden: ${path}`);
      if (entry.isDirectory()) visit(path);
      else if (entry.isFile() && entry.name.endsWith(".ts") && !entry.name.endsWith(".test.ts")) files.push(path);
    }
  };
  visit(root);
  return files.sort();
}

function runStrictTypeCheck(files: readonly string[]): { status: number | null; output: string } {
  const compiler = join(process.cwd(), "node_modules/typescript/bin/tsc");
  const result = spawnSync(process.execPath, [
    compiler,
    "--noEmit",
    "--strict",
    "--skipLibCheck",
    "--target", "ES2017",
    "--lib", "dom,dom.iterable,esnext",
    "--esModuleInterop",
    "--module", "esnext",
    "--moduleResolution", "bundler",
    "--resolveJsonModule",
    "--isolatedModules",
    "--jsx", "react-jsx",
    ...files,
  ], { encoding: "utf8" });
  return { status: result.status, output: `${result.stdout}${result.stderr}` };
}

function contractPurityViolations(source: string, path: string): string[] {
  const errors: string[] = [];
  const allowed = new Set(["./types", "./schema", "./validate-contract", "../planning-contract/types", "../planning-contract", "../planning-knowledge-library"]);
  const file = ts.createSourceFile(path, source, ts.ScriptTarget.Latest, true, ts.ScriptKind.TS);
  const forbidden = new Set(["require", "fetch", "globalThis", "process", "FileManager", "UserDefaults", "ModelContext", "writeFileSync", "spawn"]);
  const visit = (node: ts.Node): void => {
    if ((ts.isImportDeclaration(node) || ts.isExportDeclaration(node)) && node.moduleSpecifier && ts.isStringLiteralLike(node.moduleSpecifier)
      && !allowed.has(node.moduleSpecifier.text)) errors.push(`forbidden module: ${node.moduleSpecifier.text}`);
    if (ts.isCallExpression(node) && node.expression.kind === ts.SyntaxKind.ImportKeyword) errors.push("dynamic import");
    if (ts.isCallExpression(node) && ts.isIdentifier(node.expression) && node.expression.text === "request") errors.push("forbidden network request");
    if (ts.isIdentifier(node) && forbidden.has(node.text)) errors.push(`forbidden identifier: ${node.text}`);
    if (ts.isStringLiteralLike(node) && /^(?:node|bun|deno):/.test(node.text)) errors.push(`forbidden runtime: ${node.text}`);
    ts.forEachChild(node, visit);
  };
  visit(file);
  return errors;
}
