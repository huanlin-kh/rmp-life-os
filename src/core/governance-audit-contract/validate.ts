import {
  GOVERNANCE_AUDIT_ACTOR_TYPES,
  GOVERNANCE_AUDIT_CONTRACT_VERSION,
  GOVERNANCE_AUDIT_EVENT_TYPES,
  GOVERNANCE_AUDIT_RESULT_STATUSES,
  GOVERNANCE_AUDIT_SCHEMA_VERSION,
  type GovernanceAuditActorType,
  type GovernanceAuditEvent,
  type GovernanceAuditEventType,
  type GovernanceAuditResultStatus,
  type GovernanceAuditValidationResult,
} from "./types";

const EVENT_FIELDS = [
  "eventId", "eventType", "occurredAt", "recordedAt", "actorType",
  "actorReference", "sessionId", "requestId", "correlationId", "causationId",
  "contractVersion", "inputVersion", "outputVersion", "resultStatus",
  "reasonCode", "source", "metadata", "schemaVersion", "previousEventHash",
] as const;

const METADATA_FIELDS = new Set([
  "capability", "entityType", "entityReference", "operation", "recordCount",
  "redactionResult", "resultFingerprint", "versionReference",
]);

export function validateGovernanceAuditEvent(value: unknown): GovernanceAuditValidationResult {
  if (!isRecord(value) || !hasExactKeys(value, EVENT_FIELDS)) {
    return invalid("event contains forbidden or unknown fields");
  }
  if (value.schemaVersion !== GOVERNANCE_AUDIT_SCHEMA_VERSION) {
    return invalid("unsupported audit schema version");
  }
  if (value.contractVersion !== GOVERNANCE_AUDIT_CONTRACT_VERSION) {
    return invalid("unsupported audit contract version");
  }
  if (
    !includes(GOVERNANCE_AUDIT_EVENT_TYPES, value.eventType) ||
    !includes(GOVERNANCE_AUDIT_ACTOR_TYPES, value.actorType) ||
    !includes(GOVERNANCE_AUDIT_RESULT_STATUSES, value.resultStatus)
  ) {
    return invalid("event contains an invalid enum value");
  }
  for (const key of [
    "eventId", "occurredAt", "recordedAt", "actorReference", "sessionId",
    "requestId", "correlationId", "reasonCode", "source",
  ] as const) {
    if (!isNonEmptyString(value[key])) return invalid(`event is missing ${key}`);
  }
  if (!isTimestamp(value.occurredAt) || !isTimestamp(value.recordedAt)) {
    return invalid("event contains an invalid timestamp");
  }
  if (!isNullableString(value.causationId) || !isNullableString(value.previousEventHash)) {
    return invalid("event contains an invalid reference");
  }
  if (!isNullableVersion(value.inputVersion) || !isNullableVersion(value.outputVersion)) {
    return invalid("event contains an invalid version");
  }
  if (!validateMetadata(value.metadata)) {
    return invalid("metadata contains forbidden or unknown fields");
  }

  const event = value as GovernanceAuditEvent;
  if (event.eventType === "human_decision" && event.actorType !== "human") {
    return invalid("human decision requires a human actor");
  }
  if (
    event.eventType === "ai_generation" &&
    (event.actorType !== "ai" || ["accepted", "modified", "deleted"].includes(event.resultStatus))
  ) {
    return invalid("AI generation cannot exercise decision authority");
  }
  if (event.eventType === "version_commit" && (!event.causationId || event.outputVersion === null)) {
    return invalid("version commit requires a decision reference and output version");
  }
  if (event.eventType === "command_rejected" && event.outputVersion !== null) {
    return invalid("rejected command cannot create an output version");
  }
  return { ok: true, value: event };
}

function validateMetadata(value: unknown): boolean {
  return isRecord(value) && Object.entries(value).every(([key, entry]) =>
    METADATA_FIELDS.has(key) && typeof entry === "string" && key.length <= 64 && entry.length <= 256,
  );
}

function hasExactKeys(value: Record<string, unknown>, fields: readonly string[]): boolean {
  const keys = Object.keys(value);
  const allowed = new Set(fields);
  return fields.every((field) => Object.hasOwn(value, field)) && keys.every((key) => allowed.has(key));
}

function includes<T extends string>(values: readonly T[], value: unknown): value is T {
  return typeof value === "string" && values.includes(value as T);
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function isNullableString(value: unknown): value is string | null {
  return value === null || isNonEmptyString(value);
}

function isNullableVersion(value: unknown): value is number | null {
  return value === null || (Number.isInteger(value) && (value as number) >= 0);
}

function isTimestamp(value: unknown): boolean {
  return typeof value === "string" && !Number.isNaN(Date.parse(value));
}

function invalid(error: string): GovernanceAuditValidationResult {
  return { ok: false, error };
}
