import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { spawnSync } from "node:child_process";

import ts from "typescript";
import { describe, expect, test } from "vitest";

import {
  planPlanningMigrationTransition,
  planPlanningSourceSelection,
} from "../../src/core/planning-swiftdata-engine";
import type {
  PlanningMigrationImporting,
  PlanningMigrationLedger,
  PlanningSourceDescriptor,
} from "../../src/core/planning-swiftdata-contract";

type DurableRetryAction =
  | "discard_prepared_import"
  | "record_failed_in_separate_transaction"
  | "discard_failed_import"
  | "start_fresh_import"
  | "resume_idempotent_bounded_cleanup";

const durableActionPort = {
  discard_prepared_import: "discardPreparedImport",
  record_failed_in_separate_transaction: "recordFailedImport",
  discard_failed_import: "discardPreparedImport",
  start_fresh_import: "importValidatedAggregate",
  resume_idempotent_bounded_cleanup: "discardPreparedImport",
} as const satisfies Record<DurableRetryAction, keyof PlanningMigrationImporting>;

describe("Planning SwiftData Engine acceptance", () => {
  test("exports the two pure planning entries", () => {
    expect(typeof planPlanningSourceSelection).toBe("function");
    expect(typeof planPlanningMigrationTransition).toBe("function");
  });

  test("maps every durable retry action to the seven-method migration port", () => {
    const started = migrationLedger("started");
    const changedSource = { ...migrationSource(), sourceFingerprint: "b".repeat(64) };
    const sourceDrift = planPlanningMigrationTransition(migrationInput(started, changedSource));
    expect(sourceDrift).toMatchObject({
      kind: "discardPreparedAndRetry",
      actions: [
        "discard_prepared_import",
        "record_failed_in_separate_transaction",
        "discard_failed_import",
        "start_fresh_import",
      ],
    });
    const failedEmpty = migrationLedger("failed");
    if (failedEmpty.status !== "failed") throw new Error("failed ledger fixture required");
    const failedWithOwned: PlanningMigrationLedger = {
      ...failedEmpty,
      ownedRecordIds: ["alpha"],
    };
    const cleanupResume = planPlanningMigrationTransition(
      migrationInput(failedWithOwned, migrationSource()),
    );
    expect(cleanupResume).toMatchObject({
      kind: "resumeCleanup",
      actions: ["resume_idempotent_bounded_cleanup"],
    });
    const failedRetry = planPlanningMigrationTransition(
      migrationInput(failedEmpty, migrationSource()),
    );
    expect(failedRetry).toMatchObject({
      kind: "retryFailedImport",
      actions: ["discard_failed_import", "start_fresh_import"],
    });
    const executableMethods: (keyof PlanningMigrationImporting)[] = [
      "currentMigrationLedger",
      ...[...sourceDrift.actions, ...cleanupResume.actions, ...failedRetry.actions]
        .map((action) => durableActionPort[action as DurableRetryAction]),
    ];
    expect(executableMethods).toEqual([
      "currentMigrationLedger",
      "discardPreparedImport",
      "recordFailedImport",
      "discardPreparedImport",
      "importValidatedAggregate",
      "discardPreparedImport",
      "discardPreparedImport",
      "importValidatedAggregate",
    ]);
  });

  test("recursively scans every production file and keeps the Engine pure", () => {
    const files = listProductionFiles("src/core/planning-swiftdata-engine");
    expect(files.length).toBeGreaterThan(0);
    for (const path of files) {
      expect(enginePurityViolations(readFileSync(path, "utf8"), path), basename(path)).toEqual([]);
    }
  });

  test("fails closed on a symlink anywhere in the Engine module tree", () => {
    const root = mkdtempSync(join(tmpdir(), "planning-swiftdata-engine-link-"));
    try {
      mkdirSync(join(root, "outside"));
      writeFileSync(join(root, "outside/io.ts"), 'globalThis["fetch"]();\n');
      symlinkSync(join(root, "outside"), join(root, "linked"));
      expect(() => listProductionFiles(root)).toThrow("symbolic link is forbidden");
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  });

  test("strictly typechecks the recursively enumerated production tree", () => {
    const result = runStrictTypeCheck(listProductionFiles("src/core/planning-swiftdata-engine"));
    expect(result.status, result.output).toBe(0);
  });

  test("recursive strict typecheck catches a future unexported nested TS2322", () => {
    const root = mkdtempSync(join(tmpdir(), "planning-swiftdata-engine-typecheck-"));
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

  test("official Planning TypeScript project includes both Engine production files", () => {
    const result = spawnSync(process.execPath, [
      join(process.cwd(), "node_modules/typescript/bin/tsc"),
      "--listFilesOnly", "-p", "tsconfig.planning.json",
    ], { encoding: "utf8" });
    expect(result.status, `${result.stdout}${result.stderr}`).toBe(0);
    expect(result.stdout).toContain("src/core/planning-swiftdata-engine/index.ts");
    expect(result.stdout).toContain("src/core/planning-swiftdata-engine/planning-swiftdata-engine.ts");
  });
});

function migrationSource(): PlanningSourceDescriptor {
  return {
    schemaVersion: "1.0.0",
    sourceKind: "file_repository",
    sourceId: "source-alpha",
    sourceFingerprint: "a".repeat(64),
    candidateSetFingerprint: "c".repeat(64),
    eventHistoryFingerprint: "e".repeat(64),
    eventCount: 0,
    lastEventAggregateVersion: null,
    goalId: "alpha",
    goalStatus: "active",
    aggregateVersion: 1,
    validity: "valid",
    semanticIdentity: {
      normalizedGoalText: "goal alpha",
      goalFingerprint: "f".repeat(64),
      architectureAndStageIdentity: "architecture-alpha",
    },
  };
}

function migrationLedger(status: "started" | "failed"): PlanningMigrationLedger {
  const common = {
    schemaVersion: "1.0.0" as const,
    migrationId: "migration-alpha",
    sourceFingerprint: "a".repeat(64),
    destinationFingerprint: "d".repeat(64),
    selectedGoalId: "alpha",
    candidateSetFingerprint: "c".repeat(64),
    preparedAt: "2026-07-22T00:00:00.000Z",
    verifiedAt: null,
    completedAt: null,
    conflict: null,
  };
  return status === "started"
    ? { ...common, status, ownedRecordIds: ["alpha"], failure: null }
    : {
      ...common,
      status,
      ownedRecordIds: [],
      failure: {
        category: "migrationFailure",
        code: "VERIFY_FAILED",
        retryable: true,
        messageKey: "planning.migration.failed",
      },
    };
}

function migrationInput(
  ledger: PlanningMigrationLedger,
  source: PlanningSourceDescriptor,
): Record<string, unknown> {
  return {
    migrationId: ledger.migrationId,
    destinationFingerprint: ledger.destinationFingerprint,
    source,
    ledger,
    preparedReceipt: null,
    verificationOutcome: { kind: "not_run" },
    cleanupState: "not_started",
  };
}

function listProductionFiles(root: string): string[] {
  const files: string[] = [];
  const visit = (directory: string): void => {
    for (const entry of readdirSync(directory, { withFileTypes: true }).sort((left, right) => left.name.localeCompare(right.name))) {
      const path = join(directory, entry.name);
      if (entry.isSymbolicLink()) throw new Error(`symbolic link is forbidden in production module tree: ${path}`);
      if (entry.isDirectory()) visit(path);
      else if (entry.isFile() && entry.name.endsWith(".ts") && !entry.name.endsWith(".test.ts")) files.push(path);
    }
  };
  visit(root);
  return files.sort();
}

function enginePurityViolations(source: string, path: string): string[] {
  const errors: string[] = [];
  const allowed = new Set([
    "./planning-swiftdata-engine",
    "../planning-swiftdata-contract",
    "../planning-swiftdata-knowledge-library",
  ]);
  const file = ts.createSourceFile(path, source, ts.ScriptTarget.Latest, true, ts.ScriptKind.TS);
  const forbidden = new Set([
    "require", "fetch", "globalThis", "process", "FileManager", "UserDefaults", "ModelContext",
    "writeFileSync", "spawn", "save", "persist", "modelProvider", "generate",
  ]);
  const visit = (node: ts.Node): void => {
    if ((ts.isImportDeclaration(node) || ts.isExportDeclaration(node)) && node.moduleSpecifier
      && ts.isStringLiteralLike(node.moduleSpecifier) && !allowed.has(node.moduleSpecifier.text)) {
      errors.push(`forbidden module: ${node.moduleSpecifier.text}`);
    }
    if (ts.isCallExpression(node) && node.expression.kind === ts.SyntaxKind.ImportKeyword) errors.push("dynamic import");
    if (ts.isIdentifier(node) && forbidden.has(node.text)) errors.push(`forbidden identifier: ${node.text}`);
    if (ts.isStringLiteralLike(node) && /^(?:node|bun|deno):/.test(node.text)) errors.push(`forbidden runtime: ${node.text}`);
    ts.forEachChild(node, visit);
  };
  visit(file);
  return errors;
}

function runStrictTypeCheck(files: readonly string[]): { status: number | null; output: string } {
  const result = spawnSync(process.execPath, [
    join(process.cwd(), "node_modules/typescript/bin/tsc"),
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
