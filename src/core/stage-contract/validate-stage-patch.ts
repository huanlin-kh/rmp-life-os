type UnknownRecord = Record<string, unknown>;

const ALLOWED_PATCH_FIELDS = ["stages"] as const;
const STAGE_STATUSES = ["locked", "current", "completed"] as const;

export function validateStagePatch(patch: unknown): boolean {
  if (!isRecord(patch) || !hasOnlyAllowedPatchFields(patch)) {
    return false;
  }

  if (!Array.isArray(patch.stages) || patch.stages.length !== 4) {
    return false;
  }

  if (!patch.stages.every(isValidStage)) {
    return false;
  }

  const currentStages = patch.stages.filter((stage) => stage.status === "current");

  return currentStages.length === 1 && patch.stages[0].status === "current" && patch.stages.slice(1).every(isLockedStage);
}

function hasOnlyAllowedPatchFields(value: UnknownRecord): boolean {
  const keys = Object.keys(value);

  return keys.length === ALLOWED_PATCH_FIELDS.length && keys.every((key) => key === "stages");
}

function isValidStage(value: unknown): value is UnknownRecord & { status: string } {
  return (
    isRecord(value) &&
    isNonEmptyString(value.stageId) &&
    isNonEmptyString(value.name) &&
    isNonEmptyString(value.evidenceGoal) &&
    Array.isArray(value.gates) &&
    value.gates.length > 0 &&
    value.gates.every(isValidGate) &&
    isValidStatus(value.status)
  );
}

function isValidGate(value: unknown): boolean {
  return (
    isRecord(value) &&
    isNonEmptyString(value.gateId) &&
    isNonEmptyString(value.name) &&
    isNonEmptyString(value.evidence) &&
    isValidStatus(value.status)
  );
}

function isLockedStage(value: UnknownRecord & { status: string }): boolean {
  return value.status === "locked";
}

function isValidStatus(value: unknown): value is (typeof STAGE_STATUSES)[number] {
  return STAGE_STATUSES.includes(value as (typeof STAGE_STATUSES)[number]);
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function isRecord(value: unknown): value is UnknownRecord {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
