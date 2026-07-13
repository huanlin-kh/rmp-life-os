import { validatePatchFields } from "../engine-contract";
import type { ActionPatch } from "./types";

type UnknownRecord = Record<string, unknown>;

const PATCH_KEYS = ["currentAction"] as const;
const ACTION_KEYS = [
  "actionId",
  "title",
  "description",
  "durationMinutes",
  "successCriteria",
  "expectedEvidence",
  "fallbackStrategy",
  "nextActionHint",
] as const;

export function validateActionPatch(patch: unknown): patch is ActionPatch {
  if (!isRecord(patch) || !hasExactKeys(patch, PATCH_KEYS) || !validatePatchFields("action_retrieval", patch)) {
    return false;
  }

  return isActionResult(patch.currentAction);
}

function isActionResult(value: unknown): value is ActionPatch["currentAction"] {
  return (
    isRecord(value) &&
    hasExactKeys(value, ACTION_KEYS) &&
    isNonEmptyString(value.actionId) &&
    isNonEmptyString(value.title) &&
    isNonEmptyString(value.description) &&
    typeof value.durationMinutes === "number" &&
    Number.isFinite(value.durationMinutes) &&
    value.durationMinutes > 0 &&
    isNonEmptyString(value.successCriteria) &&
    isNonEmptyString(value.expectedEvidence) &&
    isNonEmptyString(value.fallbackStrategy) &&
    isNonEmptyString(value.nextActionHint)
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
