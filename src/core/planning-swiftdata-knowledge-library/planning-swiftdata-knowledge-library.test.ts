import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { spawnSync } from "node:child_process";

import ts from "typescript";

import { describe, expect, test } from "vitest";

import {
  PLANNING_SWIFTDATA_KNOWLEDGE,
  PLANNING_SWIFTDATA_RECORD_KINDS,
  validatePlanningSwiftDataKnowledgeLibrary,
  type PlanningSwiftDataKnowledgeLibrary,
} from ".";

type Mutable<T> = T extends readonly unknown[]
  ? number extends T["length"]
    ? Mutable<T[number]>[]
    : { -readonly [Key in keyof T]: Mutable<T[Key]> }
  : T extends object
    ? { -readonly [Key in keyof T]: Mutable<T[Key]> }
    : T;

function cloneLibrary(): Mutable<PlanningSwiftDataKnowledgeLibrary> {
  return structuredClone(
    PLANNING_SWIFTDATA_KNOWLEDGE,
  ) as unknown as Mutable<PlanningSwiftDataKnowledgeLibrary>;
}

describe("Planning SwiftData Knowledge Library", () => {
  test("dynamically enumerates and strictly typechecks every production TypeScript file", () => {
    const productionFiles = listProductionTypeScriptFiles(
      "src/core/planning-swiftdata-knowledge-library",
    );
    expect(productionFiles.length).toBeGreaterThan(0);
    expect(productionFiles.every((file) => file.endsWith(".ts") && !file.endsWith(".test.ts"))).toBe(true);

    const result = runStrictTypeCheck(productionFiles);
    expect(result.status, result.output).toBe(0);
  });

  test("strict typecheck helper rejects a synthetic type error", () => {
    withTemporaryDirectory((directory) => {
      const badFile = join(directory, "bad.ts");
      writeFileSync(badFile, 'export const count: number = "wrong";\n');

      const result = runStrictTypeCheck([badFile]);
      expect(result.status).not.toBe(0);
      expect(result.output).toContain("TS2322");
    });
  });

  test("production enumeration rejects symlinks instead of silently ignoring them", () => {
    withTemporaryDirectory((directory) => {
      writeFileSync(join(directory, "alpha.ts"), "export {};\n");
      mkdirSync(join(directory, "nested"));
      writeFileSync(join(directory, "nested/io.ts"), "export {};\n");
      writeFileSync(join(directory, "nested/types.d.ts"), "export {};\n");
      writeFileSync(join(directory, "ignored.test.ts"), "export {};\n");
      symlinkSync(join(directory, "nested"), join(directory, "linked-nested"));

      expect(() => listProductionTypeScriptFiles(directory)).toThrow(
        `symbolic link is forbidden in production module tree: ${join(directory, "linked-nested")}`,
      );
    });
  });

  test("fails closed before typecheck or purity scan when a relative import escapes through linked", () => {
    withTemporaryDirectory((workspace) => {
      const moduleRoot = join(workspace, "module");
      const outside = join(workspace, "outside");
      mkdirSync(moduleRoot);
      mkdirSync(outside);
      writeFileSync(join(moduleRoot, "index.ts"), 'export { unsafe } from "./linked/io";\n');
      writeFileSync(join(outside, "io.ts"), 'export const unsafe = globalThis["fetch"];\n');
      symlinkSync(outside, join(moduleRoot, "linked"));

      expect(() => listProductionTypeScriptFiles(moduleRoot)).toThrow(
        `symbolic link is forbidden in production module tree: ${join(moduleRoot, "linked")}`,
      );
    });
  });

  test("recursive strict typecheck includes a nested typed-bad.ts file", () => {
    withTemporaryDirectory((directory) => {
      mkdirSync(join(directory, "nested"));
      writeFileSync(join(directory, "safe.ts"), "export {};\n");
      writeFileSync(join(directory, "nested/typed-bad.ts"), 'export const count: number = "wrong";\n');

      const files = listProductionTypeScriptFiles(directory);
      expect(files.some((file) => file.endsWith("nested/typed-bad.ts"))).toBe(true);
      const result = runStrictTypeCheck(files);
      expect(result.status).not.toBe(0);
      expect(result.output).toContain("nested/typed-bad.ts");
      expect(result.output).toContain("TS2322");
    });
  });

  test("recursive purity scan includes a nested io.ts file", () => {
    withTemporaryDirectory((directory) => {
      mkdirSync(join(directory, "nested"));
      writeFileSync(join(directory, "nested/io.ts"), 'globalThis["fetch"]("https://example.com");\n');

      const violations = listProductionTypeScriptFiles(directory).flatMap((path) =>
        findPurityViolations(readFileSync(path, "utf8"), path),
      );
      expect(violations.join("\n")).toContain("fetch");
      expect(violations.join("\n")).toContain("globalThis");
    });
  });

  test("declares the 13 normalized persistence record kinds", () => {
    expect(PLANNING_SWIFTDATA_RECORD_KINDS).toEqual([
      "PlanningGoalRecord",
      "PlanningRoadmapRecord",
      "PlanningRoadmapVersionRecord",
      "PlanningStageRecord",
      "PlanningQuestRecord",
      "PlanningMilestoneRecord",
      "PlanningStepRecord",
      "PlanningPositioningSessionRecord",
      "PlanningAIGenerationRecord",
      "PlanningEventRecord",
      "PlanningUserCorrectionRecord",
      "PlanningTodayActionLinkRecord",
      "PlanningMigrationRecord",
    ]);
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.records).toHaveLength(13);
  });

  test("requires stable shared metadata on every record", () => {
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.sharedMetadata).toEqual([
      "id",
      "schemaVersion",
      "entityVersion",
      "createdAt",
      "updatedAt",
    ]);
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.metadataRules).toMatchObject({
      idType: "stable_non_empty_string",
      schemaVersionType: "non_empty_string",
      minimumEntityVersion: 1,
    });
  });

  test("uses stable ID references and explicit hierarchy ownership", () => {
    const byKind = new Map(
      PLANNING_SWIFTDATA_KNOWLEDGE.records.map((record) => [record.kind, record]),
    );

    expect(byKind.get("PlanningRoadmapRecord")?.referenceFields).toEqual([
      "goalId",
      "versionId",
      "tracks[].stageIds",
      "loop.fromStageId",
      "loop.toStageId",
      "activeStageId",
    ]);
    expect(byKind.get("PlanningStepRecord")?.referenceFields).toEqual([
      "milestoneId",
      "generationId",
    ]);
    expect(byKind.get("PlanningTodayActionLinkRecord")?.referenceFields).toEqual([
      "stepId",
      "taskItemId",
    ]);
    expect(byKind.get("PlanningPositioningSessionRecord")?.referenceFields).toEqual([
      "goalId",
      "roadmapVersionId",
      "primarySelectionStageId",
      "answers[].questionId",
      "answers[].optionId",
      "completedStageIds",
      "currentStageId",
      "upcomingStageIds",
    ]);
    expect(byKind.get("PlanningEventRecord")?.referenceFields).toEqual([
      "aggregateId",
      "commandId",
      "entityId",
    ]);
    expect(byKind.get("PlanningUserCorrectionRecord")?.referenceFields).toEqual([
      "goalId",
      "targetId",
      "resultingVersionId",
    ]);
    expect(
      PLANNING_SWIFTDATA_KNOWLEDGE.records.flatMap((record) => record.referenceFields),
    ).not.toEqual(expect.arrayContaining([expect.stringMatching(/title|name/i)]));
  });

  test("defines explicit canonical ordering without relying on physical query order", () => {
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.ordering).toEqual({
      explicitIntegerOrderKinds: [
        "PlanningStageRecord",
        "PlanningMilestoneRecord",
        "PlanningStepRecord",
      ],
      startsAt: 1,
      contiguousWithinParent: true,
      physicalQueryOrderIsAuthority: false,
    });
  });

  test("locks immutable RoadmapVersion and Event history", () => {
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.immutableRecordKinds).toEqual([
      "PlanningRoadmapVersionRecord",
      "PlanningEventRecord",
    ]);
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.immutableCollisionPolicy).toBe(
      "reject_same_id_regardless_of_content",
    );
  });

  test("allows one non-completed expedition mainline and never resumes completed history", () => {
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.singleMainline).toEqual({
      source: "expedition",
      maximumNonCompletedGoals: 1,
      completedGoalsRemainHistory: true,
      autoResumeCompletedGoals: false,
    });
  });

  test("defines deterministic File-first source selection and distinct conflict outcomes", () => {
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.sourceSelection).toMatchObject({
      authorityOrder: ["verified_swiftdata", "file_repository", "user_defaults_expedition"],
      fileStatusRank: ["active", "ready_for_positioning", "analyzing", "draft", "paused"],
      excludedAutoResumeStatus: "completed",
      tieResolution: "one_unique_semantic_user_defaults_match",
      forbiddenTieBreakers: ["timestamp", "array_order"],
      unresolvedTieOutcome: "selectionConflict",
      fileUserDefaultsMismatchOutcome: "legacyReconciliationWarning",
      userDefaultsMayCreateGoalOnlyWithoutEligibleFileGoal: true,
      persistSelection: ["selectedGoalId", "candidateSetFingerprint"],
      eligibleFileCandidateRequirement: "valid_aggregate",
      selectionDriftOutcome: "selectionConflict",
      userDefaultsGoalIdPolicy: "deterministic_from_legacy_identity",
    });
  });

  test("preserves stable identities and frozen File history continuity", () => {
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.identity).toEqual({
      preserveExistingStableIds: true,
      missingLegacyIdDerivation: ["legacyAggregateIdentity", "semanticPosition"],
      migrationIdPolicy: "stable",
      repeatedLaunchPolicy: "idempotent",
    });
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.fileImportContinuity).toEqual({
      preserveAggregateVersion: true,
      preserveEventHistory: true,
    });
  });

  test("defines two-phase migration, crash recovery, and retry states", () => {
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.migration).toMatchObject({
      states: ["started", "completed", "failed", "conflict"],
      transactionA: ["validate_full_sequence", "reject_immutable_collisions", "insert_owned_rows", "write_started_ledger"],
      verificationContext: "fresh_context",
      transactionB: ["mark_ledger_completed_only"],
      rowOwnershipField: "migrationId",
      ordinarySavesRequireMatchingCompletedLedgerWhenMigrationExists: true,
      uncompletedSourceChangeOutcome: "discard_prepared_then_retry",
      uncompletedSourceChangeRecovery: [
        "discard_prepared_import",
        "record_failed_in_separate_transaction",
        "discard_failed_import",
        "start_fresh_import",
      ],
      completedSourceChangeOutcome: "conflict",
      deleteLegacyData: false,
      dualWrite: false,
      matchingPreparedImportRecovery: ["resume_fresh_context_verification", "complete_transaction_b"],
      cleanupInterruptionRecovery: "resume_idempotent_bounded_cleanup",
      failedImportRetry: ["discard_failed_import", "start_fresh_import"],
      transitionPrecedence: [
        "migration_and_selected_goal_binding",
        "candidate_set_drift",
        "status_specific_source_drift",
        "status_specific_destination_binding",
      ],
      failedCleanup: {
        ownedRows: "resume_cleanup_before_destination_binding",
        interrupted: "resume_cleanup_before_destination_binding",
        emptyOwnedRows: "discard_failed_then_start_fresh_without_destination_binding",
        aggregateRecordKindCount: 12,
        actualOwnedRecordMatch: "exact_ids_and_count",
        successTransaction: [
          "delete_exact_owned_aggregate_rows",
          "rewrite_failed_ledger_empty",
        ],
        missingOrMismatchedRowsOutcome: "integrity_mismatch_keep_marker",
      },
      failureAtomicRollback: true,
      retainLegacySource: true,
      keepPriorSourceReadable: true,
      unparseableSourceOutcome: "structured_failure_never_discard",
      swiftDataAuthorityRequiresCompleted: true,
    });
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.migration.crashStates).toEqual([
      "before_transaction_a",
      "after_transaction_a",
      "during_fresh_context_verification",
      "before_transaction_b",
      "after_transaction_b",
      "during_cleanup",
    ]);
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.migration.preparedMismatchRecovery).toEqual([
      "bounded_cleanup_owned_rows",
      "record_failed_in_separate_transaction",
      "allow_retry",
    ]);
    expect("ordinarySavesRequireCompleted" in PLANNING_SWIFTDATA_KNOWLEDGE.migration).toBe(false);
  });

  test("requires canonical stable fingerprints at every authority boundary", () => {
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.fingerprints).toEqual({
      algorithm: "sha256",
      canonicalRecordOrdering: true,
      required: [
        "sourceFingerprint",
        "destinationFingerprint",
        "contentFingerprint",
        "goalFingerprint",
        "candidateSetFingerprint",
        "requestFingerprint",
      ],
      verification: "fresh_context_content_fingerprint_equality",
    });
  });

  test("forbids implementation and dependency concerns from the pure library", () => {
    expect(PLANNING_SWIFTDATA_KNOWLEDGE.forbiddenDependencies).toEqual([
      "Repository",
      "SwiftData",
      "FileManager",
      "UserDefaults",
      "UI",
      "AI_provider",
      "network",
      "state_saving",
      "remote_sync",
    ]);

    for (const path of listProductionTypeScriptFiles("src/core/planning-swiftdata-knowledge-library")) {
      const source = readFileSync(path, "utf8");
      const file = basename(path);
      expect(findPurityViolations(source, path), file).toEqual([]);
    }
  });

  test.each([
    ["node file IO", 'import { writeFileSync } from "node:fs"; writeFileSync("x", "y");', "writeFileSync"],
    ["node network", 'import { request } from "node:https"; request("https://example.com");', "request"],
    ["child process", 'import { spawnSync } from "node:child_process"; spawnSync("true");', "spawnSync"],
    ["dynamic import", 'void import("external-package");', "dynamic import"],
    ["require", 'const dependency = require("external-package");', "require"],
    ["require alias and computed file write", 'const load = require; const fs = load("node:fs"); fs["writeFileSync"]("x", "y");', "writeFileSync"],
    ["computed global fetch", 'globalThis["fetch"]("https://example.com");', "fetch"],
    ["external static import", 'import thing from "external-package";', "external-package"],
  ])("purity scanner rejects %s", (_name, source, expected) => {
    expect(findPurityViolations(source, "synthetic.ts").join("\n")).toContain(expected);
  });

  test("purity scanner allows concrete API names only as forbiddenDependencies declarations", () => {
    const canonical = '["Repository", "SwiftData", "FileManager", "UserDefaults", "UI", "AI_provider", "network", "state_saving", "remote_sync"]';
    const libraryDeclaration = `const PLANNING_SWIFTDATA_KNOWLEDGE = {
      forbiddenDependencies: ${canonical},
    };`;
    const validatorDeclaration = `const canonicalPurityRules = {
      forbiddenDependencies: ${canonical},
    };`;
    expect(findPurityViolations(libraryDeclaration, "library.ts")).toEqual([]);
    expect(findPurityViolations(validatorDeclaration, "validate-library.ts")).toEqual([]);

    expect(findPurityViolations(`const carrier = { forbiddenDependencies: ${canonical} };`, "library.ts").join("\n")).toContain("SwiftData");
    expect(findPurityViolations(`const PLANNING_SWIFTDATA_KNOWLEDGE = { nested: { forbiddenDependencies: ${canonical} } };`, "library.ts").join("\n")).toContain("SwiftData");
    expect(findPurityViolations('const dependency = "SwiftData";', "library.ts").join("\n")).toContain("SwiftData");
    expect(findPurityViolations('globalThis["UserDefaults"];', "library.ts").join("\n")).toContain("UserDefaults");
  });

  test("purity scanner rejects the reviewer carrier attack", () => {
    const carrier = `
      const carrier = { forbiddenDependencies: ["fetch"] };
      globalThis[carrier.forbiddenDependencies[0]]("https://example.com");
    `;
    const violations = findPurityViolations(carrier, "library.ts").join("\n");
    expect(violations).toContain("fetch");
    expect(violations).toContain("globalThis");
  });

  test("deep-freezes both canonical exports and their nested graph", () => {
    expectFrozenGraph(PLANNING_SWIFTDATA_RECORD_KINDS);
    expectFrozenGraph(PLANNING_SWIFTDATA_KNOWLEDGE);
    expect(() => {
      (PLANNING_SWIFTDATA_RECORD_KINDS as unknown as string[]).push("DriftedRecord");
    }).toThrow(TypeError);
  });

  test("passes canonical integrity validation and rejects drift", () => {
    expect(validatePlanningSwiftDataKnowledgeLibrary()).toEqual({ ok: true, errors: [] });

    const wrongVersion = cloneLibrary();
    wrongVersion.version = 2;
    expect(validatePlanningSwiftDataKnowledgeLibrary(wrongVersion).errors).toContain(
      "version must be 1",
    );

    const missingRecord = cloneLibrary();
    missingRecord.records.pop();
    expect(validatePlanningSwiftDataKnowledgeLibrary(missingRecord).errors).toContain(
      "records must define the 13 canonical record kinds in order",
    );

    const duplicateReference = cloneLibrary();
    duplicateReference.records[1].referenceFields.push("goalId");
    expect(validatePlanningSwiftDataKnowledgeLibrary(duplicateReference).errors).toContain(
      "PlanningRoadmapRecord.referenceFields contains duplicate value: goalId",
    );

    const weakenedMainline = cloneLibrary();
    weakenedMainline.singleMainline.maximumNonCompletedGoals = 2;
    expect(validatePlanningSwiftDataKnowledgeLibrary(weakenedMainline).errors).toContain(
      "singleMainline must allow at most one non-completed expedition Goal",
    );

    const unsafeTieBreaker = cloneLibrary();
    unsafeTieBreaker.sourceSelection.forbiddenTieBreakers = ["timestamp"];
    expect(validatePlanningSwiftDataKnowledgeLibrary(unsafeTieBreaker).errors).toContain(
      "sourceSelection must forbid timestamp and array_order tie breakers",
    );

    const unsafeCutover = cloneLibrary();
    unsafeCutover.migration.dualWrite = true;
    expect(validatePlanningSwiftDataKnowledgeLibrary(unsafeCutover).errors).toContain(
      "migration must retain legacy data and forbid dual-write",
    );

    const unsafeTransitionPriority = cloneLibrary();
    unsafeTransitionPriority.migration.transitionPrecedence = [
      "migration_and_selected_goal_binding",
      "status_specific_destination_binding",
      "candidate_set_drift",
      "status_specific_source_drift",
    ] as unknown as typeof unsafeTransitionPriority.migration.transitionPrecedence;
    expect(validatePlanningSwiftDataKnowledgeLibrary(unsafeTransitionPriority).errors).toContain(
      "migration transition precedence must fail closed without masking source drift or cleanup recovery",
    );

    const unsafeFailedCleanup = cloneLibrary();
    (unsafeFailedCleanup.migration.failedCleanup as { actualOwnedRecordMatch: string })
      .actualOwnedRecordMatch = "set_only";
    expect(validatePlanningSwiftDataKnowledgeLibrary(unsafeFailedCleanup).errors).toContain(
      "migration failed cleanup must match exact owned rows and atomically retain its ledger marker",
    );
  });

  test("rejects drift in references, semantic selection, and transaction phases", () => {
    const drifted = cloneLibrary();
    drifted.records[1].referenceFields = ["goalId"];
    drifted.sourceSelection.semanticMatchFields = ["normalizedGoalText"];
    drifted.migration.transactionA = ["write_started_ledger"];
    drifted.migration.transactionB = ["mark_rows_and_ledger_completed"];

    expect(validatePlanningSwiftDataKnowledgeLibrary(drifted).errors).toEqual(
      expect.arrayContaining([
        "records must define canonical roles and ID references",
        "sourceSelection must use all three canonical semantic identity fields",
        "migration must preserve the exact two-phase transaction boundaries",
      ]),
    );
  });

  test("validates identity, continuity, selection drift, and failure safety rules", () => {
    const drifted = cloneLibrary();
    drifted.sourceSelection.eligibleFileCandidateRequirement = "any_file";
    drifted.sourceSelection.selectionDriftOutcome = "choose_latest";
    drifted.identity.preserveExistingStableIds = false;
    drifted.identity.repeatedLaunchPolicy = "duplicate_import";
    drifted.fileImportContinuity.preserveEventHistory = false;
    drifted.migration.matchingPreparedImportRecovery = ["complete_without_verification"];
    drifted.migration.cleanupInterruptionRecovery = "give_up";
    drifted.migration.failureAtomicRollback = false;
    drifted.migration.retainLegacySource = false;
    drifted.migration.swiftDataAuthorityRequiresCompleted = false;

    expect(validatePlanningSwiftDataKnowledgeLibrary(drifted).errors).toEqual(
      expect.arrayContaining([
        "sourceSelection must require valid File aggregates and fail closed on drift",
        "identity rules must preserve or deterministically derive stable IDs and remain idempotent",
        "File import must preserve aggregateVersion and Event history continuity",
        "migration recovery must resume verification and cleanup idempotently",
        "migration failure must roll back atomically, retain readable legacy data, and never claim authority early",
      ]),
    );
  });
});

function findPurityViolations(source: string, logicalPath: string): string[] {
  const violations = new Set<string>();
  const forbiddenApis = new Set([
    "writeFileSync", "writeFile", "readFileSync", "readFile", "request", "fetch",
    "spawnSync", "spawn", "execSync", "exec", "FileManager", "UserDefaults",
    "ModelContext", "XMLHttpRequest", "WebSocket", "process", "globalThis", "Deno", "Bun", "SwiftData",
  ]);
  const sourceFile = ts.createSourceFile(
    "purity-input.ts",
    source,
    ts.ScriptTarget.Latest,
    true,
    ts.ScriptKind.TS,
  );

  const checkModuleSpecifier = (specifier: ts.Expression | undefined): void => {
    if (!specifier || !ts.isStringLiteralLike(specifier)) return;
    const value = specifier.text;
    if (!value.startsWith("./") || value.split("/").includes("..")) {
      violations.add(`forbidden module specifier: ${value}`);
    }
  };

  const visit = (node: ts.Node): void => {
    if (ts.isImportDeclaration(node) || ts.isExportDeclaration(node)) {
      checkModuleSpecifier(node.moduleSpecifier);
    }
    if (ts.isImportEqualsDeclaration(node)) {
      violations.add("forbidden import equals");
    }
    if (ts.isCallExpression(node) && node.expression.kind === ts.SyntaxKind.ImportKeyword) {
      violations.add("forbidden dynamic import");
    }
    if (ts.isIdentifier(node)) {
      if (node.text === "require") violations.add("forbidden require identifier");
      if (forbiddenApis.has(node.text)) violations.add(`forbidden API: ${node.text}`);
    }
    if (ts.isStringLiteralLike(node)) {
      if (node.text === "require") violations.add("forbidden require string");
      if (forbiddenApis.has(node.text) && !isApprovedForbiddenDependenciesLiteral(node, logicalPath)) {
        violations.add(`forbidden API string: ${node.text}`);
      }
      if (/^(?:node|bun|deno):/.test(node.text)) {
        violations.add(`forbidden runtime module string: ${node.text}`);
      }
    }
    ts.forEachChild(node, visit);
  };
  visit(sourceFile);

  if (/\b(?:eval|Function)\s*\(/.test(source)) violations.add("forbidden dynamic execution");
  return [...violations];
}

function isApprovedForbiddenDependenciesLiteral(
  node: ts.StringLiteralLike,
  logicalPath: string,
): boolean {
  const canonical = [
    "Repository", "SwiftData", "FileManager", "UserDefaults", "UI", "AI_provider",
    "network", "state_saving", "remote_sync",
  ];
  const array = node.parent;
  if (!ts.isArrayLiteralExpression(array)) return false;
  const values = array.elements.map((element) =>
    ts.isStringLiteralLike(element) ? element.text : undefined,
  );
  if (values.some((value) => value === undefined)
    || JSON.stringify(values) !== JSON.stringify(canonical)) return false;
  const property = array.parent;
  if (!ts.isPropertyAssignment(property)) return false;
  const name = property.name;
  if (!(ts.isIdentifier(name) || ts.isStringLiteralLike(name))
    || name.text !== "forbiddenDependencies"
    || property.initializer !== array) return false;

  const expectedVariable = basename(logicalPath) === "library.ts"
    ? "PLANNING_SWIFTDATA_KNOWLEDGE"
    : basename(logicalPath) === "validate-library.ts"
      ? "canonicalPurityRules"
      : undefined;
  if (!expectedVariable) return false;

  let current: ts.Node = property.parent;
  while (current.parent) {
    const parent = current.parent;
    if (ts.isVariableDeclaration(parent)) {
      return ts.isIdentifier(parent.name) && parent.name.text === expectedVariable;
    }
    const isTransparentExpression =
      ((ts.isAsExpression(parent)
        || ts.isSatisfiesExpression(parent)
        || ts.isParenthesizedExpression(parent)
        || ts.isTypeAssertionExpression(parent))
        && parent.expression === current)
      || (ts.isCallExpression(parent)
        && ts.isIdentifier(parent.expression)
        && parent.expression.text === "deepFreeze"
        && parent.arguments[0] === current);
    if (!isTransparentExpression) return false;
    current = parent;
  }
  return false;
}

function listProductionTypeScriptFiles(directory: string): string[] {
  const files: string[] = [];
  const visit = (currentDirectory: string): void => {
    const entries = readdirSync(currentDirectory, { withFileTypes: true })
      .sort((left, right) => left.name.localeCompare(right.name));
    for (const entry of entries) {
      const path = join(currentDirectory, entry.name);
      if (entry.isSymbolicLink()) {
        throw new Error(`symbolic link is forbidden in production module tree: ${path}`);
      } else if (entry.isDirectory()) {
        visit(path);
      } else if (entry.isFile() && entry.name.endsWith(".ts") && !entry.name.endsWith(".test.ts")) {
        files.push(path);
      }
    }
  };
  visit(directory);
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
  return {
    status: result.status,
    output: `${result.stdout}${result.stderr}`,
  };
}

function withTemporaryDirectory(action: (directory: string) => void): void {
  const directory = mkdtempSync(join(tmpdir(), "planning-swiftdata-knowledge-"));
  try {
    action(directory);
  } finally {
    rmSync(directory, { recursive: true, force: true });
  }
}

function expectFrozenGraph(value: unknown, seen = new Set<object>()): void {
  if (value === null || typeof value !== "object" || seen.has(value)) return;
  seen.add(value);
  expect(Object.isFrozen(value)).toBe(true);
  for (const child of Object.values(value)) expectFrozenGraph(child, seen);
}
