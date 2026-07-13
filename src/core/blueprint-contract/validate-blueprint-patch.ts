import { validatePatchFields } from "../engine-contract";
import { VALID_BLUEPRINT_ACTION_TYPES, type BlueprintPatch } from "./types";

type UnknownRecord = Record<string, unknown>;

const PATCH_KEYS = ["blueprint"] as const;
const BLUEPRINT_KEYS = ["currentStageId", "currentGateId", "currentPositionId", "keySteps"] as const;
const STEP_KEYS = [
  "stepId",
  "title",
  "description",
  "order",
  "successCriteria",
  "expectedEvidence",
  "suggestedActionType",
] as const;

export function validateBlueprintPatch(patch: unknown): patch is BlueprintPatch {
  if (!isRecord(patch) || !hasExactKeys(patch, PATCH_KEYS) || !validatePatchFields("blueprint_retrieval", patch)) {
    return false;
  }

  return isBlueprintResult(patch.blueprint);
}

function isBlueprintResult(value: unknown): value is BlueprintPatch["blueprint"] {
  if (!isRecord(value) || !hasExactKeys(value, BLUEPRINT_KEYS)) {
    return false;
  }

  return (
    isNonEmptyString(value.currentStageId) &&
    isNonEmptyString(value.currentGateId) &&
    isNonEmptyString(value.currentPositionId) &&
    Array.isArray(value.keySteps) &&
    isValidKeySteps(value.keySteps)
  );
}

function isValidKeySteps(value: readonly unknown[]): value is BlueprintPatch["blueprint"]["keySteps"] {
  if (value.length < 3) {
    return false;
  }

  const stepIds = new Set<string>();

  return value.every((step, index) => {
    if (!isBlueprintStep(step) || step.order !== index + 1 || stepIds.has(step.stepId)) {
      return false;
    }

    stepIds.add(step.stepId);
    return true;
  });
}

function isBlueprintStep(value: unknown): value is BlueprintPatch["blueprint"]["keySteps"][number] {
  return (
    isRecord(value) &&
    hasExactKeys(value, STEP_KEYS) &&
    isNonEmptyString(value.stepId) &&
    isNonEmptyString(value.title) &&
    isNonEmptyString(value.description) &&
    Number.isInteger(value.order) &&
    isNonEmptyString(value.successCriteria) &&
    isNonEmptyString(value.expectedEvidence) &&
    VALID_BLUEPRINT_ACTION_TYPES.includes(
      value.suggestedActionType as BlueprintPatch["blueprint"]["keySteps"][number]["suggestedActionType"],
    )
  );
}

function hasExactKeys(record: UnknownRecord, keys: readonly string[]): boolean {
  const actualKeys = Object.keys(record);

  return actualKeys.length === keys.length && keys.every((key) => Object.hasOwn(record, key));
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function isRecord(value: unknown): value is UnknownRecord {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
