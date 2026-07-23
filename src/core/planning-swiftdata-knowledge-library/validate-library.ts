import { PLANNING_SWIFTDATA_KNOWLEDGE } from "./library";
import type {
  PlanningSwiftDataKnowledgeLibrary,
  PlanningSwiftDataLibraryValidation,
} from "./types";

const canonicalRecordKinds = [
  "PlanningGoalRecord", "PlanningRoadmapRecord", "PlanningRoadmapVersionRecord",
  "PlanningStageRecord", "PlanningQuestRecord", "PlanningMilestoneRecord",
  "PlanningStepRecord", "PlanningPositioningSessionRecord", "PlanningAIGenerationRecord",
  "PlanningEventRecord", "PlanningUserCorrectionRecord", "PlanningTodayActionLinkRecord",
  "PlanningMigrationRecord",
];
const canonicalRecords = [
  ["PlanningGoalRecord", "current", ["activeRoadmapVersionId"]],
  ["PlanningRoadmapRecord", "current", ["goalId", "versionId", "tracks[].stageIds", "loop.fromStageId", "loop.toStageId", "activeStageId"]],
  ["PlanningRoadmapVersionRecord", "history", ["goalId", "roadmapId", "parentVersionId"]],
  ["PlanningStageRecord", "current", ["roadmapId", "dependencyIds", "parallelStageIds"]],
  ["PlanningQuestRecord", "current", ["goalId", "roadmapVersionId", "stageId", "generationId"]],
  ["PlanningMilestoneRecord", "current", ["questId", "dependencyIds", "generationId"]],
  ["PlanningStepRecord", "current", ["milestoneId", "generationId"]],
  ["PlanningPositioningSessionRecord", "current", ["goalId", "roadmapVersionId", "primarySelectionStageId", "answers[].questionId", "answers[].optionId", "completedStageIds", "currentStageId", "upcomingStageIds"]],
  ["PlanningAIGenerationRecord", "audit", ["goalId", "targetId"]],
  ["PlanningEventRecord", "history", ["aggregateId", "commandId", "entityId"]],
  ["PlanningUserCorrectionRecord", "history", ["goalId", "targetId", "resultingVersionId"]],
  ["PlanningTodayActionLinkRecord", "current", ["stepId", "taskItemId"]],
  ["PlanningMigrationRecord", "cutover", ["selectedGoalId"]],
];
const canonicalMetadata = ["id", "schemaVersion", "entityVersion", "createdAt", "updatedAt"];
const canonicalOrderedKinds = ["PlanningStageRecord", "PlanningMilestoneRecord", "PlanningStepRecord"];
const canonicalImmutableKinds = ["PlanningRoadmapVersionRecord", "PlanningEventRecord"];
const canonicalAuthorityOrder = ["verified_swiftdata", "file_repository", "user_defaults_expedition"];
const canonicalFileRank = ["active", "ready_for_positioning", "analyzing", "draft", "paused"];
const canonicalCrashStates = [
  "before_transaction_a", "after_transaction_a", "during_fresh_context_verification",
  "before_transaction_b", "after_transaction_b", "during_cleanup",
];
const canonicalFingerprints = [
  "sourceFingerprint", "destinationFingerprint", "contentFingerprint",
  "goalFingerprint", "candidateSetFingerprint", "requestFingerprint",
];
const canonicalPurityRules = {
  forbiddenDependencies: [
    "Repository", "SwiftData", "FileManager", "UserDefaults", "UI", "AI_provider",
    "network", "state_saving", "remote_sync",
  ],
};

function same(actual: readonly unknown[], expected: readonly unknown[]): boolean {
  return JSON.stringify(actual) === JSON.stringify(expected);
}

function duplicates(values: readonly string[]): string[] {
  return values.filter((value, index) => values.indexOf(value) !== index);
}

export function validatePlanningSwiftDataKnowledgeLibrary(
  library: PlanningSwiftDataKnowledgeLibrary = PLANNING_SWIFTDATA_KNOWLEDGE,
): PlanningSwiftDataLibraryValidation {
  const errors: string[] = [];

  if (library.version !== 1) errors.push("version must be 1");
  if (!same(library.records.map((record) => record.kind), canonicalRecordKinds)) {
    errors.push("records must define the 13 canonical record kinds in order");
  }
  if (!same(
    library.records.map((record) => [record.kind, record.role, record.referenceFields]),
    canonicalRecords,
  )) {
    errors.push("records must define canonical roles and ID references");
  }
  if (!same(library.sharedMetadata, canonicalMetadata)) {
    errors.push("sharedMetadata must define stable ID, schema/entity versions, and timestamps");
  }
  if (library.metadataRules.idType !== "stable_non_empty_string"
    || library.metadataRules.schemaVersionType !== "non_empty_string"
    || library.metadataRules.minimumEntityVersion !== 1) {
    errors.push("metadataRules must require stable IDs, non-empty string schema versions, and positive entity versions");
  }

  for (const record of library.records) {
    for (const duplicate of duplicates(record.referenceFields)) {
      errors.push(`${record.kind}.referenceFields contains duplicate value: ${duplicate}`);
    }
    if (record.referenceFields.some((field) => /title|name/i.test(field))) {
      errors.push(`${record.kind}.referenceFields must use IDs, never display titles`);
    }
  }

  if (!same(library.ordering.explicitIntegerOrderKinds, canonicalOrderedKinds)
    || library.ordering.startsAt !== 1
    || library.ordering.contiguousWithinParent !== true
    || library.ordering.physicalQueryOrderIsAuthority !== false) {
    errors.push("ordering must be explicit, one-based, contiguous, and independent of retrieval order");
  }
  if (!same(library.immutableRecordKinds, canonicalImmutableKinds)
    || library.immutableCollisionPolicy !== "reject_same_id_regardless_of_content") {
    errors.push("immutable history must reject every repeated RoadmapVersion or Event ID");
  }
  if (library.singleMainline.source !== "expedition"
    || library.singleMainline.maximumNonCompletedGoals !== 1
    || !library.singleMainline.completedGoalsRemainHistory
    || library.singleMainline.autoResumeCompletedGoals) {
    errors.push("singleMainline must allow at most one non-completed expedition Goal");
  }
  if (!same(library.sourceSelection.authorityOrder, canonicalAuthorityOrder)
    || !same(library.sourceSelection.fileStatusRank, canonicalFileRank)
    || library.sourceSelection.excludedAutoResumeStatus !== "completed") {
    errors.push("sourceSelection must preserve canonical authority and File status order");
  }
  if (!same(library.sourceSelection.forbiddenTieBreakers, ["timestamp", "array_order"])) {
    errors.push("sourceSelection must forbid timestamp and array_order tie breakers");
  }
  if (!same(library.sourceSelection.semanticMatchFields, [
    "normalizedGoalText", "goalFingerprint", "architectureAndStageIdentity",
  ])) {
    errors.push("sourceSelection must use all three canonical semantic identity fields");
  }
  if (library.sourceSelection.tieResolution !== "one_unique_semantic_user_defaults_match"
    || library.sourceSelection.unresolvedTieOutcome !== "selectionConflict"
    || library.sourceSelection.fileUserDefaultsMismatchOutcome !== "legacyReconciliationWarning"
    || !library.sourceSelection.userDefaultsMayCreateGoalOnlyWithoutEligibleFileGoal
    || !same(library.sourceSelection.persistSelection, ["selectedGoalId", "candidateSetFingerprint"])) {
    errors.push("sourceSelection must distinguish blocking selection conflict from reconciliation warning");
  }
  if (library.sourceSelection.eligibleFileCandidateRequirement !== "valid_aggregate"
    || library.sourceSelection.selectionDriftOutcome !== "selectionConflict"
    || library.sourceSelection.userDefaultsGoalIdPolicy !== "deterministic_from_legacy_identity") {
    errors.push("sourceSelection must require valid File aggregates and fail closed on drift");
  }
  if (!library.identity.preserveExistingStableIds
    || !same(library.identity.missingLegacyIdDerivation, ["legacyAggregateIdentity", "semanticPosition"])
    || library.identity.migrationIdPolicy !== "stable"
    || library.identity.repeatedLaunchPolicy !== "idempotent") {
    errors.push("identity rules must preserve or deterministically derive stable IDs and remain idempotent");
  }
  if (!library.fileImportContinuity.preserveAggregateVersion
    || !library.fileImportContinuity.preserveEventHistory) {
    errors.push("File import must preserve aggregateVersion and Event history continuity");
  }
  if (!same(library.migration.states, ["started", "completed", "failed", "conflict"])
    || library.migration.verificationContext !== "fresh_context"
    || library.migration.rowOwnershipField !== "migrationId"
    || !library.migration.ordinarySavesRequireMatchingCompletedLedgerWhenMigrationExists
    || library.migration.uncompletedSourceChangeOutcome !== "discard_prepared_then_retry"
    || !same(library.migration.uncompletedSourceChangeRecovery, [
      "discard_prepared_import", "record_failed_in_separate_transaction",
      "discard_failed_import", "start_fresh_import",
    ])
    || library.migration.completedSourceChangeOutcome !== "conflict") {
    errors.push("migration must require owned rows, fresh verification, and completed cutover");
  }
  if (!same(library.migration.transactionA, [
    "validate_full_sequence", "reject_immutable_collisions", "insert_owned_rows", "write_started_ledger",
  ]) || !same(library.migration.transactionB, ["mark_ledger_completed_only"])) {
    errors.push("migration must preserve the exact two-phase transaction boundaries");
  }
  if (!same(library.migration.crashStates, canonicalCrashStates)
    || !same(library.migration.preparedMismatchRecovery, [
      "bounded_cleanup_owned_rows", "record_failed_in_separate_transaction", "allow_retry",
    ])) {
    errors.push("migration must define every crash checkpoint and prepared-import retry recovery");
  }
  if (!same(library.migration.matchingPreparedImportRecovery, [
    "resume_fresh_context_verification", "complete_transaction_b",
  ]) || library.migration.cleanupInterruptionRecovery !== "resume_idempotent_bounded_cleanup"
    || !same(library.migration.failedImportRetry, [
      "discard_failed_import", "start_fresh_import",
    ])) {
    errors.push("migration recovery must resume verification and cleanup idempotently");
  }
  if (!same(library.migration.transitionPrecedence, [
    "migration_and_selected_goal_binding", "candidate_set_drift",
    "status_specific_source_drift", "status_specific_destination_binding",
  ])
    || library.migration.failedCleanup.ownedRows
      !== "resume_cleanup_before_destination_binding"
    || library.migration.failedCleanup.interrupted
      !== "resume_cleanup_before_destination_binding"
    || library.migration.failedCleanup.emptyOwnedRows
      !== "discard_failed_then_start_fresh_without_destination_binding") {
    errors.push(
      "migration transition precedence must fail closed without masking source drift or cleanup recovery",
    );
  }
  if (library.migration.failedCleanup.aggregateRecordKindCount !== 12
    || library.migration.failedCleanup.actualOwnedRecordMatch !== "exact_ids_and_count"
    || !same(library.migration.failedCleanup.successTransaction, [
      "delete_exact_owned_aggregate_rows", "rewrite_failed_ledger_empty",
    ])
    || library.migration.failedCleanup.missingOrMismatchedRowsOutcome
      !== "integrity_mismatch_keep_marker") {
    errors.push(
      "migration failed cleanup must match exact owned rows and atomically retain its ledger marker",
    );
  }
  if (!library.migration.failureAtomicRollback
    || !library.migration.retainLegacySource
    || !library.migration.keepPriorSourceReadable
    || library.migration.unparseableSourceOutcome !== "structured_failure_never_discard"
    || !library.migration.swiftDataAuthorityRequiresCompleted) {
    errors.push("migration failure must roll back atomically, retain readable legacy data, and never claim authority early");
  }
  if (library.migration.deleteLegacyData || library.migration.dualWrite) {
    errors.push("migration must retain legacy data and forbid dual-write");
  }
  if (library.fingerprints.algorithm !== "sha256"
    || !library.fingerprints.canonicalRecordOrdering
    || !same(library.fingerprints.required, canonicalFingerprints)
    || library.fingerprints.verification !== "fresh_context_content_fingerprint_equality") {
    errors.push("fingerprints must use canonical SHA-256 and fresh-context content equality");
  }
  if (!same(library.forbiddenDependencies, canonicalPurityRules.forbiddenDependencies)) {
    errors.push("forbiddenDependencies must keep the Knowledge Library pure");
  }

  return { ok: errors.length === 0, errors };
}
