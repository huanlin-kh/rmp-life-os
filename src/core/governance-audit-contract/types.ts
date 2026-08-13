export const GOVERNANCE_AUDIT_CONTRACT_VERSION = "1.0.0" as const;
export const GOVERNANCE_AUDIT_SCHEMA_VERSION = "1.0.0" as const;

export const GOVERNANCE_AUDIT_EVENT_TYPES = [
  "intent_received",
  "command_accepted",
  "command_rejected",
  "ai_generation",
  "candidate_created",
  "human_decision",
  "version_commit",
  "persistence_failure",
  "recovery",
  "data_deletion",
] as const;

export const GOVERNANCE_AUDIT_ACTOR_TYPES = ["user", "human", "ai", "system"] as const;

export const GOVERNANCE_AUDIT_RESULT_STATUSES = [
  "received",
  "accepted",
  "rejected",
  "succeeded",
  "failed",
  "cancelled",
  "recovered",
  "deleted",
  "modified",
] as const;

export type GovernanceAuditEventType = (typeof GOVERNANCE_AUDIT_EVENT_TYPES)[number];
export type GovernanceAuditActorType = (typeof GOVERNANCE_AUDIT_ACTOR_TYPES)[number];
export type GovernanceAuditResultStatus = (typeof GOVERNANCE_AUDIT_RESULT_STATUSES)[number];

export type GovernanceAuditMetadata = Partial<Record<
  | "capability"
  | "entityType"
  | "entityReference"
  | "operation"
  | "recordCount"
  | "redactionResult"
  | "resultFingerprint"
  | "versionReference",
  string
>>;

export type GovernanceAuditEvent = {
  eventId: string;
  eventType: GovernanceAuditEventType;
  occurredAt: string;
  recordedAt: string;
  actorType: GovernanceAuditActorType;
  actorReference: string;
  sessionId: string;
  requestId: string;
  correlationId: string;
  causationId: string | null;
  contractVersion: typeof GOVERNANCE_AUDIT_CONTRACT_VERSION;
  inputVersion: number | null;
  outputVersion: number | null;
  resultStatus: GovernanceAuditResultStatus;
  reasonCode: string;
  source: string;
  metadata: GovernanceAuditMetadata;
  schemaVersion: typeof GOVERNANCE_AUDIT_SCHEMA_VERSION;
  previousEventHash: string | null;
};

export type GovernanceAuditValidationResult =
  | { ok: true; value: GovernanceAuditEvent }
  | { ok: false; error: string };
