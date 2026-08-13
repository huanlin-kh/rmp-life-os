import type { PlanningAggregate, GoalStatus } from "../planning-contract";
import type {
  PlanningPersistenceErrorCode,
  PlanningPersistenceWarningCode,
} from "../planning-persistence-knowledge-library";

export interface PlanningPersistenceHead {
  storageFormatVersion: 1;
  goalId: string;
  aggregateVersion: number;
  commitDirectory: string;
  commitHash: string;
}

export interface PlanningPersistenceMetadata {
  storageFormatVersion: 1;
  schemaVersion: string;
  goalId: string;
  aggregateVersion: number;
  parentAggregateVersion: number | null;
  parentCommitHash: string | null;
  aggregateHash: string;
  eventDeltaHash: string;
  eventVersionStart: number;
  eventVersionEnd: number;
  normalizedText: string;
  goalStatus: GoalStatus;
  updatedAt: string;
  committedAt: string;
  commitHash: string;
}

export interface PlanningPersistenceIndexEntry {
  goalId: string;
  aggregateVersion: number;
  commitDirectory: string;
  commitHash: string;
  normalizedText: string;
  goalStatus: GoalStatus;
  updatedAt: string;
}

export interface PlanningPersistenceIndex {
  storageFormatVersion: 1;
  entries: PlanningPersistenceIndexEntry[];
}

export interface PlanningSaveRequest {
  aggregate: PlanningAggregate;
  expectedStoredVersion: number;
  savedAt: string;
}

export interface PlanningPersistenceArtifactIdentifiers {
  commitDirectory: string;
  aggregate: string;
  events: string;
  metadata: string;
  primaryHead: string;
  backupHead: string;
  index: string;
  backupIndex: string;
}

export interface PlanningCommitPlan {
  storageFormatVersion: 1;
  goalId: string;
  targetAggregateVersion: number;
  parentAggregateVersion: number | null;
  parentCommitHash: string | null;
  aggregateHash: string;
  eventDeltaHash: string;
  eventVersionStart: number;
  eventVersionEnd: number;
  metadata: PlanningPersistenceMetadata;
  head: PlanningPersistenceHead;
  artifacts: PlanningPersistenceArtifactIdentifiers;
  indexEntry: PlanningPersistenceIndexEntry;
}

export interface PlanningPersistenceSafeContext {
  goalId?: string;
  artifactId?: string;
  expectedVersion?: number;
  actualVersion?: number;
  recoveredFromVersion?: number;
}

export interface PlanningPersistenceError {
  code: PlanningPersistenceErrorCode;
  context: PlanningPersistenceSafeContext | null;
}

export interface PlanningPersistenceWarning {
  code: PlanningPersistenceWarningCode;
  context: PlanningPersistenceSafeContext | null;
}

export interface PlanningCommitReceipt {
  goalId: string;
  storedVersion: number;
  commitHash: string;
  committedAt: string;
  warnings: PlanningPersistenceWarning[];
}

export interface PlanningLoadResult {
  aggregate: PlanningAggregate;
  source: "primary" | "recovered";
  recoveredFromVersion: number | null;
  warnings: PlanningPersistenceWarning[];
}

export interface PlanningStoredGoalSummary {
  goalId: string;
  aggregateVersion: number;
  normalizedText: string;
  goalStatus: GoalStatus;
  updatedAt: string;
}

export interface PlanningRecoveryResult {
  goalId: string;
  restoredVersion: number;
  quarantinedArtifactIds: string[];
  indexRebuilt: boolean;
  warnings: PlanningPersistenceWarning[];
}

export type PlanningPersistenceFixtureScenario =
  | "first_commit" | "sequential_commit" | "two_goal_sorted_index"
  | "recovered_load" | "version_conflict_error" | "unsafe_path"
  | "goal_mismatch" | "version_gap" | "malformed_hash" | "event_gap"
  | "unsupported_format" | "absolute_public_path" | "duplicate_index_goal"
  | "unsorted_index" | "silent_reset_recovery";

export interface PlanningPersistenceFixture {
  fixtureVersion: 1;
  caseId: string;
  scenario: PlanningPersistenceFixtureScenario;
  expected: { valid: boolean; code?: PlanningPersistenceErrorCode };
  documents: {
    head?: PlanningPersistenceHead;
    metadata?: PlanningPersistenceMetadata;
    index?: PlanningPersistenceIndex;
    saveRequest?: PlanningSaveRequest;
    commitPlan?: PlanningCommitPlan;
    receipt?: PlanningCommitReceipt;
    loadResult?: PlanningLoadResult;
    recoveryResult?: PlanningRecoveryResult;
    error?: PlanningPersistenceError;
  };
  evidence: {
    storedVersion: number | null;
    eventVersions: number[];
    recoverySelectedVersion: number | null;
    createdEmptyReplacement: boolean;
  };
}

export interface PlanningPersistenceFixtureValidationResult {
  ok: boolean;
  codes: PlanningPersistenceErrorCode[];
}
