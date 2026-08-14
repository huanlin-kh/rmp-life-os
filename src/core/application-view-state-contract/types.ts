export const APPLICATION_VIEW_STATE_SCHEMA_VERSION = "1.0.0" as const;

export const APPLICATION_VIEW_STATE_STATUSES = [
  "idle", "loading", "success", "empty", "recoverableFailure",
  "blockingFailure", "retrying", "cancelled",
] as const;

export const APPLICATION_VIEW_STATE_RECOVERY_ACTIONS = ["retry", "cancel", "resume"] as const;

export const APPLICATION_VIEW_STATE_ERROR_CODES = [
  "invalid_request", "audit_unavailable", "duplicate_request", "operation_failed",
  "temporarily_unavailable", "permission_denied", "data_unavailable", "recovery_failed", "unknown",
] as const;

export type ApplicationViewStateStatus = (typeof APPLICATION_VIEW_STATE_STATUSES)[number];
export type ApplicationRecoveryAction = (typeof APPLICATION_VIEW_STATE_RECOVERY_ACTIONS)[number];
export type ApplicationSafeErrorCode = (typeof APPLICATION_VIEW_STATE_ERROR_CODES)[number];

export type ApplicationSafeError = {
  code: ApplicationSafeErrorCode;
  messageKey: string;
  recoveryActions: ApplicationRecoveryAction[];
  supportReference: string | null;
};

export type ApplicationViewState = {
  schemaVersion: typeof APPLICATION_VIEW_STATE_SCHEMA_VERSION;
  status: ApplicationViewStateStatus;
  requestId: string | null;
  correlationId: string | null;
  outputReference: string | null;
  error: ApplicationSafeError | null;
};

export type ApplicationViewStateValidationResult =
  | { ok: true; value: ApplicationViewState }
  | { ok: false; error: string };
