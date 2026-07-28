import { validatePlanningAICandidate, validatePlanningPatch } from "../planning-contract";
import type { GrowthPathAIPatch, GrowthPathAIValidationResult } from "./types";
import { freezeCanonicalSnapshot, validateGrowthPathAISchemaSnapshot } from "./validate-schema";

export function validateGrowthPathAIPatch(patch: unknown): GrowthPathAIValidationResult {
  try {
    const validated = validateGrowthPathAISchemaSnapshot("patch", patch);
    if (!validated.result.ok || !validated.snapshot) {
      const permissionErrors = validated.snapshot ? validatePlanningPatch("goal_analysis", validated.snapshot).errors : [];
      return { ok: false, errors: unique([...permissionErrors, ...validated.result.errors]) };
    }
    const errors = [
      ...validatePlanningPatch("goal_analysis", validated.snapshot).errors,
      ...validatePlanningAICandidate((validated.snapshot as GrowthPathAIPatch).candidate).issues.map(({ message }) => message),
    ];
    return validationResult(unique(errors));
  } catch {
    return { ok: false, errors: ["validation failed closed"] };
  }
}
export function asGrowthPathAIPatch(value: unknown): GrowthPathAIPatch | undefined {
  const validated = validateGrowthPathAISchemaSnapshot("patch", value);
  if (!validated.result.ok || !validated.snapshot) return undefined;
  const patch = validated.snapshot as GrowthPathAIPatch;
  return validatePlanningPatch("goal_analysis", patch).ok && validatePlanningAICandidate(patch.candidate).ok
    ? freezeCanonicalSnapshot(patch)
    : undefined;
}
function unique(values: readonly string[]): string[] { return [...new Set(values)]; }
function validationResult(errors: readonly string[]): GrowthPathAIValidationResult { return errors.length === 0 ? { ok: true, errors: [] } : { ok: false, errors }; }
