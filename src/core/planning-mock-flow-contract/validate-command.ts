import type {
  PlanningMockValidationIssue,
  PlanningMockValidationResult,
} from "./types";
import { validatePlanningMockFlowSchema } from "./validate-schema";

export function validatePlanningMockFlowCommand(value: unknown): PlanningMockValidationResult {
  const issues: PlanningMockValidationIssue[] = [];
  const schema = validatePlanningMockFlowSchema("command", value);
  issues.push(
    ...schema.errors.map((message) => issue("SCHEMA_VALIDATION", "/", message)),
  );

  collectEmptyIDs(value, "/", issues);
  if (isRecord(value) && value.type === "add_step_to_today" && !nonEmpty(value.commandId)) {
    issues.push(issue("IDEMPOTENCY_REQUIRED", "/commandId", "Today command requires a command ID"));
  }

  return { ok: issues.length === 0, issues };
}

function collectEmptyIDs(
  value: unknown,
  path: string,
  issues: PlanningMockValidationIssue[],
): void {
  if (Array.isArray(value)) {
    value.forEach((item, index) => collectEmptyIDs(item, `${path}/${index}`, issues));
    return;
  }
  if (!isRecord(value)) return;

  for (const [key, child] of Object.entries(value)) {
    const childPath = `${path === "/" ? "" : path}/${key}`;
    if ((key === "id" || key.endsWith("Id")) && child === "") {
      issues.push(issue("EMPTY_ID", childPath, `${key} must not be empty`));
    }
    collectEmptyIDs(child, childPath, issues);
  }
}

function issue(
  code: PlanningMockValidationIssue["code"],
  path: string,
  message: string,
): PlanningMockValidationIssue {
  return { code, path, message };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function nonEmpty(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}
