import { describe, expect, test } from "vitest";

import {
  planPlanningMigrationTransition,
  planPlanningSourceSelection,
} from ".";
import type {
  PlanningMigrationLedger,
  PlanningSourceDescriptor,
} from "../planning-swiftdata-contract";

const fingerprint = (character: string): string => character.repeat(64);

function source(
  sourceId: string,
  goalStatus: PlanningSourceDescriptor["goalStatus"] = "active",
  semantic = sourceId,
  sourceKind: PlanningSourceDescriptor["sourceKind"] = "file_repository",
): PlanningSourceDescriptor {
  return {
    schemaVersion: "1.0.0",
    sourceKind,
    sourceId,
    sourceFingerprint: fingerprint(sourceId.charAt(0).toLowerCase().replace(/[^a-f0-9]/, "a")),
    candidateSetFingerprint: fingerprint("c"),
    eventHistoryFingerprint: fingerprint("e"),
    eventCount: 0,
    lastEventAggregateVersion: null,
    goalId: sourceId,
    goalStatus,
    aggregateVersion: 8,
    validity: "valid",
    semanticIdentity: {
      normalizedGoalText: `goal-${semantic}`,
      goalFingerprint: fingerprint(semantic.charAt(0).toLowerCase().replace(/[^a-f0-9]/, "b")),
      architectureAndStageIdentity: `architecture-${semantic}`,
    },
  };
}

function selectionInput(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    verifiedSwiftData: null,
    fileSources: [],
    completedFileGoalIds: [],
    userDefaultsSource: null,
    persistedSelection: null,
    verifiedLedger: null,
    ...overrides,
  };
}

const startedLedger: PlanningMigrationLedger = {
  schemaVersion: "1.0.0",
  migrationId: "migration-a",
  status: "started",
  sourceFingerprint: fingerprint("a"),
  destinationFingerprint: fingerprint("d"),
  selectedGoalId: "alpha",
  candidateSetFingerprint: fingerprint("c"),
  ownedRecordIds: ["alpha", "event-1"],
  preparedAt: "2026-07-22T00:00:00.000Z",
  verifiedAt: null,
  completedAt: null,
  failure: null,
  conflict: null,
};

function transitionInput(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    migrationId: "migration-a",
    destinationFingerprint: fingerprint("d"),
    source: source("alpha"),
    ledger: null,
    preparedReceipt: null,
    verificationOutcome: { kind: "not_run" },
    cleanupState: "not_started",
    ...overrides,
  };
}

describe("Planning SwiftData pure migration Engine", () => {
  test("plans zero, one, and multiple eligible File candidates without physical-order authority", () => {
    expect(planPlanningSourceSelection(selectionInput())).toMatchObject({
      kind: "noEligibleSource",
      actions: ["retain_completed_file_history", "retain_prior_source_readable"],
    });

    const active = source("alpha", "active");
    expect(planPlanningSourceSelection(selectionInput({ fileSources: [active] }))).toMatchObject({
      kind: "fileSelected",
      selection: { kind: "eligible", selected: active },
    });

    const draft = source("delta", "draft");
    const forward = planPlanningSourceSelection(selectionInput({ fileSources: [draft, active] }));
    const reversed = planPlanningSourceSelection(selectionInput({ fileSources: [active, draft] }));
    expect(forward).toEqual(reversed);
    expect(forward).toMatchObject({ kind: "fileSelected", selection: { selected: active } });
  });

  test("uses frozen status rank and retains completed history", () => {
    const paused = source("alpha", "paused");
    const draft = source("delta", "draft");
    expect(planPlanningSourceSelection(selectionInput({ fileSources: [paused, draft] }))).toMatchObject({
      kind: "fileSelected",
      selection: { selected: draft },
    });
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [source("alpha", "active")],
      completedFileGoalIds: ["completed-goal"],
    }))).toMatchObject({
      kind: "fileSelected",
      retainedCompletedFileGoalIds: ["completed-goal"],
    });
  });

  test("resolves a same-rank tie only by one unique full three-field semantic match", () => {
    const alpha = source("alpha", "draft", "match");
    const beta = source("beta", "draft", "other");
    const matchingLegacy = source("legacy", "draft", "match", "user_defaults_expedition");
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [beta, alpha],
      userDefaultsSource: matchingLegacy,
    }))).toMatchObject({ kind: "fileSelected", selection: { selected: alpha } });

    const partialMatch = {
      ...matchingLegacy,
      semanticIdentity: { ...matchingLegacy.semanticIdentity, architectureAndStageIdentity: "different" },
    };
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [alpha, beta],
      userDefaultsSource: partialMatch,
    }))).toMatchObject({ kind: "selectionConflict", selection: { kind: "selectionConflict" } });

    const secondMatch = source("beta", "draft", "match");
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [alpha, secondMatch],
      userDefaultsSource: matchingLegacy,
    }))).toMatchObject({ kind: "selectionConflict", selection: { kind: "selectionConflict" } });
  });

  test("keeps File selected and emits only a non-blocking warning on UserDefaults mismatch", () => {
    const file = source("alpha");
    const legacy = source("legacy", "draft", "legacy", "user_defaults_expedition");
    expect(planPlanningSourceSelection(selectionInput({ fileSources: [file], userDefaultsSource: legacy }))).toMatchObject({
      kind: "fileSelected",
      selection: { kind: "legacyReconciliationWarning", blocking: false, selected: file, legacySourceId: "legacy" },
      actions: ["retain_completed_file_history", "persist_selection", "prepare_import", "retain_user_defaults_read_only"],
    });
  });

  test("uses UserDefaults only without an eligible File and no-ops for verified SwiftData", () => {
    const legacy = source("legacy", "draft", "legacy", "user_defaults_expedition");
    expect(planPlanningSourceSelection(selectionInput({ userDefaultsSource: legacy }))).toMatchObject({
      kind: "userDefaultsSelected",
      selection: { kind: "eligible", selected: legacy },
    });
    const verified = { ...source("verified", "active", "verified", "verified_swiftdata"), sourceFingerprint: fingerprint("d") };
    const verifiedLedger: PlanningMigrationLedger = {
      ...startedLedger,
      status: "completed",
      selectedGoalId: verified.goalId,
      sourceFingerprint: fingerprint("a"),
      candidateSetFingerprint: verified.candidateSetFingerprint,
      verifiedAt: "2026-07-22T00:01:00.000Z",
      completedAt: "2026-07-22T00:02:00.000Z",
    };
    expect(planPlanningSourceSelection(selectionInput({
      verifiedSwiftData: verified,
      verifiedLedger,
      fileSources: [source("alpha")],
    }))).toMatchObject({
      kind: "verifiedSwiftDataNoOp",
      source: verified,
      actions: ["retain_verified_swiftdata_authority", "retain_legacy_sources"],
    });
    expect(planPlanningSourceSelection(selectionInput({
      verifiedSwiftData: verified,
      verifiedLedger,
      fileSources: [source("alpha")],
      persistedSelection: { selectedGoalId: "legacy-selection", candidateSetFingerprint: fingerprint("f") },
    }))).toMatchObject({ kind: "verifiedSwiftDataNoOp", source: verified });
    expect(planPlanningSourceSelection(selectionInput({ verifiedSwiftData: verified }))).toMatchObject({
      kind: "contractRejected",
      errors: ["VERIFIED_AUTHORITY_PROOF_REQUIRED"],
    });
    expect(planPlanningSourceSelection(selectionInput({
      verifiedSwiftData: verified,
      verifiedLedger: { ...verifiedLedger, status: "started", verifiedAt: null, completedAt: null },
    }))).toMatchObject({ kind: "contractRejected", errors: ["VERIFIED_AUTHORITY_PROOF_REQUIRED"] });
    expect(planPlanningSourceSelection(selectionInput({
      verifiedSwiftData: verified,
      verifiedLedger: { ...verifiedLedger, destinationFingerprint: fingerprint("f") },
    }))).toMatchObject({ kind: "contractRejected", errors: ["VERIFIED_AUTHORITY_PROOF_MISMATCH"] });
    expect(planPlanningSourceSelection(selectionInput({
      verifiedSwiftData: { ...verified, sourceFingerprint: verifiedLedger.sourceFingerprint },
      verifiedLedger,
    }))).toMatchObject({ kind: "contractRejected", errors: ["VERIFIED_AUTHORITY_PROOF_MISMATCH"] });
  });

  test("turns persisted candidate-set drift into a deterministic blocking conflict", () => {
    const files = [source("beta", "draft"), source("alpha", "draft")];
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: files,
      persistedSelection: { selectedGoalId: "alpha", candidateSetFingerprint: fingerprint("f") },
    }))).toEqual({
      kind: "candidateSetDrift",
      blocking: true,
      persistedSelectedGoalId: "alpha",
      persistedCandidateSetFingerprint: fingerprint("f"),
      observedCandidateSetFingerprint: fingerprint("c"),
      candidateSourceIds: ["alpha", "beta"],
      actions: ["enter_read_only_recovery"],
    });
    expect(planPlanningSourceSelection(selectionInput({
      persistedSelection: { selectedGoalId: "alpha", candidateSetFingerprint: fingerprint("c") },
    }))).toMatchObject({
      kind: "candidateSetDrift",
      observedCandidateSetFingerprint: null,
      candidateSourceIds: [],
    });
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [source("alpha", "draft")],
      persistedSelection: { selectedGoalId: "missing", candidateSetFingerprint: fingerprint("c") },
    }))).toMatchObject({ kind: "candidateSetDrift", persistedSelectedGoalId: "missing" });
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [source("alpha", "draft"), source("beta", "active")],
      persistedSelection: { selectedGoalId: "alpha", candidateSetFingerprint: fingerprint("c") },
    }))).toMatchObject({ kind: "candidateSetDrift", persistedSelectedGoalId: "alpha" });
  });

  test("uses explicit code-point ordering for deterministic conflict evidence", () => {
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [source("ä", "draft"), source("z", "draft")],
    }))).toMatchObject({
      kind: "selectionConflict",
      selection: { candidateSourceIds: ["z", "ä"] },
    });
  });

  test("rejects unvalidated or wrong-kind source descriptors", () => {
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [{ ...source("alpha"), sourceFingerprint: "invalid" }],
    }))).toMatchObject({ kind: "contractRejected", actions: [] });
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [source("legacy", "draft", "legacy", "user_defaults_expedition")],
    }))).toMatchObject({ kind: "contractRejected", errors: ["SOURCE_KIND_MISMATCH"], actions: [] });
    expect(planPlanningSourceSelection(selectionInput({ fileSources: [source("alpha"), source("alpha")] }))).toMatchObject({
      kind: "contractRejected", errors: ["DUPLICATE_SOURCE_IDS"],
    });
    expect(planPlanningSourceSelection(selectionInput({
      fileSources: [source("alpha"), { ...source("beta"), candidateSetFingerprint: fingerprint("f") }],
    }))).toMatchObject({ kind: "contractRejected", errors: ["CANDIDATE_SET_FINGERPRINT_MISMATCH"] });
    expect(planPlanningSourceSelection(selectionInput({
      userDefaultsSource: source("alpha", "active", "alpha", "file_repository"),
    }))).toMatchObject({ kind: "contractRejected", errors: ["SOURCE_KIND_MISMATCH"] });
    expect(planPlanningSourceSelection(selectionInput({
      verifiedSwiftData: source("alpha", "active", "alpha", "file_repository"),
    }))).toMatchObject({ kind: "contractRejected", errors: ["SOURCE_KIND_MISMATCH"] });
  });

  test("starts transaction A only with a Contract-valid immutable import plan", () => {
    expect(planPlanningMigrationTransition(transitionInput())).toEqual({
      kind: "startImport",
      importPlan: {
        migrationId: "migration-a",
        selectedGoalId: "alpha",
        sourceFingerprint: fingerprint("a"),
        destinationFingerprint: fingerprint("d"),
        candidateSetFingerprint: fingerprint("c"),
        preserveAggregateVersion: true,
        preserveEventHistory: true,
        immutableCollisionPolicy: "reject",
        collisionOutcome: "atomic_rollback",
        operations: ["validate", "insert_owned_rows", "write_started_ledger"],
      },
      actions: ["start_transaction_a"],
    });
  });

  test("discards prepared rows and starts fresh when the selected source changes before completion", () => {
    const changed = { ...source("alpha"), sourceFingerprint: fingerprint("b") };
    expect(planPlanningMigrationTransition(transitionInput({ source: changed, ledger: startedLedger }))).toEqual({
      kind: "discardPreparedAndRetry",
      migrationId: "migration-a",
      actions: [
        "discard_prepared_import",
        "record_failed_in_separate_transaction",
        "discard_failed_import",
        "start_fresh_import",
      ],
    });
  });

  test("applies candidate, source, and destination checks in the declared status-specific order", () => {
    const changedSource = { ...source("alpha"), sourceFingerprint: fingerprint("b") };
    const changedCandidate = {
      ...changedSource,
      candidateSetFingerprint: fingerprint("f"),
    };
    const changedDestination = fingerprint("e");
    const completed: PlanningMigrationLedger = {
      ...startedLedger,
      status: "completed",
      verifiedAt: "2026-07-22T00:01:00.000Z",
      completedAt: "2026-07-22T00:02:00.000Z",
    };

    expect(planPlanningMigrationTransition(transitionInput({
      source: changedCandidate,
      ledger: completed,
      destinationFingerprint: changedDestination,
    }))).toMatchObject({ kind: "candidateSetDrift" });
    expect(planPlanningMigrationTransition(transitionInput({
      source: changedSource,
      ledger: completed,
      destinationFingerprint: changedDestination,
    }))).toMatchObject({ kind: "migrationSourceConflict" });
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: completed,
      destinationFingerprint: changedDestination,
    }))).toMatchObject({ kind: "contractRejected", errors: ["MIGRATION_LEDGER_BINDING_MISMATCH"] });

    expect(planPlanningMigrationTransition(transitionInput({
      source: changedSource,
      ledger: startedLedger,
      destinationFingerprint: changedDestination,
    }))).toMatchObject({ kind: "discardPreparedAndRetry" });
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: startedLedger,
      destinationFingerprint: changedDestination,
    }))).toMatchObject({ kind: "contractRejected", errors: ["MIGRATION_LEDGER_BINDING_MISMATCH"] });
  });

  test("resumes or retries failed imports without stale destination binding", () => {
    const changedDestination = fingerprint("e");
    const failedWithOwned: PlanningMigrationLedger = {
      ...startedLedger,
      status: "failed",
      failure: {
        category: "migrationFailure",
        code: "CLEANUP_INTERRUPTED",
        retryable: true,
        messageKey: "planning.migration.failed",
      },
    };
    const failedEmpty: PlanningMigrationLedger = {
      ...failedWithOwned,
      ownedRecordIds: [],
    };
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: failedWithOwned,
      destinationFingerprint: changedDestination,
    }))).toMatchObject({ kind: "resumeCleanup", ownedRecordIds: ["alpha", "event-1"] });
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: failedEmpty,
      destinationFingerprint: changedDestination,
    }))).toMatchObject({
      kind: "retryFailedImport",
      actions: ["discard_failed_import", "start_fresh_import"],
    });
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: failedEmpty,
      destinationFingerprint: changedDestination,
      cleanupState: "interrupted",
    }))).toMatchObject({ kind: "resumeCleanup", ownedRecordIds: [] });
  });

  test("keeps an existing conflict terminal after candidate binding even when source and destination drift", () => {
    const completed: PlanningMigrationLedger = {
      ...startedLedger,
      status: "completed",
      verifiedAt: "2026-07-22T00:01:00.000Z",
      completedAt: "2026-07-22T00:02:00.000Z",
    };
    const conflictValue = {
      migrationId: "migration-a",
      selectedGoalId: "alpha",
      completedAt: "2026-07-22T00:02:00.000Z",
      completedSourceFingerprint: fingerprint("a"),
      observedSourceFingerprint: fingerprint("b"),
      candidateSetFingerprint: fingerprint("c"),
      blocking: true,
      readOnly: true,
      overwriteAllowed: false,
    } as const;
    const conflict: PlanningMigrationLedger = {
      ...completed,
      status: "conflict",
      conflict: conflictValue,
    };
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: conflict,
      source: { ...source("alpha"), sourceFingerprint: fingerprint("f") },
      destinationFingerprint: fingerprint("e"),
    }))).toEqual({
      kind: "conflictNoOp",
      conflict: conflictValue,
      actions: ["enter_read_only_recovery"],
    });
  });

  test("resumes fresh verification and completes only a matching verified receipt", () => {
    expect(planPlanningMigrationTransition(transitionInput({ ledger: startedLedger }))).toEqual({
      kind: "resumePreparedVerification",
      migrationId: "migration-a",
      actions: ["resume_fresh_context_verification"],
    });
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: startedLedger,
      verificationOutcome: {
        kind: "matched",
        receipt: {
          kind: "verified",
          migrationId: "migration-a",
          verifiedFingerprint: fingerprint("d"),
          verificationContext: "fresh_context",
        },
      },
    }))).toEqual({
      kind: "completePreparedImport",
      migrationId: "migration-a",
      actions: ["complete_transaction_b"],
    });
  });

  test("plans bounded cleanup, separate failure recording, interrupted cleanup resume, and failed retry", () => {
    const preparedOnly = planPlanningMigrationTransition(transitionInput({
      ledger: startedLedger,
      preparedReceipt: {
        kind: "prepared",
        migrationId: "migration-a",
        destinationFingerprint: fingerprint("d"),
        ownedRecordIds: ["alpha", "event-1"],
      },
    }));
    expect(preparedOnly).toEqual({
      kind: "resumePreparedVerification",
      migrationId: "migration-a",
      actions: ["resume_fresh_context_verification"],
    });
    const mismatch = planPlanningMigrationTransition(transitionInput({
      ledger: startedLedger,
      verificationOutcome: {
        kind: "mismatched",
        expectedFingerprint: fingerprint("d"),
        observedFingerprint: fingerprint("f"),
        reason: "incomplete_rows",
      },
    }));
    expect(mismatch).toEqual({
      kind: "cleanupPreparedImport",
      migrationId: "migration-a",
      ownedRecordIds: ["alpha", "event-1"],
      actions: ["bounded_cleanup_owned_rows", "record_failed_in_separate_transaction", "allow_retry"],
    });
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: startedLedger,
      cleanupState: "interrupted",
    }))).toEqual({
      kind: "resumeCleanup",
      migrationId: "migration-a",
      ownedRecordIds: ["alpha", "event-1"],
      actions: ["resume_idempotent_bounded_cleanup"],
    });
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: startedLedger,
      cleanupState: "completed",
    }))).toEqual({
      kind: "recordFailureAfterCleanup",
      migrationId: "migration-a",
      actions: ["record_failed_in_separate_transaction", "allow_retry"],
    });
    const failed: PlanningMigrationLedger = {
      ...startedLedger,
      status: "failed",
      ownedRecordIds: [],
      failure: { category: "migrationFailure", code: "PREPARED_MISMATCH", retryable: true, messageKey: "planning.migration.failed" },
    };
    expect(planPlanningMigrationTransition(transitionInput({ ledger: failed }))).toEqual({
      kind: "retryFailedImport",
      migrationId: "migration-a",
      actions: ["discard_failed_import", "start_fresh_import"],
    });
  });

  test("no-ops for unchanged completed migration and blocks changed source without overwrite", () => {
    const completed: PlanningMigrationLedger = {
      ...startedLedger,
      status: "completed",
      verifiedAt: "2026-07-22T00:01:00.000Z",
      completedAt: "2026-07-22T00:02:00.000Z",
    };
    expect(planPlanningMigrationTransition(transitionInput({ ledger: completed }))).toEqual({
      kind: "completedNoOp",
      migrationId: "migration-a",
      actions: ["observe_completed"],
    });
    const changed = { ...source("alpha"), sourceFingerprint: fingerprint("b") };
    expect(planPlanningMigrationTransition(transitionInput({ source: changed, ledger: completed }))).toMatchObject({
      kind: "migrationSourceConflict",
      conflict: {
        blocking: true,
        readOnly: true,
        overwriteAllowed: false,
        completedSourceFingerprint: fingerprint("a"),
        observedSourceFingerprint: fingerprint("b"),
      },
      actions: ["record_migration_source_conflict", "enter_read_only_recovery"],
    });
  });

  test("rejects invalid Contract ledger and receipt payloads", () => {
    expect(planPlanningMigrationTransition(transitionInput({ ledger: { ...startedLedger, ownedRecordIds: [] } }))).toMatchObject({
      kind: "contractRejected",
      actions: [],
    });
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: startedLedger,
      verificationOutcome: { kind: "matched", receipt: { kind: "verified" } },
    }))).toMatchObject({
      kind: "contractRejected",
      actions: [],
    });
    expect(planPlanningMigrationTransition(transitionInput({
      preparedReceipt: {
        kind: "prepared",
        migrationId: "migration-a",
        destinationFingerprint: fingerprint("d"),
        ownedRecordIds: ["alpha"],
      },
    }))).toMatchObject({ kind: "contractRejected", errors: ["IMPORT_PHASE_EVIDENCE_WITHOUT_LEDGER"] });
    expect(planPlanningMigrationTransition(transitionInput({
      verificationOutcome: {
        kind: "matched",
        receipt: {
          kind: "verified",
          migrationId: "migration-a",
          verifiedFingerprint: fingerprint("d"),
          verificationContext: "fresh_context",
        },
      },
    }))).toMatchObject({ kind: "contractRejected", errors: ["IMPORT_PHASE_EVIDENCE_WITHOUT_LEDGER"] });
  });

  test("fails closed when non-started ledger states receive contradictory phase evidence", () => {
    const completed: PlanningMigrationLedger = {
      ...startedLedger,
      status: "completed",
      verifiedAt: "2026-07-22T00:01:00.000Z",
      completedAt: "2026-07-22T00:02:00.000Z",
    };
    const conflictValue = {
      migrationId: "migration-a",
      selectedGoalId: "alpha",
      completedAt: "2026-07-22T00:02:00.000Z",
      completedSourceFingerprint: fingerprint("a"),
      observedSourceFingerprint: fingerprint("b"),
      candidateSetFingerprint: fingerprint("c"),
      blocking: true,
      readOnly: true,
      overwriteAllowed: false,
    } as const;
    const conflict: PlanningMigrationLedger = { ...completed, status: "conflict", conflict: conflictValue };
    const failed: PlanningMigrationLedger = {
      ...startedLedger,
      status: "failed",
      ownedRecordIds: [],
      failure: { category: "migrationFailure", code: "CLEANED", retryable: true, messageKey: "planning.migration.failed" },
    };
    const preparedReceipt = {
      kind: "prepared",
      migrationId: "migration-a",
      destinationFingerprint: fingerprint("d"),
      ownedRecordIds: ["alpha"],
    };
    const matched = {
      kind: "matched",
      receipt: {
        kind: "verified",
        migrationId: "migration-a",
        verifiedFingerprint: fingerprint("d"),
        verificationContext: "fresh_context",
      },
    };
    for (const overrides of [
      { ledger: completed, preparedReceipt },
      { ledger: completed, verificationOutcome: matched },
      { ledger: completed, cleanupState: "interrupted" },
      { ledger: conflict, preparedReceipt },
      { ledger: conflict, verificationOutcome: matched },
      { ledger: failed, preparedReceipt },
      { ledger: failed, verificationOutcome: matched },
    ]) {
      expect(planPlanningMigrationTransition(transitionInput(overrides))).toMatchObject({
        kind: "contractRejected",
        errors: ["CONTRADICTORY_PHASE_EVIDENCE"],
      });
    }
    expect(planPlanningMigrationTransition(transitionInput({ ledger: failed, cleanupState: "completed" }))).toMatchObject({
      kind: "retryFailedImport",
    });
    for (const cleanupState of ["interrupted", "completed"] as const) {
      expect(planPlanningMigrationTransition(transitionInput({
        ledger: startedLedger,
        cleanupState,
        verificationOutcome: matched,
      }))).toMatchObject({ kind: "contractRejected", errors: ["CONTRADICTORY_PHASE_EVIDENCE"] });
    }
    const mismatched = {
      kind: "mismatched",
      expectedFingerprint: fingerprint("d"),
      observedFingerprint: fingerprint("f"),
      reason: "fingerprint_mismatch",
    };
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: startedLedger,
      cleanupState: "interrupted",
      verificationOutcome: mismatched,
    }))).toMatchObject({ kind: "resumeCleanup" });
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: startedLedger,
      cleanupState: "completed",
      verificationOutcome: mismatched,
    }))).toMatchObject({ kind: "recordFailureAfterCleanup" });
  });

  test("compares prepared ownership IDs without delimiter collisions", () => {
    const collisionLedger: PlanningMigrationLedger = {
      ...startedLedger,
      ownedRecordIds: ["a", "b\0c"],
    };
    expect(planPlanningMigrationTransition(transitionInput({
      ledger: collisionLedger,
      preparedReceipt: {
        kind: "prepared",
        migrationId: "migration-a",
        destinationFingerprint: fingerprint("d"),
        ownedRecordIds: ["a\0b", "c"],
      },
    }))).toMatchObject({ kind: "contractRejected", errors: ["PREPARED_RECEIPT_BINDING_MISMATCH"] });
  });
});
