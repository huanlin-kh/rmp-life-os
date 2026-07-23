import type {
  PlanningSwiftDataKnowledgeLibrary,
  PlanningSwiftDataRecordKind,
  PlanningSwiftDataRecordKnowledge,
} from "./types";

function deepFreeze<T>(value: T): Readonly<T> {
  if (value !== null && typeof value === "object" && !Object.isFrozen(value)) {
    for (const child of Object.values(value as Record<string, unknown>)) deepFreeze(child);
    Object.freeze(value);
  }
  return value;
}

export const PLANNING_SWIFTDATA_RECORD_KINDS = deepFreeze([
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
] as const satisfies readonly PlanningSwiftDataRecordKind[]);

const records: readonly PlanningSwiftDataRecordKnowledge[] = [
  { kind: "PlanningGoalRecord", role: "current", referenceFields: ["activeRoadmapVersionId"] },
  { kind: "PlanningRoadmapRecord", role: "current", referenceFields: ["goalId", "versionId", "tracks[].stageIds", "loop.fromStageId", "loop.toStageId", "activeStageId"] },
  { kind: "PlanningRoadmapVersionRecord", role: "history", referenceFields: ["goalId", "roadmapId", "parentVersionId"] },
  { kind: "PlanningStageRecord", role: "current", referenceFields: ["roadmapId", "dependencyIds", "parallelStageIds"] },
  { kind: "PlanningQuestRecord", role: "current", referenceFields: ["goalId", "roadmapVersionId", "stageId", "generationId"] },
  { kind: "PlanningMilestoneRecord", role: "current", referenceFields: ["questId", "dependencyIds", "generationId"] },
  { kind: "PlanningStepRecord", role: "current", referenceFields: ["milestoneId", "generationId"] },
  { kind: "PlanningPositioningSessionRecord", role: "current", referenceFields: ["goalId", "roadmapVersionId", "primarySelectionStageId", "answers[].questionId", "answers[].optionId", "completedStageIds", "currentStageId", "upcomingStageIds"] },
  { kind: "PlanningAIGenerationRecord", role: "audit", referenceFields: ["goalId", "targetId"] },
  { kind: "PlanningEventRecord", role: "history", referenceFields: ["aggregateId", "commandId", "entityId"] },
  { kind: "PlanningUserCorrectionRecord", role: "history", referenceFields: ["goalId", "targetId", "resultingVersionId"] },
  { kind: "PlanningTodayActionLinkRecord", role: "current", referenceFields: ["stepId", "taskItemId"] },
  { kind: "PlanningMigrationRecord", role: "cutover", referenceFields: ["selectedGoalId"] },
];

export const PLANNING_SWIFTDATA_KNOWLEDGE = deepFreeze({
  version: 1,
  records,
  sharedMetadata: ["id", "schemaVersion", "entityVersion", "createdAt", "updatedAt"],
  metadataRules: {
    idType: "stable_non_empty_string",
    schemaVersionType: "non_empty_string",
    minimumEntityVersion: 1,
  },
  ordering: {
    explicitIntegerOrderKinds: ["PlanningStageRecord", "PlanningMilestoneRecord", "PlanningStepRecord"],
    startsAt: 1,
    contiguousWithinParent: true,
    physicalQueryOrderIsAuthority: false,
  },
  immutableRecordKinds: ["PlanningRoadmapVersionRecord", "PlanningEventRecord"],
  immutableCollisionPolicy: "reject_same_id_regardless_of_content",
  singleMainline: {
    source: "expedition",
    maximumNonCompletedGoals: 1,
    completedGoalsRemainHistory: true,
    autoResumeCompletedGoals: false,
  },
  sourceSelection: {
    authorityOrder: ["verified_swiftdata", "file_repository", "user_defaults_expedition"],
    fileStatusRank: ["active", "ready_for_positioning", "analyzing", "draft", "paused"],
    excludedAutoResumeStatus: "completed",
    tieResolution: "one_unique_semantic_user_defaults_match",
    semanticMatchFields: ["normalizedGoalText", "goalFingerprint", "architectureAndStageIdentity"],
    forbiddenTieBreakers: ["timestamp", "array_order"],
    unresolvedTieOutcome: "selectionConflict",
    fileUserDefaultsMismatchOutcome: "legacyReconciliationWarning",
    userDefaultsMayCreateGoalOnlyWithoutEligibleFileGoal: true,
    persistSelection: ["selectedGoalId", "candidateSetFingerprint"],
    eligibleFileCandidateRequirement: "valid_aggregate",
    selectionDriftOutcome: "selectionConflict",
    userDefaultsGoalIdPolicy: "deterministic_from_legacy_identity",
  },
  identity: {
    preserveExistingStableIds: true,
    missingLegacyIdDerivation: ["legacyAggregateIdentity", "semanticPosition"],
    migrationIdPolicy: "stable",
    repeatedLaunchPolicy: "idempotent",
  },
  fileImportContinuity: {
    preserveAggregateVersion: true,
    preserveEventHistory: true,
  },
  migration: {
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
    crashStates: [
      "before_transaction_a",
      "after_transaction_a",
      "during_fresh_context_verification",
      "before_transaction_b",
      "after_transaction_b",
      "during_cleanup",
    ],
    preparedMismatchRecovery: [
      "bounded_cleanup_owned_rows",
      "record_failed_in_separate_transaction",
      "allow_retry",
    ],
    matchingPreparedImportRecovery: [
      "resume_fresh_context_verification",
      "complete_transaction_b",
    ],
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
  },
  fingerprints: {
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
  },
  forbiddenDependencies: [
    "Repository",
    "SwiftData",
    "FileManager",
    "UserDefaults",
    "UI",
    "AI_provider",
    "network",
    "state_saving",
    "remote_sync",
  ],
} as const satisfies PlanningSwiftDataKnowledgeLibrary) as PlanningSwiftDataKnowledgeLibrary;
