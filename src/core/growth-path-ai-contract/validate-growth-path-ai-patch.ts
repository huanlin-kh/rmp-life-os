import { validatePlanningAICandidate, validatePlanningPatch } from "../planning-contract";
import type { GrowthPathAIPatch, GrowthPathAIValidationResult } from "./types";
import { validateGrowthPathAISchema } from "./validate-schema";

export function validateGrowthPathAIPatch(patch: unknown): GrowthPathAIValidationResult {
  const errors = [...validatePlanningPatch("goal_analysis", patch).errors, ...validateGrowthPathAISchema("patch", patch).errors];
  if (isRecord(patch) && isRecord(patch.candidate)) errors.push(...validatePlanningAICandidate(patch.candidate).issues.map(({ message }) => message));
  return { ok: errors.length === 0, errors: unique(errors) };
}
export function asGrowthPathAIPatch(value: unknown): GrowthPathAIPatch | undefined { return validateGrowthPathAIPatch(value).ok ? value as GrowthPathAIPatch : undefined; }
function isRecord(value: unknown): value is Record<string, unknown> { return typeof value === "object" && value !== null && !Array.isArray(value); }
function unique(values: readonly string[]): string[] { return [...new Set(values)]; }
