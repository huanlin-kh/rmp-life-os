import { validatePlanningAICandidate } from "../planning-contract";
import { validateGrowthPathAIResponse } from "../growth-path-ai-contract";
import { GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS } from "./permissions";
import type { GrowthPathAICutoverExpectedContext, GrowthPathAICutoverIssue, GrowthPathAICutoverIssueCode, GrowthPathAICutoverValidationResult } from "./types";

const allowedFields = new Set<string>(GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS);
const expectedContextFields = new Set(["goalId", "aggregateVersion", "generationId", "requestFingerprint"]);
const auditStringFields = ["knowledgeVersion", "promptVersion", "outputSchemaVersion", "modelIdentifier", "startedAt", "completedAt", "rawResponse"] as const;
export const GROWTH_PATH_AI_CUTOVER_MAX_CANONICAL_SNAPSHOT_DEPTH = 128;

export function validateGrowthPathAICutoverCommit(value: unknown, expected: GrowthPathAICutoverExpectedContext): GrowthPathAICutoverValidationResult {
  try {
    const safeValue = canonicalJSONSnapshot(value);
    const safeExpected = canonicalJSONSnapshot(expected);
    const issues: GrowthPathAICutoverIssue[] = [];
    if (!isRecord(safeValue) || !isRecord(safeExpected) || !exactKeys(safeExpected, expectedContextFields)) {
      return result([issue("INVALID_ENVELOPE", "/", "commit envelope and expected context must be canonical objects")]);
    }
    for (const field of Object.keys(safeValue)) if (!allowedFields.has(field)) issues.push(issue("UNKNOWN_COMMIT_FIELD", `/${field}`, `commit field is not allowed: ${field}`));
    if (!exactKeys(safeValue, allowedFields)) issues.push(issue("INVALID_ENVELOPE", "/", "commit envelope must contain the exact canonical field set"));
    if (safeValue.schemaVersion !== "1.0.0" || safeValue.responsibility !== "goal_analysis") issues.push(issue("INVALID_ENVELOPE", "/", "schemaVersion and responsibility must match the cutover contract"));
    if (!isVisibleIdentifier(safeValue.goalId) || !isVisibleIdentifier(safeValue.generationId) || !isVisibleIdentifier(safeValue.requestFingerprint)) {
      issues.push(issue("INVALID_ENVELOPE", "/", "commit identifiers must be canonical visible identifiers"));
    }
    if (!Number.isSafeInteger(safeValue.expectedAggregateVersion) || (safeValue.expectedAggregateVersion as number) < 0) {
      issues.push(issue("INVALID_ENVELOPE", "/expectedAggregateVersion", "aggregate version must be a non-negative safe integer"));
    }
    compare(safeValue.goalId, safeExpected.goalId, "STALE_GOAL", "/goalId", issues);
    compare(safeValue.expectedAggregateVersion, safeExpected.aggregateVersion, "STALE_AGGREGATE_VERSION", "/expectedAggregateVersion", issues);
    compare(safeValue.generationId, safeExpected.generationId, "STALE_GENERATION_ID", "/generationId", issues);
    compare(safeValue.requestFingerprint, safeExpected.requestFingerprint, "STALE_REQUEST_FINGERPRINT", "/requestFingerprint", issues);
    if (!validatePlanningAICandidate(safeValue.candidate).ok) issues.push(issue("INVALID_CANDIDATE", "/candidate", "candidate violates the frozen Planning contract"));
    validateAudit(safeValue.audit, issues);
    if (!validatesAsCanonicalResponse(safeValue)) issues.push(issue("AUDIT_INCOMPLETE", "/audit", "candidate and audit must form one canonical validated response"));
    return result(issues);
  } catch {
    return result([issue("INVALID_ENVELOPE", "/", "commit envelope and expected context must be canonical JSON values")]);
  }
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
  return validateGrowthPathAIResponse({
    schemaVersion: value.schemaVersion,
    requestId: value.generationId,
    generationId: value.generationId,
    requestFingerprint: value.requestFingerprint,
    responsibility: value.responsibility,
    candidate: value.candidate,
    audit: value.audit,
  }).ok;
}

function canonicalJSONSnapshot(value: unknown, ancestors = new WeakSet<object>(), depth = 0): unknown {
  if (depth > GROWTH_PATH_AI_CUTOVER_MAX_CANONICAL_SNAPSHOT_DEPTH) throw new TypeError("canonical JSON nesting is too deep");
  if (value === null || typeof value === "string" || typeof value === "boolean") return value;
  if (typeof value === "number") {
    if (!Number.isFinite(value)) throw new TypeError("non-finite JSON number");
    return value;
  }
  if (typeof value !== "object") throw new TypeError("non-JSON value");
  if (ancestors.has(value)) throw new TypeError("cyclic JSON value");
  ancestors.add(value);
  try {
    const prototype = Object.getPrototypeOf(value);
    const keys = Reflect.ownKeys(value);
    if (Array.isArray(value)) {
      if (prototype !== Array.prototype || keys.some((key) => typeof key === "symbol")) throw new TypeError("non-canonical array");
      const lengthDescriptor = Object.getOwnPropertyDescriptor(value, "length");
      if (!lengthDescriptor || !("value" in lengthDescriptor) || !Number.isSafeInteger(lengthDescriptor.value) || lengthDescriptor.value < 0) {
        throw new TypeError("invalid array length");
      }
      const length = lengthDescriptor.value as number;
      if (keys.length !== length + 1) throw new TypeError("sparse or decorated array");
      const snapshot: unknown[] = [];
      for (let index = 0; index < length; index += 1) {
        const descriptor = Object.getOwnPropertyDescriptor(value, String(index));
        if (!descriptor || !("value" in descriptor) || !descriptor.enumerable) throw new TypeError("sparse or accessor array");
        snapshot.push(canonicalJSONSnapshot(descriptor.value, ancestors, depth + 1));
      }
      return snapshot;
    }
    if (prototype !== Object.prototype || keys.some((key) => typeof key === "symbol")) throw new TypeError("non-canonical object");
    const snapshot: Record<string, unknown> = {};
    for (const key of keys) {
      if (typeof key !== "string") throw new TypeError("symbol key");
      const descriptor = Object.getOwnPropertyDescriptor(value, key);
      if (!descriptor || !("value" in descriptor) || !descriptor.enumerable) throw new TypeError("accessor or hidden property");
      Object.defineProperty(snapshot, key, {
        value: canonicalJSONSnapshot(descriptor.value, ancestors, depth + 1),
        enumerable: true,
        configurable: true,
        writable: true,
      });
    }
    return snapshot;
  } finally {
    ancestors.delete(value);
  }
}
