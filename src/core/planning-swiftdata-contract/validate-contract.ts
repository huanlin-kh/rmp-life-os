import { validatePlanningAggregate } from "../planning-contract";
import { PLANNING_STATUS_VALUES } from "../planning-knowledge-library";
import { PLANNING_SWIFTDATA_CONTRACT_SCHEMA as SCHEMA } from "./schema";
import type { PlanningAggregate } from "../planning-contract/types";
import type { ContractValidation } from "./types";

type Value = Record<string, unknown>;
const SHA = /^[a-f0-9]{64}$/;
const ISO = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$/;
const obj = (value: unknown): value is Value => value !== null && typeof value === "object" && !Array.isArray(value);
const nonblank = (value: unknown): value is string => typeof value === "string" && value.trim() === value && value.length > 0;
const fingerprint = (value: unknown): value is string => typeof value === "string" && SHA.test(value);
const timestamp = (value: unknown): value is string => {
  if (typeof value !== "string" || !ISO.test(value)) return false;
  const date = new Date(value);
  return !Number.isNaN(date.getTime()) && date.toISOString() === value;
};
const finish = (errors: string[]): ContractValidation => ({ ok: errors.length === 0, errors: [...new Set(errors)] });
const exact = (value: Value, keys: readonly string[], errors: string[]): void => {
  const allowed = new Set(keys);
  if (Object.keys(value).some((key) => !allowed.has(key)) || keys.some((key) => !(key in value))) errors.push("UNKNOWN_KEYS");
};
const ids = (value: unknown, allowEmpty = false): ContractValidation => {
  if (!Array.isArray(value) || (!allowEmpty && value.length === 0)) return finish(["INVALID_ID_ARRAY"]);
  if (value.some((item) => !nonblank(item))) return finish(["INVALID_ID"]);
  if (new Set(value).size !== value.length) return finish(["DUPLICATE_IDS"]);
  return finish([]);
};
const version = (value: unknown, errors: string[]): void => {
  if (!(SCHEMA.supportedSchemaVersions as readonly unknown[]).includes(value)) errors.push("UNSUPPORTED_SCHEMA_VERSION");
};

export function deriveArchitectureAndStageIdentity(aggregate: PlanningAggregate): string {
  const activeVersionId = aggregate.goal.activeRoadmapVersionId;
  const activeRoadmap = activeVersionId === null
    ? undefined
    : aggregate.roadmaps.find((roadmap) => roadmap.versionId === activeVersionId);
  if (!activeRoadmap) return JSON.stringify({ pathType: null, stages: [], currentStageOrder: null });
  const stages = aggregate.stages
    .filter((stage) => stage.roadmapId === activeRoadmap.id)
    .sort((left, right) => left.order - right.order)
    .map((stage) => ({
      order: stage.order,
      title: stage.title,
      stateBefore: stage.stateBefore,
      stateAfter: stage.stateAfter,
      status: stage.status,
    }));
  const currentStageOrder = activeRoadmap.activeStageId === null
    ? null
    : aggregate.stages.find((stage) => stage.id === activeRoadmap.activeStageId)?.order ?? null;
  return JSON.stringify({ pathType: activeRoadmap.pathType, stages, currentStageOrder });
}

export function validateSourceDescriptor(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  exact(value, ["schemaVersion", "sourceKind", "sourceId", "sourceFingerprint", "candidateSetFingerprint", "eventHistoryFingerprint", "eventCount", "lastEventAggregateVersion", "goalId", "goalStatus", "aggregateVersion", "validity", "semanticIdentity"], errors);
  version(value.schemaVersion, errors);
  if (!(SCHEMA.sourceKinds as readonly unknown[]).includes(value.sourceKind)) errors.push("INVALID_SOURCE_KIND");
  if (!nonblank(value.sourceId) || !nonblank(value.goalId)) errors.push("INVALID_ID");
  if (![value.sourceFingerprint, value.candidateSetFingerprint, value.eventHistoryFingerprint].every(fingerprint)) errors.push("INVALID_FINGERPRINT");
  const eventCount = Number(value.eventCount);
  const lastEventAggregateVersion = value.lastEventAggregateVersion;
  if (!Number.isInteger(value.eventCount) || eventCount < 0
    || eventCount === 0 && lastEventAggregateVersion !== null
    || eventCount > 0 && (!Number.isInteger(lastEventAggregateVersion) || Number(lastEventAggregateVersion) < 1)
    || Number.isInteger(lastEventAggregateVersion) && Number(lastEventAggregateVersion) > Number(value.aggregateVersion)) {
    errors.push("INVALID_EVENT_CONTINUITY");
  }
  if (!Number.isInteger(value.aggregateVersion) || Number(value.aggregateVersion) < 1) errors.push("INVALID_AGGREGATE_VERSION");
  if (value.validity !== "valid") errors.push("SOURCE_NOT_VALIDATED");
  if (!(PLANNING_STATUS_VALUES.goal as readonly unknown[]).includes(value.goalStatus)) errors.push("INVALID_GOAL_STATUS");
  else if (!(SCHEMA.eligibleGoalStatuses as readonly unknown[]).includes(value.goalStatus)) errors.push("SOURCE_INELIGIBLE");
  if (!obj(value.semanticIdentity)) errors.push("INVALID_SEMANTIC_IDENTITY");
  else {
    exact(value.semanticIdentity, ["normalizedGoalText", "goalFingerprint", "architectureAndStageIdentity"], errors);
    if (!nonblank(value.semanticIdentity.normalizedGoalText) || !nonblank(value.semanticIdentity.architectureAndStageIdentity)
      || !fingerprint(value.semanticIdentity.goalFingerprint)) errors.push("INVALID_SEMANTIC_IDENTITY");
  }
  return finish(errors);
}

export function validateImportRequest(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  exact(value, ["schemaVersion", "migrationId", "source", "aggregate", "expectedDestinationFingerprint", "rowOwnershipField"], errors);
  version(value.schemaVersion, errors);
  if (!nonblank(value.migrationId)) errors.push("INVALID_ID");
  errors.push(...validateSourceDescriptor(value.source).errors);
  if (!fingerprint(value.expectedDestinationFingerprint)) errors.push("INVALID_FINGERPRINT");
  if (value.rowOwnershipField !== "migrationId") errors.push("MIGRATION_OWNERSHIP_REQUIRED");
  const aggregate = value.aggregate;
  const aggregateIsValid = obj(aggregate) && validatePlanningAggregate(aggregate).ok;
  if (!aggregateIsValid) errors.push("CBP1_AGGREGATE_INVALID");
  if (obj(aggregate) && obj(aggregate.goal) && obj(value.source)) {
    if (value.source.goalId !== aggregate.id || aggregate.goal.id !== aggregate.id) errors.push("AGGREGATE_ID_MISMATCH");
    if (value.source.aggregateVersion !== aggregate.aggregateVersion) errors.push("AGGREGATE_VERSION_MISMATCH");
    if (value.source.goalStatus !== aggregate.goal.status) errors.push("GOAL_STATUS_MISMATCH");
    if (obj(value.source.semanticIdentity)) {
      if (value.source.semanticIdentity.normalizedGoalText !== aggregate.goal.normalizedText) {
        errors.push("NORMALIZED_GOAL_TEXT_MISMATCH");
      }
      if (aggregateIsValid && value.source.semanticIdentity.architectureAndStageIdentity
        !== deriveArchitectureAndStageIdentity(aggregate as unknown as PlanningAggregate)) {
        errors.push("ARCHITECTURE_STAGE_IDENTITY_MISMATCH");
      }
    }
    if (Array.isArray(aggregate.events)) {
      const last = aggregate.events.at(-1);
      const lastVersion = obj(last) && Number.isInteger(last.aggregateVersion) ? last.aggregateVersion : null;
      if (value.source.eventCount !== aggregate.events.length || value.source.lastEventAggregateVersion !== lastVersion) errors.push("EVENT_CONTINUITY_MISMATCH");
    }
  }
  return finish(errors);
}

export function validateFailedImportRequest(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  exact(value, ["schemaVersion", "migrationId", "sourceFingerprint", "destinationFingerprint", "selectedGoalId", "candidateSetFingerprint", "preparedAt", "failure"], errors);
  errors.push(...validateMigrationLedger({
    schemaVersion: value.schemaVersion,
    migrationId: value.migrationId,
    status: "failed",
    sourceFingerprint: value.sourceFingerprint,
    destinationFingerprint: value.destinationFingerprint,
    selectedGoalId: value.selectedGoalId,
    candidateSetFingerprint: value.candidateSetFingerprint,
    ownedRecordIds: [],
    preparedAt: value.preparedAt,
    verifiedAt: null,
    completedAt: null,
    failure: value.failure,
    conflict: null,
  }).errors);
  return finish(errors);
}

export function validateCompletedSourceConflictRequest(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  exact(value, ["schemaVersion", "migrationId", "observedSourceFingerprint"], errors);
  version(value.schemaVersion, errors);
  if (!nonblank(value.migrationId)) errors.push("INVALID_ID");
  if (!fingerprint(value.observedSourceFingerprint)) errors.push("INVALID_FINGERPRINT");
  return finish(errors);
}

export function validateSelectionResult(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  if (value.kind === "eligible") {
    exact(value, ["kind", "selected"], errors);
    errors.push(...validateSourceDescriptor(value.selected).errors);
  } else if (value.kind === "selectionConflict") {
    exact(value, ["kind", "blocking", "candidateSourceIds", "candidateSetFingerprint"], errors);
    if (value.blocking !== true) errors.push("CONFLICT_MUST_BLOCK");
    const checked = ids(value.candidateSourceIds);
    errors.push(...checked.errors);
    if (Array.isArray(value.candidateSourceIds) && value.candidateSourceIds.length < 2) errors.push("SELECTION_TIE_REQUIRED");
    if (!fingerprint(value.candidateSetFingerprint)) errors.push("INVALID_FINGERPRINT");
  } else if (value.kind === "legacyReconciliationWarning") {
    exact(value, ["kind", "blocking", "selected", "legacySourceId"], errors);
    if (value.blocking !== false) errors.push("WARNING_MUST_NOT_BLOCK");
    errors.push(...validateSourceDescriptor(value.selected).errors);
    if (!nonblank(value.legacySourceId)) errors.push("INVALID_ID");
    if (obj(value.selected) && value.selected.sourceId === value.legacySourceId) errors.push("SOURCES_MUST_DIFFER");
  } else errors.push("INVALID_SELECTION_KIND");
  return finish(errors);
}

export function validateImportPlan(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  exact(value, ["migrationId", "selectedGoalId", "sourceFingerprint", "destinationFingerprint", "candidateSetFingerprint", "preserveAggregateVersion", "preserveEventHistory", "immutableCollisionPolicy", "collisionOutcome", "operations"], errors);
  if (!nonblank(value.migrationId) || !nonblank(value.selectedGoalId)) errors.push("INVALID_ID");
  if (![value.sourceFingerprint, value.destinationFingerprint, value.candidateSetFingerprint].every(fingerprint)) errors.push("INVALID_FINGERPRINT");
  if (value.preserveAggregateVersion !== true || value.preserveEventHistory !== true) errors.push("CONTINUITY_REQUIRED");
  if (value.immutableCollisionPolicy !== "reject" || value.collisionOutcome !== "atomic_rollback") errors.push("IMMUTABLE_COLLISION_POLICY");
  if (JSON.stringify(value.operations) !== JSON.stringify(["validate", "insert_owned_rows", "write_started_ledger"])) errors.push("INVALID_IMPORT_OPERATIONS");
  return finish(errors);
}

export function validateMigrationSourceConflict(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  exact(value, ["migrationId", "selectedGoalId", "completedAt", "completedSourceFingerprint", "observedSourceFingerprint", "candidateSetFingerprint", "blocking", "readOnly", "overwriteAllowed"], errors);
  if (!nonblank(value.migrationId) || !nonblank(value.selectedGoalId)) errors.push("INVALID_ID");
  if (!timestamp(value.completedAt)) errors.push("INVALID_TIMESTAMP");
  if (![value.completedSourceFingerprint, value.observedSourceFingerprint, value.candidateSetFingerprint].every(fingerprint)) errors.push("INVALID_FINGERPRINT");
  if (value.completedSourceFingerprint === value.observedSourceFingerprint) errors.push("SOURCE_NOT_CHANGED");
  if (value.blocking !== true || value.readOnly !== true || value.overwriteAllowed !== false) errors.push("SOURCE_CONFLICT_MUST_BLOCK_READ_ONLY");
  return finish(errors);
}

export function validateRedactedError(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  exact(value, ["category", "code", "retryable", "messageKey"], errors);
  if (!(SCHEMA.errorCategories as readonly unknown[]).includes(value.category)) errors.push("INVALID_ERROR_CATEGORY");
  if (!nonblank(value.code) || !nonblank(value.messageKey) || typeof value.retryable !== "boolean") errors.push("INVALID_REDACTED_ERROR");
  return finish(errors);
}

export function validateMigrationLedger(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  exact(value, ["schemaVersion", "migrationId", "status", "sourceFingerprint", "destinationFingerprint", "selectedGoalId", "candidateSetFingerprint", "ownedRecordIds", "preparedAt", "verifiedAt", "completedAt", "failure", "conflict"], errors);
  version(value.schemaVersion, errors);
  if (!nonblank(value.migrationId) || !nonblank(value.selectedGoalId)) errors.push("INVALID_ID");
  if (!(SCHEMA.migrationStates as readonly unknown[]).includes(value.status)) errors.push("INVALID_LEDGER_STATUS");
  if (![value.sourceFingerprint, value.destinationFingerprint, value.candidateSetFingerprint].every(fingerprint)) errors.push("INVALID_FINGERPRINT");
  if (!timestamp(value.preparedAt)) errors.push("INVALID_TIMESTAMP");
  const owned = ids(value.ownedRecordIds, value.status === "failed");
  errors.push(...owned.errors);
  if (value.status === "started") {
    if (value.verifiedAt !== null || value.completedAt !== null || value.failure !== null || value.conflict !== null) errors.push("INVALID_STARTED_FIELDS");
  } else if (value.status === "completed") {
    if (!timestamp(value.verifiedAt) || !timestamp(value.completedAt)) errors.push("INVALID_TIMESTAMP");
    else if (!(String(value.preparedAt) <= value.verifiedAt && value.verifiedAt <= value.completedAt)) errors.push("INVALID_TIMESTAMP_ORDER");
    if (value.failure !== null || value.conflict !== null) errors.push("INVALID_COMPLETED_FIELDS");
  } else if (value.status === "failed") {
    if (value.verifiedAt !== null || value.completedAt !== null || value.conflict !== null) errors.push("INVALID_FAILED_FIELDS");
    const failure = validateRedactedError(value.failure);
    if (!failure.ok) errors.push("INVALID_FAILURE", ...failure.errors);
  } else if (value.status === "conflict") {
    if (!timestamp(value.verifiedAt) || !timestamp(value.completedAt)) errors.push("INVALID_TIMESTAMP");
    else if (!(String(value.preparedAt) <= value.verifiedAt && value.verifiedAt <= value.completedAt)) errors.push("INVALID_TIMESTAMP_ORDER");
    if (value.failure !== null) errors.push("INVALID_CONFLICT_FIELDS");
    const conflict = validateMigrationSourceConflict(value.conflict);
    if (!conflict.ok) errors.push("INVALID_SOURCE_CONFLICT", ...conflict.errors);
    if (obj(value.conflict) && (value.conflict.migrationId !== value.migrationId
      || value.conflict.selectedGoalId !== value.selectedGoalId
      || value.conflict.completedAt !== value.completedAt
      || value.conflict.completedSourceFingerprint !== value.sourceFingerprint
      || value.conflict.candidateSetFingerprint !== value.candidateSetFingerprint)) errors.push("CONFLICT_LEDGER_MISMATCH");
  }
  return finish(errors);
}

export function validateBootstrapState(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  if (value.kind === "bootstrapping") exact(value, ["kind"], errors);
  else if (value.kind === "swiftdata_ready") {
    exact(value, ["kind", "migrationId", "ledgerStatus"], errors);
    if (!nonblank(value.migrationId)) errors.push("INVALID_ID");
    if (value.ledgerStatus !== "completed") errors.push("READY_REQUIRES_COMPLETED");
  } else if (value.kind === "file_repository_fallback") {
    exact(value, ["kind", "selectedGoalId", "retryPending"], errors);
    if (!nonblank(value.selectedGoalId)) errors.push("INVALID_ID");
    if (value.retryPending !== true) errors.push("RETRY_PENDING_REQUIRED");
  } else if (value.kind === "user_defaults_read_only") {
    exact(value, ["kind", "deterministicGoalId"], errors);
    if (!nonblank(value.deterministicGoalId)) errors.push("INVALID_ID");
  } else if (value.kind === "read_only_recovery") {
    exact(value, ["kind", "reason"], errors);
    if (!(SCHEMA.recoveryReasons as readonly unknown[]).includes(value.reason)) errors.push("INVALID_RECOVERY_REASON");
  } else if (value.kind === "unavailable") {
    exact(value, ["kind", "error"], errors);
    const nested = validateRedactedError(value.error);
    if (!nested.ok) errors.push("INVALID_UNAVAILABLE_ERROR", ...nested.errors);
  } else errors.push("INVALID_BOOTSTRAP_KIND");
  return finish(errors);
}

export function validateImportReceipt(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  if (value.kind === "prepared") {
    exact(value, ["kind", "migrationId", "destinationFingerprint", "ownedRecordIds"], errors);
    if (!nonblank(value.migrationId)) errors.push("INVALID_ID");
    if (!fingerprint(value.destinationFingerprint)) errors.push("INVALID_FINGERPRINT");
    errors.push(...ids(value.ownedRecordIds).errors);
  } else if (value.kind === "verified") {
    exact(value, ["kind", "migrationId", "verifiedFingerprint", "verificationContext"], errors);
    if (!nonblank(value.migrationId)) errors.push("INVALID_ID");
    if (!fingerprint(value.verifiedFingerprint)) errors.push("INVALID_FINGERPRINT");
    if (value.verificationContext !== "fresh_context") errors.push("FRESH_CONTEXT_REQUIRED");
  } else if (value.kind === "completed") {
    exact(value, ["kind", "migrationId", "verifiedFingerprint", "completedFingerprint"], errors);
    if (!nonblank(value.migrationId)) errors.push("INVALID_ID");
    if (!fingerprint(value.verifiedFingerprint) || !fingerprint(value.completedFingerprint)) errors.push("INVALID_FINGERPRINT");
    if (value.verifiedFingerprint !== value.completedFingerprint) errors.push("FINGERPRINT_MISMATCH");
  } else if (value.kind === "discarded") {
    exact(value, ["kind", "migrationId", "discardedOwnedRecordIds", "retryAllowed"], errors);
    if (!nonblank(value.migrationId)) errors.push("INVALID_ID");
    errors.push(...ids(value.discardedOwnedRecordIds, true).errors);
    if (value.retryAllowed !== true) errors.push("RETRY_MUST_BE_ALLOWED");
  } else errors.push("INVALID_RECEIPT_KIND");
  return finish(errors);
}

export function validatePlanningSwiftDataContractFixture(value: unknown): ContractValidation {
  if (!obj(value)) return finish(["INVALID_OBJECT"]);
  const errors: string[] = [];
  exact(value, ["fixtureVersion", "caseId", "expected", "payload"], errors);
  version(value.fixtureVersion, errors);
  if (!nonblank(value.caseId)) errors.push("INVALID_ID");
  if (!obj(value.expected)) return finish([...errors, "INVALID_FIXTURE_EXPECTATION"]);
  exact(value.expected, ["valid", "reasonCode"], errors);
  const expectedValid = value.expected.valid;
  const reasonCode = value.expected.reasonCode;
  if (typeof expectedValid !== "boolean"
    || expectedValid && reasonCode !== null
    || !expectedValid && !nonblank(reasonCode)) {
    errors.push("INVALID_FIXTURE_EXPECTATION");
    return finish(errors);
  }
  const payloadValidation = validatePlanningSwiftDataContractPayload(value.payload);
  if (expectedValid && !payloadValidation.ok || !expectedValid && payloadValidation.ok) {
    errors.push("FIXTURE_EXPECTATION_MISMATCH");
  } else if (!expectedValid && !payloadValidation.errors.includes(reasonCode as string)) {
    errors.push("FIXTURE_REASON_MISMATCH");
  }
  return finish(errors);
}

export function validatePlanningSwiftDataContractPayload(value: unknown): ContractValidation {
  if (!obj(value) || !nonblank(value.contractType)) return finish(["CONTRACT_TYPE_REQUIRED"]);
  const payload = Object.fromEntries(Object.entries(value).filter(([key]) => key !== "contractType"));
  if (value.contractType === "sourceDescriptor") return validateSourceDescriptor(payload);
  if (value.contractType === "importRequest") return validateImportRequest(payload);
  if (value.contractType === "failedImportRequest") return validateFailedImportRequest(payload);
  if (value.contractType === "completedSourceConflictRequest") return validateCompletedSourceConflictRequest(payload);
  if (value.contractType === "selectionResult") return validateSelectionResult(payload);
  if (value.contractType === "importPlan") return validateImportPlan(payload);
  if (value.contractType === "migrationLedger") return validateMigrationLedger(payload);
  if (value.contractType === "migrationSourceConflict") return validateMigrationSourceConflict(payload);
  if (value.contractType === "bootstrapState") return validateBootstrapState(payload);
  if (value.contractType === "redactedError") return validateRedactedError(payload);
  if (value.contractType === "importReceipt") return validateImportReceipt(payload);
  return finish(["UNSUPPORTED_CONTRACT_TYPE"]);
}
