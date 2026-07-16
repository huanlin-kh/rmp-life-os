import type { PlanningBusinessValidationResult } from "./types";
import { validatePlanningSchema } from "./validate-schema";

export function validatePlanningCommand(value: unknown): PlanningBusinessValidationResult {
  const result = validatePlanningSchema("planning-command", value);
  return {
    ok: result.valid,
    issues: result.errors.map((message) => ({ code: "SCHEMA_VALIDATION", path: "/", message })),
  };
}
