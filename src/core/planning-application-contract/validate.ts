import {
  PLANNING_APPLICATION_CONTRACT_VERSION,
  type ContractValidationResult,
  type PlanningAvailableAction,
  type PlanningIntent,
  type PlanningQuery,
  type PlanningQueryResult,
  type PlanningViewState,
  type PlanningViewStatus,
} from "./types";

const VIEW_STATUSES: PlanningViewStatus[] = [
  "idle",
  "collectingGoal",
  "planning",
  "ready",
  "unavailable",
  "failed",
];

const AVAILABLE_ACTIONS: PlanningAvailableAction[] = ["startPlanning", "submitGoal", "resumePlanning"];

export function validatePlanningIntent(value: unknown): ContractValidationResult<PlanningIntent> {
  if (!isRecord(value) || !hasVersionAndRequestId(value)) {
    return invalid("intent contains forbidden or unknown fields");
  }

  const valid =
    (value.kind === "startPlanning" && hasExactKeys(value, ["version", "requestId", "kind"])) ||
    (value.kind === "submitGoal" &&
      hasExactKeys(value, ["version", "requestId", "kind", "goalText"]) &&
      isNonEmptyString(value.goalText)) ||
    (value.kind === "resumePlanning" &&
      hasExactKeys(value, ["version", "requestId", "kind", "goalId"]) &&
      isNonEmptyString(value.goalId));

  return valid
    ? { ok: true, value: value as PlanningIntent }
    : invalid("intent contains forbidden or unknown fields");
}

export function validatePlanningQuery(value: unknown): ContractValidationResult<PlanningQuery> {
  if (
    !isRecord(value) ||
    !hasVersionAndRequestId(value) ||
    value.effect !== "read" ||
    (value.kind !== "getPlanningState" && value.kind !== "getViewState") ||
    !hasExactKeys(value, ["version", "requestId", "effect", "kind"], ["goalId"]) ||
    (value.goalId !== undefined && !isNonEmptyString(value.goalId))
  ) {
    return invalid("query must be a read-only recognized variant");
  }

  return { ok: true, value: value as PlanningQuery };
}

export function validatePlanningQueryResult(value: unknown): ContractValidationResult<PlanningQueryResult> {
  if (!isRecord(value) || value.version !== PLANNING_APPLICATION_CONTRACT_VERSION) {
    return invalid("result contains forbidden or unknown fields");
  }

  const valid =
    (value.kind === "success" &&
      hasExactKeys(value, ["version", "kind", "value"]) &&
      validatePlanningViewState(value.value)) ||
    (value.kind === "loading" &&
      hasExactKeys(value, ["version", "kind", "requestId"]) &&
      isNonEmptyString(value.requestId)) ||
    (value.kind === "empty" &&
      hasExactKeys(value, ["version", "kind", "reason"]) &&
      isNonEmptyString(value.reason)) ||
    (value.kind === "failure" &&
      hasExactKeys(value, ["version", "kind", "error"]) &&
      validatePublicError(value.error));

  return valid
    ? { ok: true, value: value as PlanningQueryResult }
    : invalid("result contains forbidden or unknown fields");
}

function validatePlanningViewState(value: unknown): value is PlanningViewState {
  if (
    !isRecord(value) ||
    !hasExactKeys(value, ["status", "title", "availableActions"], ["message", "goal"]) ||
    !VIEW_STATUSES.includes(value.status as PlanningViewStatus) ||
    !isNonEmptyString(value.title) ||
    (value.message !== undefined && typeof value.message !== "string") ||
    !Array.isArray(value.availableActions) ||
    !value.availableActions.every(
      (action) => typeof action === "string" && AVAILABLE_ACTIONS.includes(action as PlanningAvailableAction),
    )
  ) {
    return false;
  }

  return value.goal === undefined || validateGoalSummary(value.goal);
}

function validateGoalSummary(value: unknown): boolean {
  return (
    isRecord(value) &&
    hasExactKeys(value, ["id", "title"]) &&
    isNonEmptyString(value.id) &&
    isNonEmptyString(value.title)
  );
}

function validatePublicError(value: unknown): boolean {
  return (
    isRecord(value) &&
    hasExactKeys(value, ["code", "message", "retryable"]) &&
    isNonEmptyString(value.code) &&
    isNonEmptyString(value.message) &&
    typeof value.retryable === "boolean"
  );
}

function hasVersionAndRequestId(value: Record<string, unknown>): boolean {
  return value.version === PLANNING_APPLICATION_CONTRACT_VERSION && isNonEmptyString(value.requestId);
}

function hasExactKeys(value: Record<string, unknown>, required: string[], optional: string[] = []): boolean {
  const keys = Object.keys(value);
  const allowed = new Set([...required, ...optional]);
  return required.every((key) => Object.hasOwn(value, key)) && keys.every((key) => allowed.has(key));
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function invalid<T>(error: string): ContractValidationResult<T> {
  return { ok: false, error };
}
