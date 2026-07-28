import type { PlanningValidationResult } from "./types";
import type { PlanningBusinessValidationResult } from "./types";
import { validatePlanningSchema } from "./validate-schema";

const AI_DIAGNOSTIC_FIELDS = new Set([
  "rawResponse",
  "model",
  "promptVersion",
  "providerRequestId",
]);

export function validatePublicViewState(value: unknown): PlanningValidationResult {
  const errors: string[] = [];
  visit(value, errors);
  return { ok: errors.length === 0, errors };
}

export function validatePlanningViewState(value: unknown): PlanningBusinessValidationResult {
  const schema = validatePlanningSchema("planning-view-state", value);
  const publicResult = validatePublicViewState(value);
  const messages = [...schema.errors, ...publicResult.errors];
  return {
    ok: messages.length === 0,
    issues: messages.map((message) => ({ code: "PUBLIC_VIEW_STATE_INVALID", path: "/", message })),
  };
}

function visit(value: unknown, errors: string[]): void {
  if (Array.isArray(value)) {
    value.forEach((item) => visit(item, errors));
    return;
  }

  if (typeof value !== "object" || value === null) {
    return;
  }

  for (const [field, child] of Object.entries(value)) {
    if (AI_DIAGNOSTIC_FIELDS.has(field)) {
      errors.push(`public view state contains AI diagnostic field: ${field}`);
    }
    visit(child, errors);
  }
}
