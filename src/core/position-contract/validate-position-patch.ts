import { validatePatchFields } from "../engine-contract";
import type { Stage } from "../conversation-state";
import type { PositionPatch } from "./types";

type UnknownRecord = Record<string, unknown>;

export function validatePositionPatch(patch: unknown, stages: readonly Stage[]): patch is PositionPatch {
  if (!isRecord(patch) || !validatePatchFields("position_evaluation", patch)) {
    return false;
  }

  if (!hasExactKeys(patch, ["currentStageId", "currentGateId", "currentPosition"])) {
    return false;
  }

  if (!isNonEmptyString(patch.currentStageId) || !isNonEmptyString(patch.currentGateId)) {
    return false;
  }

  const currentPosition = patch.currentPosition;
  if (!isPositionResult(currentPosition)) {
    return false;
  }

  if (
    currentPosition.currentStageId !== patch.currentStageId ||
    currentPosition.currentGateId !== patch.currentGateId
  ) {
    return false;
  }

  return gateExists(stages, patch.currentStageId, patch.currentGateId);
}

function isPositionResult(value: unknown): value is PositionPatch["currentPosition"] {
  return (
    isRecord(value) &&
    hasExactKeys(value, ["currentStageId", "currentGateId", "confidence", "reason", "missingEvidence"]) &&
    isNonEmptyString(value.currentStageId) &&
    isNonEmptyString(value.currentGateId) &&
    isConfidence(value.confidence) &&
    isNonEmptyString(value.reason) &&
    Array.isArray(value.missingEvidence) &&
    value.missingEvidence.every((item) => typeof item === "string")
  );
}

function gateExists(stages: readonly Stage[], stageId: string, gateId: string): boolean {
  const stage = stages.find((candidate) => candidate.stageId === stageId);

  return Boolean(stage?.gates.some((gate) => gate.gateId === gateId));
}

function hasExactKeys(record: UnknownRecord, keys: readonly string[]): boolean {
  const actualKeys = Object.keys(record);

  return actualKeys.length === keys.length && keys.every((key) => Object.hasOwn(record, key));
}

function isConfidence(value: unknown): boolean {
  return typeof value === "number" && Number.isFinite(value) && value >= 0 && value <= 1;
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function isRecord(value: unknown): value is UnknownRecord {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
