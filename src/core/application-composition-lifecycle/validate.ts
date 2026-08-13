import {
  APPLICATION_COMPOSITION_LIFECYCLE_SCHEMA_VERSION,
  APPLICATION_COMPOSITION_LIFECYCLE_STATES,
  APPLICATION_COMPOSITION_RECOVERY_STATUSES,
  type ApplicationCompositionLifecycleSnapshot,
  type ApplicationCompositionLifecycleValidationResult,
} from "./types";

const FIELDS = [
  "schemaVersion", "lifecycleId", "generation", "state", "recoveryStatus",
  "contextAvailable", "failureReason",
] as const;

export function validateApplicationCompositionLifecycleSnapshot(
  value: unknown,
): ApplicationCompositionLifecycleValidationResult {
  if (!isRecord(value) || !hasExactKeys(value)) return invalid("unknown or missing field");
  if (value.schemaVersion !== APPLICATION_COMPOSITION_LIFECYCLE_SCHEMA_VERSION) {
    return invalid("unsupported schema version");
  }
  if (!isNonEmptyString(value.lifecycleId)) return invalid("invalid lifecycleId");
  if (!Number.isInteger(value.generation) || (value.generation as number) < 0) {
    return invalid("invalid generation");
  }
  if (!includes(APPLICATION_COMPOSITION_LIFECYCLE_STATES, value.state)) {
    return invalid("invalid lifecycle state");
  }
  if (!includes(APPLICATION_COMPOSITION_RECOVERY_STATUSES, value.recoveryStatus)) {
    return invalid("invalid recovery status");
  }
  if (typeof value.contextAvailable !== "boolean") return invalid("invalid context availability");
  if (value.failureReason !== null && !isNonEmptyString(value.failureReason)) {
    return invalid("invalid failure reason");
  }
  if ((value.state === "active") !== value.contextAvailable) {
    return invalid("active state and context availability must agree");
  }
  if (value.recoveryStatus === "failed" && value.failureReason === null) {
    return invalid("failed recovery requires a reason");
  }
  if (value.state === "unavailable" && value.failureReason === null) {
    return invalid("unavailable state requires a reason");
  }
  return { ok: true, value: value as ApplicationCompositionLifecycleSnapshot };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function hasExactKeys(value: Record<string, unknown>): boolean {
  const keys = Object.keys(value);
  const allowed = new Set(FIELDS);
  return FIELDS.every((field) => Object.hasOwn(value, field)) &&
    keys.every((key) => allowed.has(key as (typeof FIELDS)[number]));
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function includes<T extends string>(values: readonly T[], value: unknown): value is T {
  return typeof value === "string" && values.includes(value as T);
}

function invalid(error: string): ApplicationCompositionLifecycleValidationResult {
  return { ok: false, error };
}
