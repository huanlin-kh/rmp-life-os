import { validatePlanningAICandidate } from "../planning-contract";
import { GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS } from "./permissions";
import type { GrowthPathAICutoverExpectedContext, GrowthPathAICutoverIssue, GrowthPathAICutoverIssueCode, GrowthPathAICutoverValidationResult } from "./types";

const allowedFields = new Set<string>(GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS);
const auditStringFields = ["knowledgeVersion", "promptVersion", "outputSchemaVersion", "modelIdentifier", "startedAt", "completedAt", "rawResponse"] as const;

export function validateGrowthPathAICutoverCommit(value: unknown, expected: GrowthPathAICutoverExpectedContext): GrowthPathAICutoverValidationResult {
  const issues: GrowthPathAICutoverIssue[] = [];
  if (!isRecord(value)) return result([issue("INVALID_ENVELOPE", "/", "commit envelope must be an object")]);
  for (const field of Object.keys(value)) if (!allowedFields.has(field)) issues.push(issue("UNKNOWN_COMMIT_FIELD", `/${field}`, `commit field is not allowed: ${field}`));
  if (value.schemaVersion !== "1.0.0" || value.responsibility !== "goal_analysis") issues.push(issue("INVALID_ENVELOPE", "/", "schemaVersion and responsibility must match the cutover contract"));
  compare(value.goalId, expected.goalId, "STALE_GOAL", "/goalId", issues);
  compare(value.expectedAggregateVersion, expected.aggregateVersion, "STALE_AGGREGATE_VERSION", "/expectedAggregateVersion", issues);
  compare(value.generationId, expected.generationId, "STALE_GENERATION_ID", "/generationId", issues);
  compare(value.requestFingerprint, expected.requestFingerprint, "STALE_REQUEST_FINGERPRINT", "/requestFingerprint", issues);
  if (!validatePlanningAICandidate(value.candidate).ok) issues.push(issue("INVALID_CANDIDATE", "/candidate", "candidate violates the frozen Planning contract"));
  validateAudit(value.audit, issues);
  return result(issues);
}
function validateAudit(value: unknown, issues: GrowthPathAICutoverIssue[]): void {
  if (!isRecord(value)) { issues.push(issue("AUDIT_INCOMPLETE", "/audit", "generation audit must be an object")); return; }
  const missingString = auditStringFields.some((field) => typeof value[field] !== "string" || value[field].length === 0);
  const providerRequestValid = value.providerRequestId === null || (typeof value.providerRequestId === "string" && value.providerRequestId.length > 0);
  const latencyValid = Number.isInteger(value.latencyMilliseconds) && (value.latencyMilliseconds as number) >= 0;
  if (missingString || !providerRequestValid || !latencyValid || !isRecord(value.validationResult)) { issues.push(issue("AUDIT_INCOMPLETE", "/audit", "generation audit is incomplete")); return; }
  const validation = value.validationResult;
  if (validation.ok !== true || !Array.isArray(validation.errors) || validation.errors.length > 0) issues.push(issue("GENERATION_NOT_VALIDATED", "/audit/validationResult", "only a successfully validated generation may commit"));
}
function compare(actual: unknown, expected: unknown, code: GrowthPathAICutoverIssueCode, path: string, issues: GrowthPathAICutoverIssue[]): void { if (actual !== expected) issues.push(issue(code, path, "commit context is stale")); }
function result(issues: GrowthPathAICutoverIssue[]): GrowthPathAICutoverValidationResult { return { ok: issues.length === 0, issues }; }
function issue(code: GrowthPathAICutoverIssueCode, path: string, message: string): GrowthPathAICutoverIssue { return { code, path, message }; }
function isRecord(value: unknown): value is Record<string, unknown> { return typeof value === "object" && value !== null && !Array.isArray(value); }
