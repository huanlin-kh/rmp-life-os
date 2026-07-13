import type {
  ActionResult,
  BlueprintResult,
  ConversationState,
  EngineName,
  Goal,
  PositionResult,
  Stage,
} from "./types";

type UnknownRecord = Record<string, unknown>;

const stageStatuses = new Set(["locked", "current", "completed"]);
const blueprintSuggestedActionTypes = new Set(["research", "contact", "create", "practice", "record", "submit", "review"]);

export function getActiveGoal(state: ConversationState): Goal | null {
  if (state.activeGoalId === null) {
    return null;
  }

  return state.goals[state.activeGoalId] ?? null;
}

export function assertSingleActiveGoal(state: ConversationState): boolean {
  return Object.values(state.goals).filter((goal) => goal.status === "active").length <= 1;
}

export function isPatchGoalIdForbidden(patch: unknown): boolean {
  if (Array.isArray(patch)) {
    return patch.some(isPatchGoalIdForbidden);
  }

  if (!isRecord(patch)) {
    return false;
  }

  if (Object.hasOwn(patch, "goalId")) {
    return true;
  }

  return Object.values(patch).some(isPatchGoalIdForbidden);
}

export function validateEnginePatch(engine: EngineName, patch: unknown): boolean {
  if (!isRecord(patch)) {
    return false;
  }

  if (isPatchGoalIdForbidden(patch)) {
    return false;
  }

  switch (engine) {
    case "intent":
      return (
        hasIntentPatchKeys(patch) &&
        typeof patch.domain === "string" &&
        (!Object.hasOwn(patch, "intentType") || typeof patch.intentType === "string")
      );
    case "result_retrieval":
      return hasExactKeys(patch, ["resultCandidates"]) && isResultCandidateArray(patch.resultCandidates);
    case "result_confirm":
      return hasExactKeys(patch, ["result"]) && typeof patch.result === "string" && !looksLikeStitchedResult(patch.result);
    case "verification":
      return hasExactKeys(patch, ["verificationGoal"]) && typeof patch.verificationGoal === "string";
    case "stage":
    case "stage_retrieval":
      return hasExactKeys(patch, ["stages"]) && isStageArray(patch.stages);
    case "position_evaluation":
    case "position":
      return (
        hasExactKeys(patch, ["currentStageId", "currentGateId", "currentPosition"]) &&
        typeof patch.currentStageId === "string" &&
        typeof patch.currentGateId === "string" &&
        isPositionResult(patch.currentPosition)
      );
    case "blueprint":
    case "blueprint_retrieval":
      return hasExactKeys(patch, ["blueprint"]) && isBlueprintResult(patch.blueprint);
    case "action":
    case "action_retrieval":
      return hasExactKeys(patch, ["currentAction"]) && isActionResult(patch.currentAction);
    case "feedback":
      return hasExactKeys(patch, ["feedback"]) && isFeedback(patch.feedback);
    default:
      return false;
  }
}

function hasIntentPatchKeys(record: UnknownRecord): boolean {
  const actualKeys = Object.keys(record);

  return (
    actualKeys.includes("domain") &&
    actualKeys.length <= 2 &&
    actualKeys.every((key) => ["domain", "intentType"].includes(key))
  );
}

function isRecord(value: unknown): value is UnknownRecord {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function hasExactKeys(record: UnknownRecord, keys: string[]): boolean {
  const actualKeys = Object.keys(record);

  return actualKeys.length === keys.length && keys.every((key) => Object.hasOwn(record, key));
}

function isStageArray(value: unknown): value is Stage[] {
  return Array.isArray(value) && value.every(isStage);
}

function isResultCandidateArray(value: unknown): boolean {
  return Array.isArray(value) && value.every(isResultCandidate);
}

function isResultCandidate(value: unknown): boolean {
  return (
    isRecord(value) &&
    hasResultCandidateKeys(value) &&
    typeof value.id === "string" &&
    typeof value.domain === "string" &&
    typeof value.category === "string" &&
    typeof value.title === "string" &&
    typeof value.description === "string" &&
    typeof value.verificationTemplateId === "string"
  );
}

function hasResultCandidateKeys(record: UnknownRecord): boolean {
  const actualKeys = Object.keys(record);

  return (
    actualKeys.length === 6 &&
    ["id", "domain", "category", "title", "description", "verificationTemplateId"].every((key) =>
      Object.hasOwn(record, key),
    ) &&
    actualKeys.every((key) =>
      ["id", "domain", "category", "title", "description", "verificationTemplateId"].includes(key),
    )
  );
}

function isStage(value: unknown): value is Stage {
  return (
    isRecord(value) &&
    hasExactKeys(value, ["stageId", "name", "evidenceGoal", "gates", "status"]) &&
    typeof value.stageId === "string" &&
    typeof value.name === "string" &&
    typeof value.evidenceGoal === "string" &&
    isGateArray(value.gates) &&
    stageStatuses.has(String(value.status))
  );
}

function isGateArray(value: unknown): boolean {
  return Array.isArray(value) && value.every(isGate);
}

function isGate(value: unknown): boolean {
  return (
    isRecord(value) &&
    hasExactKeys(value, ["gateId", "name", "evidence", "status"]) &&
    typeof value.gateId === "string" &&
    typeof value.name === "string" &&
    typeof value.evidence === "string" &&
    stageStatuses.has(String(value.status))
  );
}

function isPositionResult(value: unknown): value is PositionResult {
  return (
    isRecord(value) &&
    hasExactKeys(value, ["currentStageId", "currentGateId", "confidence", "reason", "missingEvidence"]) &&
    typeof value.currentStageId === "string" &&
    typeof value.currentGateId === "string" &&
    typeof value.confidence === "number" &&
    Number.isFinite(value.confidence) &&
    value.confidence >= 0 &&
    value.confidence <= 1 &&
    typeof value.reason === "string" &&
    value.reason.trim().length > 0 &&
    isStringArray(value.missingEvidence)
  );
}

function isBlueprintResult(value: unknown): value is BlueprintResult {
  return (
    isRecord(value) &&
    hasExactKeys(value, ["currentStageId", "currentGateId", "currentPositionId", "keySteps"]) &&
    typeof value.currentStageId === "string" &&
    typeof value.currentGateId === "string" &&
    typeof value.currentPositionId === "string" &&
    Array.isArray(value.keySteps) &&
    value.keySteps.every(isKeyStep)
  );
}

function isKeyStep(value: unknown): boolean {
  return (
    isRecord(value) &&
    hasExactKeys(value, [
      "stepId",
      "title",
      "description",
      "order",
      "successCriteria",
      "expectedEvidence",
      "suggestedActionType",
    ]) &&
    typeof value.stepId === "string" &&
    typeof value.title === "string" &&
    typeof value.description === "string" &&
    typeof value.order === "number" &&
    typeof value.successCriteria === "string" &&
    typeof value.expectedEvidence === "string" &&
    blueprintSuggestedActionTypes.has(String(value.suggestedActionType))
  );
}

function isActionResult(value: unknown): value is ActionResult {
  return (
    isRecord(value) &&
    hasExactKeys(value, [
      "actionId",
      "title",
      "description",
      "durationMinutes",
      "successCriteria",
      "expectedEvidence",
      "fallbackStrategy",
      "nextActionHint",
    ]) &&
    typeof value.actionId === "string" &&
    typeof value.title === "string" &&
    typeof value.description === "string" &&
    typeof value.durationMinutes === "number" &&
    typeof value.successCriteria === "string" &&
    typeof value.expectedEvidence === "string" &&
    typeof value.fallbackStrategy === "string" &&
    typeof value.nextActionHint === "string"
  );
}

function isFeedback(value: unknown): boolean {
  return (
    isRecord(value) &&
    typeof value.completed === "boolean" &&
    typeof value.createdAt === "number" &&
    (!Object.hasOwn(value, "evidenceText") || typeof value.evidenceText === "string")
  );
}

function isStringArray(value: unknown): boolean {
  return Array.isArray(value) && value.every((item) => typeof item === "string");
}

function looksLikeStitchedResult(result: string): boolean {
  const parts = result
    .split("·")
    .map((part) => part.trim())
    .filter(Boolean);

  if (parts.length < 2) {
    return false;
  }

  return parts.slice(0, 2).every((part) => part.length >= 2 && /[\p{Script=Han}A-Za-z0-9]/u.test(part));
}
