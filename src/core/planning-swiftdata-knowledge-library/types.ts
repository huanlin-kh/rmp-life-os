export type PlanningSwiftDataRecordKind =
  | "PlanningGoalRecord"
  | "PlanningRoadmapRecord"
  | "PlanningRoadmapVersionRecord"
  | "PlanningStageRecord"
  | "PlanningQuestRecord"
  | "PlanningMilestoneRecord"
  | "PlanningStepRecord"
  | "PlanningPositioningSessionRecord"
  | "PlanningAIGenerationRecord"
  | "PlanningEventRecord"
  | "PlanningUserCorrectionRecord"
  | "PlanningTodayActionLinkRecord"
  | "PlanningMigrationRecord";

export type PlanningSwiftDataRecordRole = "current" | "history" | "audit" | "cutover";

export type PlanningSwiftDataRecordKnowledge = {
  readonly kind: PlanningSwiftDataRecordKind;
  readonly role: PlanningSwiftDataRecordRole;
  readonly referenceFields: readonly string[];
};

export type PlanningSwiftDataKnowledgeLibrary = {
  readonly version: number;
  readonly records: readonly PlanningSwiftDataRecordKnowledge[];
  readonly sharedMetadata: readonly string[];
  readonly metadataRules: {
    readonly idType: "stable_non_empty_string";
    readonly schemaVersionType: string;
    readonly minimumEntityVersion: number;
  };
  readonly ordering: {
    readonly explicitIntegerOrderKinds: readonly PlanningSwiftDataRecordKind[];
    readonly startsAt: number;
    readonly contiguousWithinParent: boolean;
    readonly physicalQueryOrderIsAuthority: boolean;
  };
  readonly immutableRecordKinds: readonly PlanningSwiftDataRecordKind[];
  readonly immutableCollisionPolicy: "reject_same_id_regardless_of_content";
  readonly singleMainline: {
    readonly source: "expedition";
    readonly maximumNonCompletedGoals: number;
    readonly completedGoalsRemainHistory: boolean;
    readonly autoResumeCompletedGoals: boolean;
  };
  readonly sourceSelection: {
    readonly authorityOrder: readonly string[];
    readonly fileStatusRank: readonly string[];
    readonly excludedAutoResumeStatus: "completed";
    readonly tieResolution: "one_unique_semantic_user_defaults_match";
    readonly semanticMatchFields: readonly string[];
    readonly forbiddenTieBreakers: readonly string[];
    readonly unresolvedTieOutcome: "selectionConflict";
    readonly fileUserDefaultsMismatchOutcome: "legacyReconciliationWarning";
    readonly userDefaultsMayCreateGoalOnlyWithoutEligibleFileGoal: boolean;
    readonly persistSelection: readonly string[];
    readonly eligibleFileCandidateRequirement: string;
    readonly selectionDriftOutcome: string;
    readonly userDefaultsGoalIdPolicy: string;
  };
  readonly identity: {
    readonly preserveExistingStableIds: boolean;
    readonly missingLegacyIdDerivation: readonly string[];
    readonly migrationIdPolicy: string;
    readonly repeatedLaunchPolicy: string;
  };
  readonly fileImportContinuity: {
    readonly preserveAggregateVersion: boolean;
    readonly preserveEventHistory: boolean;
  };
  readonly migration: {
    readonly states: readonly string[];
    readonly transactionA: readonly string[];
    readonly verificationContext: "fresh_context";
    readonly transactionB: readonly string[];
    readonly rowOwnershipField: "migrationId";
    readonly ordinarySavesRequireMatchingCompletedLedgerWhenMigrationExists: boolean;
    readonly uncompletedSourceChangeOutcome: "discard_prepared_then_retry";
    readonly uncompletedSourceChangeRecovery: readonly [
      "discard_prepared_import",
      "record_failed_in_separate_transaction",
      "discard_failed_import",
      "start_fresh_import",
    ];
    readonly completedSourceChangeOutcome: "conflict";
    readonly deleteLegacyData: boolean;
    readonly dualWrite: boolean;
    readonly crashStates: readonly string[];
    readonly preparedMismatchRecovery: readonly string[];
    readonly matchingPreparedImportRecovery: readonly string[];
    readonly cleanupInterruptionRecovery: string;
    readonly failedImportRetry: readonly ["discard_failed_import", "start_fresh_import"];
    readonly transitionPrecedence: readonly [
      "migration_and_selected_goal_binding",
      "candidate_set_drift",
      "status_specific_source_drift",
      "status_specific_destination_binding",
    ];
    readonly failedCleanup: {
      readonly ownedRows: "resume_cleanup_before_destination_binding";
      readonly interrupted: "resume_cleanup_before_destination_binding";
      readonly emptyOwnedRows: "discard_failed_then_start_fresh_without_destination_binding";
      readonly aggregateRecordKindCount: 12;
      readonly actualOwnedRecordMatch: "exact_ids_and_count";
      readonly successTransaction: readonly [
        "delete_exact_owned_aggregate_rows",
        "rewrite_failed_ledger_empty",
      ];
      readonly missingOrMismatchedRowsOutcome: "integrity_mismatch_keep_marker";
    };
    readonly failureAtomicRollback: boolean;
    readonly retainLegacySource: boolean;
    readonly keepPriorSourceReadable: boolean;
    readonly unparseableSourceOutcome: string;
    readonly swiftDataAuthorityRequiresCompleted: boolean;
  };
  readonly fingerprints: {
    readonly algorithm: "sha256";
    readonly canonicalRecordOrdering: boolean;
    readonly required: readonly string[];
    readonly verification: "fresh_context_content_fingerprint_equality";
  };
  readonly forbiddenDependencies: readonly string[];
};

export type PlanningSwiftDataLibraryValidation = {
  readonly ok: boolean;
  readonly errors: readonly string[];
};
