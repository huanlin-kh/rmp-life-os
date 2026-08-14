import {
  APPLICATION_VIEW_STATE_ERROR_CODES,
  APPLICATION_VIEW_STATE_RECOVERY_ACTIONS,
  APPLICATION_VIEW_STATE_SCHEMA_VERSION,
  APPLICATION_VIEW_STATE_STATUSES,
  type ApplicationSafeError,
  type ApplicationViewState,
  type ApplicationViewStateValidationResult,
} from "./types";

const STATE_FIELDS = ["schemaVersion", "status", "requestId", "correlationId", "outputReference", "error"] as const;
const ERROR_FIELDS = ["code", "messageKey", "recoveryActions", "supportReference"] as const;

export function validateApplicationViewState(value: unknown): ApplicationViewStateValidationResult {
  if (!isRecord(value) || !hasExactKeys(value, STATE_FIELDS)) {
    return invalid("view state contains forbidden or unknown fields");
  }
  if (value.schemaVersion !== APPLICATION_VIEW_STATE_SCHEMA_VERSION) {
    return invalid("unsupported view state schema version");
  }
  if (!includes(APPLICATION_VIEW_STATE_STATUSES, value.status)) {
    return invalid("view state contains an invalid status");
  }
  if (![value.requestId, value.correlationId, value.outputReference].every(isNullableBoundedString)) {
    return invalid("view state contains an invalid reference");
  }
  const error = validateSafeError(value.error);
  if (error !== true) return invalid(error);

  const failed = value.status === "recoverableFailure" || value.status === "blockingFailure";
  if (failed !== (value.error !== null)) return invalid("view state error does not match status");
  if (!failed && value.outputReference !== null && value.status !== "success") {
    return invalid("only success may expose an output reference");
  }
  return { ok: true, value: value as ApplicationViewState };
}

function validateSafeError(value: unknown): true | string {
  if (value === null) return true;
  if (!isRecord(value) || !hasExactKeys(value, ERROR_FIELDS)) {
    return "safe error contains forbidden or unknown fields";
  }
  if (!includes(APPLICATION_VIEW_STATE_ERROR_CODES, value.code) || !isMessageKey(value.messageKey)) {
    return "safe error contains an invalid code or message key";
  }
  if (!Array.isArray(value.recoveryActions) || new Set(value.recoveryActions).size !== value.recoveryActions.length ||
      !value.recoveryActions.every((action) => includes(APPLICATION_VIEW_STATE_RECOVERY_ACTIONS, action))) {
    return "safe error contains invalid recovery actions";
  }
  if (!isNullableSupportReference(value.supportReference)) return "safe error contains an invalid support reference";
  const safe = value as unknown as ApplicationSafeError;
  if (safe.code === "unknown" && !safe.recoveryActions.includes("resume")) {
    return "unknown error must fail closed with resume";
  }
  return true;
}

function isMessageKey(value: unknown): boolean {
  return typeof value === "string" && /^application\.[a-z0-9_.-]{1,96}$/.test(value);
}

function isNullableBoundedString(value: unknown): boolean {
  return value === null || (typeof value === "string" && value.length > 0 && value.length <= 128);
}

function isNullableSupportReference(value: unknown): boolean {
  return value === null || (typeof value === "string" && /^[a-z0-9-]{6,48}$/.test(value));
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

function invalid(error: string): ApplicationViewStateValidationResult { return { ok: false, error }; }
