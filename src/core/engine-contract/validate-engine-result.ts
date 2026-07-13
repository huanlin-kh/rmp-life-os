import { ENGINE_PATCH_ALLOWED_FIELDS } from "./permissions";
import type { EngineName, EngineResult } from "./types";

type UnknownRecord = Record<string, unknown>;

const FORBIDDEN_PATCH_FIELDS = new Set([
  "currentStep",
  "goalId",
  "activeGoalId",
  "goals",
  "version",
  "history",
  "switchPending",
]);

export function validateEngineResult(result: EngineResult<unknown>): boolean {
  if (!isRecord(result)) {
    return false;
  }

  if (result.ok === true) {
    return "patch" in result && validatePatchFields(result.engine, result.patch);
  }

  if (result.ok === false) {
    return isEngineError(result.error);
  }

  return false;
}

export function validatePatchFields(engine: EngineName, patch: unknown): boolean {
  if (!isRecord(patch) || hasForbiddenField(patch)) {
    return false;
  }

  const allowedFields = ENGINE_PATCH_ALLOWED_FIELDS[engine];
  if (!allowedFields) {
    return false;
  }

  const patchKeys = Object.keys(patch);
  if (!hasAllowedPatchKeys(engine, patchKeys, allowedFields)) {
    return false;
  }

  if (engine === "result_confirm") {
    return typeof patch.result === "string" && !looksLikeStitchedResult(patch.result);
  }

  return validatePatchShape(engine, patch);
}

function validatePatchShape(engine: EngineName, patch: UnknownRecord): boolean {
  switch (engine) {
    case "intent":
      return (
        typeof patch.domain === "string" &&
        (!Object.hasOwn(patch, "intentType") || typeof patch.intentType === "string")
      );
    case "result_retrieval":
      return Array.isArray(patch.resultCandidates) && patch.resultCandidates.every(isResultCandidate);
    case "verification":
      return typeof patch.verificationGoal === "string";
    case "stage":
    case "stage_retrieval":
      return Array.isArray(patch.stages);
    case "position_evaluation":
    case "position":
      return (
        typeof patch.currentStageId === "string" &&
        typeof patch.currentGateId === "string" &&
        isPositionEvaluationResult(patch.currentPosition)
      );
    case "blueprint":
    case "blueprint_retrieval":
      return isBlueprintResult(patch.blueprint);
    case "action":
    case "action_retrieval":
      return isRecord(patch.currentAction);
    case "feedback":
      return isFeedback(patch.feedback);
  }

  return false;
}

function hasAllowedPatchKeys(engine: EngineName, patchKeys: string[], allowedFields: string[]): boolean {
  if (patchKeys.some((key) => !allowedFields.includes(key))) {
    return false;
  }

  if (engine === "intent") {
    return patchKeys.includes("domain") && patchKeys.length <= allowedFields.length;
  }

  return patchKeys.length === allowedFields.length;
}

function isRecord(value: unknown): value is UnknownRecord {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isEngineError(value: unknown): boolean {
  return isRecord(value) && typeof value.code === "string" && typeof value.message === "string";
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

function hasResultCandidateKeys(value: UnknownRecord): boolean {
  const keys = Object.keys(value);

  return (
    keys.length === 6 &&
    ["id", "domain", "category", "title", "description", "verificationTemplateId"].every((key) =>
      Object.hasOwn(value, key),
    ) &&
    keys.every((key) =>
      ["id", "domain", "category", "title", "description", "verificationTemplateId"].includes(key),
    )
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

function isPositionEvaluationResult(value: unknown): boolean {
  return (
    isRecord(value) &&
    Object.keys(value).length === 5 &&
    typeof value.currentStageId === "string" &&
    typeof value.currentGateId === "string" &&
    typeof value.confidence === "number" &&
    Number.isFinite(value.confidence) &&
    value.confidence >= 0 &&
    value.confidence <= 1 &&
      typeof value.reason === "string" &&
      value.reason.trim().length > 0 &&
    Array.isArray(value.missingEvidence) &&
    value.missingEvidence.every((item) => typeof item === "string")
  );
}

function isBlueprintResult(value: unknown): boolean {
  return (
    isRecord(value) &&
    Object.keys(value).length === 4 &&
    typeof value.currentStageId === "string" &&
    typeof value.currentGateId === "string" &&
    typeof value.currentPositionId === "string" &&
    Array.isArray(value.keySteps) &&
    value.keySteps.every(isBlueprintStep)
  );
}

function isBlueprintStep(value: unknown): boolean {
  return (
    isRecord(value) &&
    Object.keys(value).length === 7 &&
    typeof value.stepId === "string" &&
    typeof value.title === "string" &&
    typeof value.description === "string" &&
    typeof value.order === "number" &&
    typeof value.successCriteria === "string" &&
    typeof value.expectedEvidence === "string" &&
    ["research", "contact", "create", "practice", "record", "submit", "review"].includes(
      String(value.suggestedActionType),
    )
  );
}

function hasForbiddenField(value: unknown): boolean {
  if (Array.isArray(value)) {
    return value.some(hasForbiddenField);
  }

  if (!isRecord(value)) {
    return false;
  }

  return Object.entries(value).some(([key, nestedValue]) => FORBIDDEN_PATCH_FIELDS.has(key) || hasForbiddenField(nestedValue));
}

function looksLikeStitchedResult(result: string): boolean {
  const parts = result
    .split("·")
    .map((part) => part.trim())
    .filter(Boolean);

  if (parts.length < 2) {
    return false;
  }

  return parts.slice(0, 2).every(looksLikeIndependentGoal);
}

function looksLikeIndependentGoal(value: string): boolean {
  return value.length >= 2 && /[\p{Script=Han}A-Za-z0-9]/u.test(value);
}
