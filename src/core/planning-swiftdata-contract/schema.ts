function deepFreeze<T>(value: T): Readonly<T> {
  if (value !== null && typeof value === "object" && !Object.isFrozen(value)) {
    for (const child of Object.values(value as Record<string, unknown>)) deepFreeze(child);
    Object.freeze(value);
  }
  return value;
}

export const PLANNING_SWIFTDATA_CONTRACT_SCHEMA = deepFreeze({
  version: "1.0.0",
  supportedSchemaVersions: ["1.0.0"],
  sourceKinds: ["verified_swiftdata", "file_repository", "user_defaults_expedition"],
  eligibleGoalStatuses: ["draft", "analyzing", "ready_for_positioning", "active", "paused"],
  migrationStates: ["started", "completed", "failed", "conflict"],
  bootstrapStates: ["bootstrapping", "swiftdata_ready", "file_repository_fallback", "user_defaults_read_only", "read_only_recovery", "unavailable"],
  recoveryReasons: ["selectionConflict", "integrityConflict", "migrationSourceConflict"],
  errorCategories: ["bootstrapFailure", "migrationFailure", "contractFailure", "persistenceFailure"],
  nonBlockingWarning: "legacyReconciliationWarning",
  blockingConflict: "selectionConflict",
  changedAfterCompletionOutcome: "migrationSourceConflict",
  rowOwnershipField: "migrationId",
  verificationContext: "fresh_context",
  immutableCollisionPolicy: "reject",
  collisionOutcome: "atomic_rollback",
  crashTransitions: [
    { crash: "before_transaction_a", retry: "start_transaction_a" },
    { crash: "after_transaction_a", retry: "resume_fresh_context_verification" },
    { crash: "during_fresh_context_verification", retry: "resume_fresh_context_verification" },
    { crash: "before_transaction_b", retry: "complete_transaction_b" },
    { crash: "after_transaction_b", retry: "observe_completed" },
    { crash: "during_cleanup", retry: "resume_idempotent_bounded_cleanup" },
  ],
  retryRules: {
    changedBeforeCompletion: "discard_prepared_then_retry",
    changedAfterCompletion: "migrationSourceConflict",
    partialPrepared: "cleanup_owned_rows_then_failed_then_retry",
    immutableIdCollision: "atomic_rollback",
    userDefaultsFailure: "read_only_or_unavailable",
  },
});
