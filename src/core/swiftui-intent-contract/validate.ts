import {
  SWIFTUI_INTENT_OPERATIONS,
  SWIFTUI_INTENT_PAYLOAD_FIELDS,
  SWIFTUI_INTENT_SCHEMA_VERSION,
  SWIFTUI_INTENT_TARGETS,
  type SwiftUIIntent,
  type SwiftUIIntentPayloadValue,
  type SwiftUIIntentValidationResult,
} from "./types";

const INTENT_FIELDS = [
  "schemaVersion", "requestId", "operation", "target", "actorReference",
  "correlationId", "subjectId", "expectedVersion", "humanConfirmed", "payload",
] as const;

// One immutable target set is shared by validation and parity checks. T14 extends
// the existing Intent authority; it does not introduce a second dispatcher.
export const SWIFTUI_INTENT_TARGET_SET = new Set<string>(SWIFTUI_INTENT_TARGETS);

export function validateSwiftUIIntent(value: unknown): SwiftUIIntentValidationResult {
  if (!isRecord(value) || !hasExactKeys(value, INTENT_FIELDS)) {
    return invalid("intent contains forbidden or unknown fields");
  }
  if (value.schemaVersion !== SWIFTUI_INTENT_SCHEMA_VERSION) {
    return invalid("unsupported intent schema version");
  }
  if (!includes(SWIFTUI_INTENT_OPERATIONS, value.operation)) {
    return invalid("intent contains an invalid operation");
  }
  if (typeof value.target !== "string" || !SWIFTUI_INTENT_TARGET_SET.has(value.target)) {
    return invalid("intent contains an invalid target");
  }
  for (const field of ["requestId", "actorReference", "correlationId"] as const) {
    if (!isNonEmptyString(value[field])) return invalid(`intent is missing ${field}`);
  }
  if (!isNullableString(value.subjectId)) return invalid("intent contains an invalid subjectId");
  if (!isNullableVersion(value.expectedVersion)) return invalid("intent contains an invalid expectedVersion");
  if (typeof value.humanConfirmed !== "boolean") return invalid("intent contains an invalid confirmation");
  if (!validatePayload(value.payload)) return invalid("intent payload contains an invalid value");
  if (value.payload.action !== value.operation) return invalid("intent payload action does not match operation");
  if (["confirm", "delete"].includes(value.operation) && !value.humanConfirmed) {
    return invalid(`${value.operation} requires explicit human confirmation`);
  }
  return { ok: true, value: value as SwiftUIIntent };
}

function validatePayload(
  value: unknown,
): value is Record<string, SwiftUIIntentPayloadValue> & { action: SwiftUIIntent["operation"] } {
  if (!isRecord(value) || !hasOnlyKeys(value, SWIFTUI_INTENT_PAYLOAD_FIELDS)) return false;
  if (!includes(SWIFTUI_INTENT_OPERATIONS, value.action)) return false;
  return Object.entries(value).every(([key, entry]) =>
    key.length > 0 && key.length <= 64 &&
    (entry === null || ["string", "number", "boolean"].includes(typeof entry)) &&
    (typeof entry !== "string" || entry.length <= 512),
  );
}

function hasOnlyKeys(value: Record<string, unknown>, fields: readonly string[]): boolean {
  const allowed = new Set(fields);
  return Object.keys(value).every((key) => allowed.has(key));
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

function invalid(error: string): SwiftUIIntentValidationResult {
  return { ok: false, error };
}
