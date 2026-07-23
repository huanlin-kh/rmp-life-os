import type { GoalStatus, PlanningAggregate } from "../planning-contract/types";

export type PlanningLegacySourceKind = "verified_swiftdata" | "file_repository" | "user_defaults_expedition";
export type PlanningMigrationStatus = "started" | "completed" | "failed" | "conflict";
export type PlanningBootstrapStateKind = "bootstrapping" | "swiftdata_ready" | "file_repository_fallback" | "user_defaults_read_only" | "read_only_recovery" | "unavailable";

export interface PlanningSemanticIdentity {
  normalizedGoalText: string;
  goalFingerprint: string;
  architectureAndStageIdentity: string;
}

export interface PlanningSourceDescriptor {
  schemaVersion: "1.0.0";
  sourceKind: PlanningLegacySourceKind;
  sourceId: string;
  sourceFingerprint: string;
  candidateSetFingerprint: string;
  eventHistoryFingerprint: string;
  eventCount: number;
  lastEventAggregateVersion: number | null;
  goalId: string;
  goalStatus: Exclude<GoalStatus, "completed">;
  aggregateVersion: number;
  validity: "valid";
  semanticIdentity: PlanningSemanticIdentity;
}

export type PlanningSourceSelectionResult =
  | { kind: "eligible"; selected: PlanningSourceDescriptor }
  | { kind: "selectionConflict"; blocking: true; candidateSourceIds: string[]; candidateSetFingerprint: string }
  | { kind: "legacyReconciliationWarning"; blocking: false; selected: PlanningSourceDescriptor; legacySourceId: string };

export interface PlanningImportRequest {
  schemaVersion: "1.0.0";
  migrationId: string;
  source: PlanningSourceDescriptor;
  aggregate: PlanningAggregate;
  expectedDestinationFingerprint: string;
  rowOwnershipField: "migrationId";
}

export interface PlanningFailedImportRequest {
  schemaVersion: "1.0.0";
  migrationId: string;
  sourceFingerprint: string;
  destinationFingerprint: string;
  selectedGoalId: string;
  candidateSetFingerprint: string;
  preparedAt: string;
  failure: PlanningRedactedError;
}

export interface PlanningCompletedSourceConflictRequest {
  schemaVersion: "1.0.0";
  migrationId: string;
  observedSourceFingerprint: string;
}

export interface PlanningImportPlan {
  migrationId: string;
  selectedGoalId: string;
  sourceFingerprint: string;
  destinationFingerprint: string;
  candidateSetFingerprint: string;
  preserveAggregateVersion: true;
  preserveEventHistory: true;
  immutableCollisionPolicy: "reject";
  collisionOutcome: "atomic_rollback";
  operations: readonly ["validate", "insert_owned_rows", "write_started_ledger"];
}

export interface PlanningMigrationSourceConflict {
  migrationId: string;
  selectedGoalId: string;
  completedAt: string;
  completedSourceFingerprint: string;
  observedSourceFingerprint: string;
  candidateSetFingerprint: string;
  blocking: true;
  readOnly: true;
  overwriteAllowed: false;
}

export interface PlanningMigrationLedgerBase {
  schemaVersion: "1.0.0";
  migrationId: string;
  sourceFingerprint: string;
  destinationFingerprint: string;
  selectedGoalId: string;
  candidateSetFingerprint: string;
  preparedAt: string;
}

export interface PlanningStartedMigrationLedger extends PlanningMigrationLedgerBase {
  status: "started";
  ownedRecordIds: [string, ...string[]];
  verifiedAt: null;
  completedAt: null;
  failure: null;
  conflict: null;
}

export interface PlanningCompletedMigrationLedger extends PlanningMigrationLedgerBase {
  status: "completed";
  ownedRecordIds: [string, ...string[]];
  verifiedAt: string;
  completedAt: string;
  failure: null;
  conflict: null;
}

export interface PlanningFailedMigrationLedger extends PlanningMigrationLedgerBase {
  status: "failed";
  ownedRecordIds: string[];
  verifiedAt: null;
  completedAt: null;
  failure: PlanningRedactedError;
  conflict: null;
}

export interface PlanningConflictMigrationLedger extends PlanningMigrationLedgerBase {
  status: "conflict";
  ownedRecordIds: [string, ...string[]];
  verifiedAt: string;
  completedAt: string;
  failure: null;
  conflict: PlanningMigrationSourceConflict;
}

export type PlanningMigrationLedger =
  | PlanningStartedMigrationLedger
  | PlanningCompletedMigrationLedger
  | PlanningFailedMigrationLedger
  | PlanningConflictMigrationLedger;

export interface PreparedImportReceipt { kind: "prepared"; migrationId: string; destinationFingerprint: string; ownedRecordIds: string[] }
export interface VerifiedImportReceipt { kind: "verified"; migrationId: string; verifiedFingerprint: string; verificationContext: "fresh_context" }
export interface CompletedImportReceipt { kind: "completed"; migrationId: string; verifiedFingerprint: string; completedFingerprint: string }
export interface DiscardedImportReceipt { kind: "discarded"; migrationId: string; discardedOwnedRecordIds: string[]; retryAllowed: true }

export type PlanningBootstrapState =
  | { kind: "bootstrapping" }
  | { kind: "swiftdata_ready"; migrationId: string; ledgerStatus: "completed" }
  | { kind: "file_repository_fallback"; selectedGoalId: string; retryPending: true }
  | { kind: "user_defaults_read_only"; deterministicGoalId: string }
  | { kind: "read_only_recovery"; reason: "selectionConflict" | "integrityConflict" | "migrationSourceConflict" }
  | { kind: "unavailable"; error: PlanningRedactedError };

export interface PlanningRedactedError {
  category: "bootstrapFailure" | "migrationFailure" | "contractFailure" | "persistenceFailure";
  code: string;
  retryable: boolean;
  messageKey: string;
}

export interface PlanningMigrationImporting {
  importValidatedAggregate(request: PlanningImportRequest): Promise<PreparedImportReceipt>;
  verifyPreparedImport(migrationId: string): Promise<VerifiedImportReceipt>;
  completePreparedImport(migrationId: string): Promise<CompletedImportReceipt>;
  discardPreparedImport(migrationId: string): Promise<DiscardedImportReceipt>;
  currentMigrationLedger(): Promise<PlanningMigrationLedger | null>;
  recordFailedImport(request: PlanningFailedImportRequest): Promise<PlanningFailedMigrationLedger>;
  recordCompletedSourceConflict(request: PlanningCompletedSourceConflictRequest): Promise<PlanningConflictMigrationLedger>;
}
export interface PlanningBootstrapStateProviding { bootstrapState(): Promise<PlanningBootstrapState> }
export type PlanningSwiftDataFixtureExpectation =
  | { valid: true; reasonCode: null }
  | { valid: false; reasonCode: string };
export interface PlanningSwiftDataContractFixture {
  fixtureVersion: "1.0.0";
  caseId: string;
  expected: PlanningSwiftDataFixtureExpectation;
  payload: unknown;
}
export type ContractValidation = { ok: boolean; errors: string[] };
