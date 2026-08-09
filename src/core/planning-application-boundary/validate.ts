import {
  PLANNING_ENTRY_BOUNDARY_VERSION,
  type PlanningEntryAuthorizationResult,
  type PlanningEntryValidationResult,
} from "./types";

const INVALID_RESULT_ERROR = "entry result contains forbidden or unknown fields";

export function validatePlanningEntryAuthorizationResult(
  value: unknown,
): PlanningEntryValidationResult {
  if (
    !isRecord(value) ||
    value.boundaryVersion !== PLANNING_ENTRY_BOUNDARY_VERSION ||
    !isNonEmptyString(value.requestId)
  ) {
    return invalid();
  }

  const valid =
    (value.status === "authorized" &&
      hasExactKeys(value, ["boundaryVersion", "status", "requestId", "intentKind", "reason"]) &&
      value.intentKind === "startPlanning" &&
      value.reason === "start_planning_entry_authorized") ||
    (value.status === "rejected" &&
      hasExactKeys(value, ["boundaryVersion", "status", "requestId", "reason"]) &&
      (value.reason === "invalid_contract" || value.reason === "duplicate_request")) ||
    (value.status === "unavailable" &&
      hasExactKeys(value, ["boundaryVersion", "status", "requestId", "intentKind", "reason"]) &&
      (value.intentKind === "submitGoal" || value.intentKind === "resumePlanning") &&
      value.reason === "planning_unavailable");

  return valid
    ? { ok: true, value: value as PlanningEntryAuthorizationResult }
    : invalid();
}

function hasExactKeys(value: Record<string, unknown>, expected: string[]): boolean {
  const actual = Object.keys(value);
  return actual.length === expected.length && expected.every((key) => Object.hasOwn(value, key));
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function invalid(): PlanningEntryValidationResult {
  return { ok: false, error: INVALID_RESULT_ERROR };
}
