import type {
  PlanningMockValidationIssue,
  PlanningMockValidationResult,
} from "./types";
import { validatePlanningMockFlowSchema } from "./validate-schema";

const PUBLIC_DIAGNOSTIC_FIELDS = new Set([
  "rawResponse",
  "rawResult",
  "model",
  "provider",
  "providerRequestId",
  "promptVersion",
  "validationResult",
  "validationDiagnostics",
  "repository",
  "repositoryHandle",
  "storageHandle",
]);

export function validatePlanningMockFlowViewState(value: unknown): PlanningMockValidationResult {
  const issues: PlanningMockValidationIssue[] = [];
  const schema = validatePlanningMockFlowSchema("view-state", value);
  issues.push(
    ...schema.errors.map((message) => issue("SCHEMA_VALIDATION", "/", message)),
  );

  if (isRecord(value)) {
    const presentation = value.presentation;
    if (
      isRecord(presentation) &&
      typeof value.route === "string" &&
      presentation.route !== value.route
    ) {
      issues.push(
        issue(
          "ROUTE_PRESENTATION_MISMATCH",
          "/presentation/route",
          "presentation route must match the view-state route",
        ),
      );
    }
  }

  inspectPublicValue(value, "/", issues);
  return { ok: issues.length === 0, issues };
}

function inspectPublicValue(
  value: unknown,
  path: string,
  issues: PlanningMockValidationIssue[],
): void {
  if (typeof value === "string" && isAbsolutePath(value)) {
    issues.push(issue("ABSOLUTE_PATH", path, "public state must not expose an absolute path"));
    return;
  }
  if (Array.isArray(value)) {
    value.forEach((item, index) => inspectPublicValue(item, `${path}/${index}`, issues));
    return;
  }
  if (!isRecord(value)) return;

  for (const [key, child] of Object.entries(value)) {
    const childPath = `${path === "/" ? "" : path}/${key}`;
    if (PUBLIC_DIAGNOSTIC_FIELDS.has(key)) {
      issues.push(issue("PUBLIC_DIAGNOSTIC", childPath, `${key} is not public`));
    }
    inspectPublicValue(child, childPath, issues);
  }
}

function isAbsolutePath(value: string): boolean {
  return value.startsWith("/") || /^[A-Za-z]:[\\/]/.test(value);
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
