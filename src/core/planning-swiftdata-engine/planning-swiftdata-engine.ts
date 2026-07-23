import {
  validateImportPlan,
  validateImportReceipt,
  validateMigrationLedger,
  validateMigrationSourceConflict,
  validateSelectionResult,
  validateSourceDescriptor,
} from "../planning-swiftdata-contract";
import { PLANNING_SWIFTDATA_KNOWLEDGE } from "../planning-swiftdata-knowledge-library";
import type {
  PlanningImportPlan,
  PlanningMigrationLedger,
  PlanningMigrationSourceConflict,
  PlanningSourceDescriptor,
  PlanningSourceSelectionResult,
} from "../planning-swiftdata-contract";

type Value = Record<string, unknown>;
type SourceDriftRetryActions = [
  ...typeof PLANNING_SWIFTDATA_KNOWLEDGE.migration.uncompletedSourceChangeRecovery,
];
type FailedImportRetryActions = [
  ...typeof PLANNING_SWIFTDATA_KNOWLEDGE.migration.failedImportRetry,
];

export type PlanningSourceSelectionPlan =
  | { kind: "contractRejected"; errors: string[]; actions: [] }
  | { kind: "verifiedSwiftDataNoOp"; source: PlanningSourceDescriptor; actions: ["retain_verified_swiftdata_authority", "retain_legacy_sources"] }
  | { kind: "noEligibleSource"; retainedCompletedFileGoalIds: string[]; actions: ["retain_completed_file_history", "retain_prior_source_readable"] }
  | { kind: "fileSelected"; selection: PlanningSourceSelectionResult; retainedCompletedFileGoalIds: string[]; actions: ["retain_completed_file_history", "persist_selection", "prepare_import"] | ["retain_completed_file_history", "persist_selection", "prepare_import", "retain_user_defaults_read_only"] }
  | { kind: "userDefaultsSelected"; selection: PlanningSourceSelectionResult; retainedCompletedFileGoalIds: string[]; actions: ["retain_completed_file_history", "persist_selection", "prepare_import"] }
  | { kind: "selectionConflict"; selection: PlanningSourceSelectionResult; retainedCompletedFileGoalIds: string[]; actions: ["enter_read_only_recovery"] }
  | { kind: "candidateSetDrift"; blocking: true; persistedSelectedGoalId: string; persistedCandidateSetFingerprint: string; observedCandidateSetFingerprint: string | null; candidateSourceIds: string[]; actions: ["enter_read_only_recovery"] };

export type PlanningMigrationTransitionPlan =
  | { kind: "contractRejected"; errors: string[]; actions: [] }
  | { kind: "startImport"; importPlan: PlanningImportPlan; actions: ["start_transaction_a"] }
  | { kind: "candidateSetDrift"; migrationId: string; actions: ["enter_read_only_recovery"] }
  | { kind: "discardPreparedAndRetry"; migrationId: string; actions: SourceDriftRetryActions }
  | { kind: "resumePreparedVerification"; migrationId: string; actions: ["resume_fresh_context_verification"] }
  | { kind: "completePreparedImport"; migrationId: string; actions: ["complete_transaction_b"] }
  | { kind: "cleanupPreparedImport"; migrationId: string; ownedRecordIds: string[]; actions: ["bounded_cleanup_owned_rows", "record_failed_in_separate_transaction", "allow_retry"] }
  | { kind: "resumeCleanup"; migrationId: string; ownedRecordIds: string[]; actions: ["resume_idempotent_bounded_cleanup"] }
  | { kind: "recordFailureAfterCleanup"; migrationId: string; actions: ["record_failed_in_separate_transaction", "allow_retry"] }
  | { kind: "retryFailedImport"; migrationId: string; actions: FailedImportRetryActions }
  | { kind: "completedNoOp"; migrationId: string; actions: ["observe_completed"] }
  | { kind: "conflictNoOp"; conflict: PlanningMigrationSourceConflict; actions: ["enter_read_only_recovery"] }
  | { kind: "migrationSourceConflict"; conflict: PlanningMigrationSourceConflict; actions: ["record_migration_source_conflict", "enter_read_only_recovery"] };

const SHA = /^[a-f0-9]{64}$/;
const obj = (value: unknown): value is Value => value !== null && typeof value === "object" && !Array.isArray(value);
const nonblank = (value: unknown): value is string => typeof value === "string" && value.trim() === value && value.length > 0;
const fingerprint = (value: unknown): value is string => typeof value === "string" && SHA.test(value);
const reject = (...errors: string[]): PlanningSourceSelectionPlan & PlanningMigrationTransitionPlan => ({
  kind: "contractRejected",
  errors: [...new Set(errors)],
  actions: [],
});

function hasExactKeys(value: Value, keys: readonly string[]): boolean {
  return Object.keys(value).length === keys.length && keys.every((key) => key in value);
}

function validatedSource(value: unknown, kind: PlanningSourceDescriptor["sourceKind"]): PlanningSourceDescriptor | string[] {
  const validation = validateSourceDescriptor(value);
  if (!validation.ok) return validation.errors;
  const descriptor = value as PlanningSourceDescriptor;
  return descriptor.sourceKind === kind ? descriptor : ["SOURCE_KIND_MISMATCH"];
}

function sameSemanticIdentity(left: PlanningSourceDescriptor, right: PlanningSourceDescriptor): boolean {
  return PLANNING_SWIFTDATA_KNOWLEDGE.sourceSelection.semanticMatchFields.every((field) =>
    left.semanticIdentity[field as keyof PlanningSourceDescriptor["semanticIdentity"]]
      === right.semanticIdentity[field as keyof PlanningSourceDescriptor["semanticIdentity"]],
  );
}

function validateSelectionInput(value: unknown):
  | { verifiedSwiftData: PlanningSourceDescriptor | null; verifiedLedger: PlanningMigrationLedger | null; fileSources: PlanningSourceDescriptor[]; completedFileGoalIds: string[]; userDefaultsSource: PlanningSourceDescriptor | null; persistedSelection: { selectedGoalId: string; candidateSetFingerprint: string } | null }
  | string[] {
  if (!obj(value) || !hasExactKeys(value, ["verifiedSwiftData", "verifiedLedger", "fileSources", "completedFileGoalIds", "userDefaultsSource", "persistedSelection"])) return ["INVALID_SELECTION_INPUT"];
  const errors: string[] = [];
  let verifiedSwiftData: PlanningSourceDescriptor | null = null;
  if (value.verifiedSwiftData !== null) {
    const checked = validatedSource(value.verifiedSwiftData, "verified_swiftdata");
    if (Array.isArray(checked)) errors.push(...checked);
    else verifiedSwiftData = checked;
  }
  let verifiedLedger: PlanningMigrationLedger | null = null;
  if (value.verifiedLedger !== null) {
    const ledgerValidation = validateMigrationLedger(value.verifiedLedger);
    if (!ledgerValidation.ok) errors.push(...ledgerValidation.errors);
    else verifiedLedger = value.verifiedLedger as PlanningMigrationLedger;
  }
  const fileSources: PlanningSourceDescriptor[] = [];
  if (!Array.isArray(value.fileSources)) errors.push("INVALID_FILE_SOURCES");
  else for (const candidate of value.fileSources) {
    const checked = validatedSource(candidate, "file_repository");
    if (Array.isArray(checked)) errors.push(...checked);
    else fileSources.push(checked);
  }
  let userDefaultsSource: PlanningSourceDescriptor | null = null;
  if (value.userDefaultsSource !== null) {
    const checked = validatedSource(value.userDefaultsSource, "user_defaults_expedition");
    if (Array.isArray(checked)) errors.push(...checked);
    else userDefaultsSource = checked;
  }
  const completedFileGoalIds = value.completedFileGoalIds;
  if (!Array.isArray(completedFileGoalIds) || completedFileGoalIds.some((id) => !nonblank(id))) errors.push("INVALID_COMPLETED_FILE_GOAL_IDS");
  else if (new Set(completedFileGoalIds).size !== completedFileGoalIds.length) errors.push("DUPLICATE_COMPLETED_FILE_GOAL_IDS");
  const sourceIds = fileSources.map((candidate) => candidate.sourceId);
  if (new Set(sourceIds).size !== sourceIds.length) errors.push("DUPLICATE_SOURCE_IDS");
  const candidateFingerprints = new Set(fileSources.map((candidate) => candidate.candidateSetFingerprint));
  if (candidateFingerprints.size > 1) errors.push("CANDIDATE_SET_FINGERPRINT_MISMATCH");
  let persistedSelection: { selectedGoalId: string; candidateSetFingerprint: string } | null = null;
  if (value.persistedSelection !== null) {
    if (!obj(value.persistedSelection)
      || !hasExactKeys(value.persistedSelection, ["selectedGoalId", "candidateSetFingerprint"])
      || !nonblank(value.persistedSelection.selectedGoalId)
      || !fingerprint(value.persistedSelection.candidateSetFingerprint)) errors.push("INVALID_PERSISTED_SELECTION");
    else persistedSelection = value.persistedSelection as { selectedGoalId: string; candidateSetFingerprint: string };
  }
  if (errors.length > 0) return [...new Set(errors)];
  return {
    verifiedSwiftData,
    verifiedLedger,
    fileSources,
    completedFileGoalIds: [...completedFileGoalIds as string[]].sort(),
    userDefaultsSource,
    persistedSelection,
  };
}

export function planPlanningSourceSelection(value: unknown): PlanningSourceSelectionPlan {
  const input = validateSelectionInput(value);
  if (Array.isArray(input)) return reject(...input);
  if (input.verifiedSwiftData) {
    if (!input.verifiedLedger || input.verifiedLedger.status !== "completed") {
      return reject("VERIFIED_AUTHORITY_PROOF_REQUIRED");
    }
    if (input.verifiedLedger.selectedGoalId !== input.verifiedSwiftData.goalId
      || input.verifiedLedger.destinationFingerprint !== input.verifiedSwiftData.sourceFingerprint
      || input.verifiedLedger.candidateSetFingerprint !== input.verifiedSwiftData.candidateSetFingerprint) {
      return reject("VERIFIED_AUTHORITY_PROOF_MISMATCH");
    }
    return {
      kind: "verifiedSwiftDataNoOp",
      source: input.verifiedSwiftData,
      actions: ["retain_verified_swiftdata_authority", "retain_legacy_sources"],
    };
  }
  if (input.verifiedLedger) return reject("VERIFIED_AUTHORITY_DESCRIPTOR_REQUIRED");
  const sortedFiles = [...input.fileSources].sort((left, right) =>
    left.sourceId < right.sourceId ? -1 : left.sourceId > right.sourceId ? 1 : 0,
  );
  const candidateSourceIds = sortedFiles.length > 0
    ? sortedFiles.map((candidate) => candidate.sourceId)
    : input.userDefaultsSource ? [input.userDefaultsSource.sourceId] : [];
  const observedCandidateSetFingerprint = sortedFiles[0]?.candidateSetFingerprint
    ?? input.userDefaultsSource?.candidateSetFingerprint;
  const drift = (): PlanningSourceSelectionPlan => ({
    kind: "candidateSetDrift",
    blocking: true,
    persistedSelectedGoalId: input.persistedSelection!.selectedGoalId,
    persistedCandidateSetFingerprint: input.persistedSelection!.candidateSetFingerprint,
    observedCandidateSetFingerprint: observedCandidateSetFingerprint ?? null,
    candidateSourceIds,
    actions: ["enter_read_only_recovery"],
  });
  if (input.persistedSelection
    && input.persistedSelection.candidateSetFingerprint !== observedCandidateSetFingerprint) {
    return drift();
  }
  if (sortedFiles.length === 0) {
    if (!input.userDefaultsSource) return {
      kind: "noEligibleSource",
      retainedCompletedFileGoalIds: input.completedFileGoalIds,
      actions: ["retain_completed_file_history", "retain_prior_source_readable"],
    };
    if (input.persistedSelection && input.persistedSelection.selectedGoalId !== input.userDefaultsSource.goalId) return drift();
    const selection = { kind: "eligible", selected: input.userDefaultsSource } as const;
    if (!validateSelectionResult(selection).ok) return reject(...validateSelectionResult(selection).errors);
    return {
      kind: "userDefaultsSelected",
      selection,
      retainedCompletedFileGoalIds: input.completedFileGoalIds,
      actions: ["retain_completed_file_history", "persist_selection", "prepare_import"],
    };
  }
  const rank = PLANNING_SWIFTDATA_KNOWLEDGE.sourceSelection.fileStatusRank;
  const bestRank = Math.min(...sortedFiles.map((candidate) => rank.indexOf(candidate.goalStatus)));
  const tied = sortedFiles.filter((candidate) => rank.indexOf(candidate.goalStatus) === bestRank);
  let selected: PlanningSourceDescriptor | undefined;
  if (tied.length === 1) selected = tied[0];
  else if (input.userDefaultsSource) {
    const matches = tied.filter((candidate) => sameSemanticIdentity(candidate, input.userDefaultsSource as PlanningSourceDescriptor));
    if (matches.length === 1) selected = matches[0];
  }
  if (!selected) {
    const selection = {
      kind: "selectionConflict",
      blocking: true,
      candidateSourceIds: tied.map((candidate) => candidate.sourceId),
      candidateSetFingerprint: tied[0].candidateSetFingerprint,
    } as const;
    if (!validateSelectionResult(selection).ok) return reject(...validateSelectionResult(selection).errors);
    return {
      kind: "selectionConflict",
      selection,
      retainedCompletedFileGoalIds: input.completedFileGoalIds,
      actions: ["enter_read_only_recovery"],
    };
  }
  if (input.persistedSelection && input.persistedSelection.selectedGoalId !== selected.goalId) return drift();
  const mismatch = input.userDefaultsSource && !sameSemanticIdentity(selected, input.userDefaultsSource);
  const selection: PlanningSourceSelectionResult = mismatch
    ? { kind: "legacyReconciliationWarning", blocking: false, selected, legacySourceId: input.userDefaultsSource!.sourceId }
    : { kind: "eligible", selected };
  const validation = validateSelectionResult(selection);
  if (!validation.ok) return reject(...validation.errors);
  return {
    kind: "fileSelected",
    selection,
    retainedCompletedFileGoalIds: input.completedFileGoalIds,
    actions: mismatch
      ? ["retain_completed_file_history", "persist_selection", "prepare_import", "retain_user_defaults_read_only"]
      : ["retain_completed_file_history", "persist_selection", "prepare_import"],
  };
}

function validateTransitionInput(value: unknown):
  | { migrationId: string; destinationFingerprint: string; source: PlanningSourceDescriptor; ledger: PlanningMigrationLedger | null; preparedReceipt: Value | null; verificationOutcome: Value; cleanupState: "not_started" | "interrupted" | "completed" }
  | string[] {
  if (!obj(value) || !hasExactKeys(value, ["migrationId", "destinationFingerprint", "source", "ledger", "preparedReceipt", "verificationOutcome", "cleanupState"])) return ["INVALID_TRANSITION_INPUT"];
  const errors: string[] = [];
  if (!nonblank(value.migrationId)) errors.push("INVALID_ID");
  if (!fingerprint(value.destinationFingerprint)) errors.push("INVALID_FINGERPRINT");
  const sourceValidation = validateSourceDescriptor(value.source);
  if (!sourceValidation.ok) errors.push(...sourceValidation.errors);
  if (value.ledger !== null) {
    const ledgerValidation = validateMigrationLedger(value.ledger);
    if (!ledgerValidation.ok) errors.push(...ledgerValidation.errors);
  }
  if (value.preparedReceipt !== null) {
    const receiptValidation = validateImportReceipt(value.preparedReceipt);
    if (!receiptValidation.ok) errors.push(...receiptValidation.errors);
    else if (!obj(value.preparedReceipt) || value.preparedReceipt.kind !== "prepared") errors.push("PREPARED_RECEIPT_REQUIRED");
  }
  if (!obj(value.verificationOutcome)) errors.push("INVALID_VERIFICATION_OUTCOME");
  else if (value.verificationOutcome.kind === "not_run") {
    if (!hasExactKeys(value.verificationOutcome, ["kind"])) errors.push("INVALID_VERIFICATION_OUTCOME");
  } else if (value.verificationOutcome.kind === "matched") {
    if (!hasExactKeys(value.verificationOutcome, ["kind", "receipt"])) errors.push("INVALID_VERIFICATION_OUTCOME");
    const receiptValidation = validateImportReceipt(value.verificationOutcome.receipt);
    if (!receiptValidation.ok) errors.push(...receiptValidation.errors);
    else if (!obj(value.verificationOutcome.receipt) || value.verificationOutcome.receipt.kind !== "verified") errors.push("VERIFIED_RECEIPT_REQUIRED");
  } else if (value.verificationOutcome.kind === "mismatched") {
    if (!hasExactKeys(value.verificationOutcome, ["kind", "expectedFingerprint", "observedFingerprint", "reason"])
      || !fingerprint(value.verificationOutcome.expectedFingerprint)
      || !fingerprint(value.verificationOutcome.observedFingerprint)
      || value.verificationOutcome.expectedFingerprint === value.verificationOutcome.observedFingerprint
      || !(value.verificationOutcome.reason === "fingerprint_mismatch" || value.verificationOutcome.reason === "incomplete_rows")) {
      errors.push("INVALID_VERIFICATION_OUTCOME");
    }
  } else {
    errors.push("INVALID_VERIFICATION_OUTCOME");
  }
  if (!(value.cleanupState === "not_started" || value.cleanupState === "interrupted" || value.cleanupState === "completed")) errors.push("INVALID_CLEANUP_STATE");
  if (errors.length > 0) return [...new Set(errors)];
  return value as unknown as {
    migrationId: string;
    destinationFingerprint: string;
    source: PlanningSourceDescriptor;
    ledger: PlanningMigrationLedger | null;
    preparedReceipt: Value | null;
    verificationOutcome: Value;
    cleanupState: "not_started" | "interrupted" | "completed";
  };
}

function sameIds(left: readonly string[], right: readonly string[]): boolean {
  if (left.length !== right.length) return false;
  const rightIds = new Set(right);
  return left.every((id) => rightIds.has(id));
}

export function planPlanningMigrationTransition(value: unknown): PlanningMigrationTransitionPlan {
  const input = validateTransitionInput(value);
  if (Array.isArray(input)) return reject(...input);
  if (input.ledger === null) {
    if (input.preparedReceipt !== null || input.verificationOutcome.kind !== "not_run" || input.cleanupState !== "not_started") {
      return reject("IMPORT_PHASE_EVIDENCE_WITHOUT_LEDGER");
    }
    const importPlan: PlanningImportPlan = {
      migrationId: input.migrationId,
      selectedGoalId: input.source.goalId,
      sourceFingerprint: input.source.sourceFingerprint,
      destinationFingerprint: input.destinationFingerprint,
      candidateSetFingerprint: input.source.candidateSetFingerprint,
      preserveAggregateVersion: true,
      preserveEventHistory: true,
      immutableCollisionPolicy: "reject",
      collisionOutcome: "atomic_rollback",
      operations: ["validate", "insert_owned_rows", "write_started_ledger"],
    };
    const validation = validateImportPlan(importPlan);
    if (!validation.ok) return reject(...validation.errors);
    return { kind: "startImport", importPlan, actions: ["start_transaction_a"] };
  }
  const ledger = input.ledger;
  if (ledger.migrationId !== input.migrationId || ledger.selectedGoalId !== input.source.goalId) {
    return reject("MIGRATION_LEDGER_BINDING_MISMATCH");
  }
  if (ledger.candidateSetFingerprint !== input.source.candidateSetFingerprint) return {
    kind: "candidateSetDrift",
    migrationId: ledger.migrationId,
    actions: ["enter_read_only_recovery"],
  };
  if (ledger.status === "completed") {
    if (ledger.sourceFingerprint !== input.source.sourceFingerprint) {
      const conflict: PlanningMigrationSourceConflict = {
        migrationId: ledger.migrationId,
        selectedGoalId: ledger.selectedGoalId,
        completedAt: ledger.completedAt,
        completedSourceFingerprint: ledger.sourceFingerprint,
        observedSourceFingerprint: input.source.sourceFingerprint,
        candidateSetFingerprint: ledger.candidateSetFingerprint,
        blocking: true,
        readOnly: true,
        overwriteAllowed: false,
      };
      const validation = validateMigrationSourceConflict(conflict);
      if (!validation.ok) return reject(...validation.errors);
      return {
        kind: "migrationSourceConflict",
        conflict,
        actions: ["record_migration_source_conflict", "enter_read_only_recovery"],
      };
    }
    if (ledger.destinationFingerprint !== input.destinationFingerprint) {
      return reject("MIGRATION_LEDGER_BINDING_MISMATCH");
    }
    if (input.preparedReceipt !== null || input.verificationOutcome.kind !== "not_run"
      || input.cleanupState !== "not_started") return reject("CONTRADICTORY_PHASE_EVIDENCE");
    return {
      kind: "completedNoOp",
      migrationId: ledger.migrationId,
      actions: ["observe_completed"],
    };
  }
  if (ledger.status === "conflict") {
    if (input.preparedReceipt !== null || input.verificationOutcome.kind !== "not_run"
      || input.cleanupState !== "not_started") return reject("CONTRADICTORY_PHASE_EVIDENCE");
    return {
      kind: "conflictNoOp",
      conflict: ledger.conflict,
      actions: ["enter_read_only_recovery"],
    };
  }
  if (ledger.status === "failed") {
    if (input.preparedReceipt !== null || input.verificationOutcome.kind !== "not_run") {
      return reject("CONTRADICTORY_PHASE_EVIDENCE");
    }
    if (ledger.ownedRecordIds.length > 0 || input.cleanupState === "interrupted") return {
      kind: "resumeCleanup",
      migrationId: ledger.migrationId,
      ownedRecordIds: [...ledger.ownedRecordIds].sort(),
      actions: ["resume_idempotent_bounded_cleanup"],
    };
    return {
      kind: "retryFailedImport",
      migrationId: ledger.migrationId,
      actions: [...PLANNING_SWIFTDATA_KNOWLEDGE.migration.failedImportRetry],
    };
  }
  if (ledger.sourceFingerprint !== input.source.sourceFingerprint) return {
    kind: "discardPreparedAndRetry",
    migrationId: ledger.migrationId,
    actions: [...PLANNING_SWIFTDATA_KNOWLEDGE.migration.uncompletedSourceChangeRecovery],
  };
  if (ledger.destinationFingerprint !== input.destinationFingerprint) {
    return reject("MIGRATION_LEDGER_BINDING_MISMATCH");
  }
  if (input.cleanupState !== "not_started" && input.verificationOutcome.kind === "matched") {
    return reject("CONTRADICTORY_PHASE_EVIDENCE");
  }
  if (input.cleanupState === "interrupted") return {
    kind: "resumeCleanup",
    migrationId: ledger.migrationId,
    ownedRecordIds: [...ledger.ownedRecordIds].sort(),
    actions: ["resume_idempotent_bounded_cleanup"],
  };
  if (input.cleanupState === "completed") return {
    kind: "recordFailureAfterCleanup",
    migrationId: ledger.migrationId,
    actions: ["record_failed_in_separate_transaction", "allow_retry"],
  };
  if (input.preparedReceipt !== null
    && (input.preparedReceipt.migrationId !== ledger.migrationId
      || input.preparedReceipt.destinationFingerprint !== ledger.destinationFingerprint
      || !Array.isArray(input.preparedReceipt.ownedRecordIds)
      || !sameIds(input.preparedReceipt.ownedRecordIds as string[], ledger.ownedRecordIds))) {
    return reject("PREPARED_RECEIPT_BINDING_MISMATCH");
  }
  if (input.verificationOutcome.kind === "not_run") return {
    kind: "resumePreparedVerification",
    migrationId: ledger.migrationId,
    actions: ["resume_fresh_context_verification"],
  };
  if (input.verificationOutcome.kind === "matched") {
    const receipt = input.verificationOutcome.receipt as Value;
    if (receipt.migrationId !== ledger.migrationId || receipt.verifiedFingerprint !== ledger.destinationFingerprint) {
      return reject("VERIFIED_RECEIPT_BINDING_MISMATCH");
    }
    return {
      kind: "completePreparedImport",
      migrationId: ledger.migrationId,
      actions: ["complete_transaction_b"],
    };
  }
  if (input.verificationOutcome.expectedFingerprint !== ledger.destinationFingerprint) {
    return reject("VERIFICATION_EXPECTATION_MISMATCH");
  }
  return {
    kind: "cleanupPreparedImport",
    migrationId: ledger.migrationId,
    ownedRecordIds: [...ledger.ownedRecordIds].sort(),
    actions: ["bounded_cleanup_owned_rows", "record_failed_in_separate_transaction", "allow_retry"],
  };
}
