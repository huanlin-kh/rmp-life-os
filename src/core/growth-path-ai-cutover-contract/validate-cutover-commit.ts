import { validatePlanningAICandidate } from "../planning-contract";
import { validateGrowthPathAIResponse } from "../growth-path-ai-contract";
import { GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS } from "./permissions";
import type { GrowthPathAICutoverExpectedContext, GrowthPathAICutoverIssue, GrowthPathAICutoverIssueCode, GrowthPathAICutoverValidationResult } from "./types";

const allowedFields = new Set<string>(GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS);
const auditStringFields = ["knowledgeVersion", "promptVersion", "outputSchemaVersion", "modelIdentifier", "startedAt", "completedAt", "rawResponse"] as const;

export function validateGrowthPathAICutoverCommit(value: unknown, expected: GrowthPathAICutoverExpectedContext): GrowthPathAICutoverValidationResult {
  const issues: GrowthPathAICutoverIssue[] = [];
  if (!isRecord(value)) return result([issue("INVALID_ENVELOPE", "/", "commit envelope must be an object")]);
  for (const field of Object.keys(value)) if (!allowedFields.has(field)) issues.push(issue("UNKNOWN_COMMIT_FIELD", `/${field}`, `commit field is not allowed: ${field}`));
  if (!exactKeys(value, allowedFields)) issues.push(issue("INVALID_ENVELOPE", "/", "commit envelope must contain the exact canonical field set"));
  if (value.schemaVersion !== "1.0.0" || value.responsibility !== "goal_analysis") issues.push(issue("INVALID_ENVELOPE", "/", "schemaVersion and responsibility must match the cutover contract"));
  if (!isVisibleIdentifier(value.goalId) || !isVisibleIdentifier(value.generationId) || !isVisibleIdentifier(value.requestFingerprint)) {
    issues.push(issue("INVALID_ENVELOPE", "/", "commit identifiers must be canonical visible identifiers"));
  }
  if (!Number.isSafeInteger(value.expectedAggregateVersion) || (value.expectedAggregateVersion as number) < 0) {
    issues.push(issue("INVALID_ENVELOPE", "/expectedAggregateVersion", "aggregate version must be a non-negative safe integer"));
  }
  compare(value.goalId, expected.goalId, "STALE_GOAL", "/goalId", issues);
  compare(value.expectedAggregateVersion, expected.aggregateVersion, "STALE_AGGREGATE_VERSION", "/expectedAggregateVersion", issues);
  compare(value.generationId, expected.generationId, "STALE_GENERATION_ID", "/generationId", issues);
  compare(value.requestFingerprint, expected.requestFingerprint, "STALE_REQUEST_FINGERPRINT", "/requestFingerprint", issues);
  if (!validatePlanningAICandidate(value.candidate).ok) issues.push(issue("INVALID_CANDIDATE", "/candidate", "candidate violates the frozen Planning contract"));
  validateAudit(value.audit, issues);
  if (!validatesAsCanonicalResponse(value)) issues.push(issue("AUDIT_INCOMPLETE", "/audit", "candidate and audit must form one canonical validated response"));
  return result(issues);
}
function validateAudit(value: unknown, issues: GrowthPathAICutoverIssue[]): void {
  if (!isRecord(value)) { issues.push(issue("AUDIT_INCOMPLETE", "/audit", "generation audit must be an object")); return; }
  const missingString = auditStringFields.some((field) => typeof value[field] !== "string" || !hasVisibleText(value[field]));
  const providerRequestValid = value.providerRequestId === null || (typeof value.providerRequestId === "string" && isVisibleIdentifier(value.providerRequestId));
  const latencyValid = Number.isSafeInteger(value.latencyMilliseconds) && (value.latencyMilliseconds as number) >= 0;
  if (missingString || !providerRequestValid || !latencyValid || !isRecord(value.validationResult)) { issues.push(issue("AUDIT_INCOMPLETE", "/audit", "generation audit is incomplete")); return; }
  const validation = value.validationResult;
  if (validation.ok !== true || !Array.isArray(validation.errors) || validation.errors.length > 0) issues.push(issue("GENERATION_NOT_VALIDATED", "/audit/validationResult", "only a successfully validated generation may commit"));
}
function compare(actual: unknown, expected: unknown, code: GrowthPathAICutoverIssueCode, path: string, issues: GrowthPathAICutoverIssue[]): void { if (actual !== expected) issues.push(issue(code, path, "commit context is stale")); }
function result(issues: GrowthPathAICutoverIssue[]): GrowthPathAICutoverValidationResult { return { ok: issues.length === 0, issues }; }
function issue(code: GrowthPathAICutoverIssueCode, path: string, message: string): GrowthPathAICutoverIssue { return { code, path, message }; }
function isRecord(value: unknown): value is Record<string, unknown> { return typeof value === "object" && value !== null && !Array.isArray(value); }
function exactKeys(value: Record<string, unknown>, expected: ReadonlySet<string>): boolean { return Object.keys(value).length === expected.size && Object.keys(value).every((key) => expected.has(key)); }
function isVisibleIdentifier(value: unknown): value is string { return typeof value === "string" && value.length > 0 && !/[\s\p{Cc}\p{Default_Ignorable_Code_Point}\u3164\uFFA0]/u.test(value); }
function hasVisibleText(value: unknown): value is string {
  return typeof value === "string"
    && !/\p{Cc}/u.test(value)
    && /[^\s\p{Cc}\p{Default_Ignorable_Code_Point}\u3164\uFFA0]/u.test(value);
}
function validatesAsCanonicalResponse(value: Record<string, unknown>): boolean {
  try {
    return validateGrowthPathAIResponse(structuredClone({
      schemaVersion: value.schemaVersion,
      requestId: value.generationId,
      generationId: value.generationId,
      requestFingerprint: value.requestFingerprint,
      responsibility: value.responsibility,
      candidate: value.candidate,
      audit: value.audit,
    })).ok;
  } catch {
    return false;
  }
}
