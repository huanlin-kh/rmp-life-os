import { PLANNING_PATCH_PERMISSIONS } from "./permissions";
import type {
  AIGenerationResponsibility,
  PlanningValidationResult,
} from "./types";

export function validatePlanningPatch(
  responsibility: AIGenerationResponsibility,
  patch: unknown,
): PlanningValidationResult {
  if (!isRecord(patch)) {
    return { ok: false, errors: [`${responsibility} patch must be an object`] };
  }

  const allowed = PLANNING_PATCH_PERMISSIONS[responsibility];
  const errors = Object.keys(patch)
    .filter((field) => !allowed.includes(field))
    .map((field) => `${responsibility} patch contains forbidden field: ${field}`);

  for (const required of allowed) {
    if (!(required in patch)) {
      errors.push(`${responsibility} patch is missing field: ${required}`);
    }
  }

  if (typeof patch.generationId !== "string" || patch.generationId.trim().length === 0) {
    errors.push(`${responsibility} patch generationId must be non-empty`);
  }
  if (
    typeof patch.requestFingerprint !== "string" ||
    patch.requestFingerprint.trim().length === 0
  ) {
    errors.push(`${responsibility} patch requestFingerprint must be non-empty`);
  }
  if (!isRecord(patch.candidate)) {
    errors.push(`${responsibility} patch candidate must be an object`);
  }

  return { ok: errors.length === 0, errors };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
