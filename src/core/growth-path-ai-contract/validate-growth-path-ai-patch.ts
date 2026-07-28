import { validatePlanningAICandidate, validatePlanningPatch } from "../planning-contract";
import type { GrowthPathAIPatch, GrowthPathAIValidationResult } from "./types";
import { validateGrowthPathAISchema } from "./validate-schema";

export function validateGrowthPathAIPatch(patch: unknown): GrowthPathAIValidationResult {
  try {
    const schemaResult = validateGrowthPathAISchema("patch", patch);
    if (!schemaResult.ok) {
      const permissionErrors = validatePlanningPatch("goal_analysis", patch).errors;
      return { ok: false, errors: unique([...permissionErrors, ...schemaResult.errors]) };
    }
    const errors = [
      ...validatePlanningPatch("goal_analysis", patch).errors,
      ...validatePlanningAICandidate((patch as GrowthPathAIPatch).candidate).issues.map(({ message }) => message),
    ];
    return { ok: errors.length === 0, errors: unique(errors) };
  } catch {
    return { ok: false, errors: ["validation failed closed"] };
  }
}
export function asGrowthPathAIPatch(value: unknown): GrowthPathAIPatch | undefined { return validateGrowthPathAIPatch(value).ok ? value as GrowthPathAIPatch : undefined; }
function isRecord(value: unknown): value is Record<string, unknown> { return typeof value === "object" && value !== null && !Array.isArray(value); }
function unique(values: readonly string[]): string[] { return [...new Set(values)]; }
