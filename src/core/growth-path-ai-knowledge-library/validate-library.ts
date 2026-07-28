import {
  GROWTH_PATH_AI_ALLOWED_INPUTS,
  GROWTH_PATH_AI_ALLOWED_OUTPUTS,
  GROWTH_PATH_AI_AUDIT_FIELDS,
  GROWTH_PATH_AI_FAILURE_STATUSES,
  GROWTH_PATH_AI_KNOWLEDGE,
  GROWTH_PATH_AI_PROHIBITIONS,
  GROWTH_PATH_AI_STAGE_EVIDENCE_BOUNDARIES,
} from "./library";
import type { GrowthPathAIKnowledgeLibraryValidation } from "./types";

type UnknownRecord = Record<string, unknown>;

export function validateGrowthPathAIKnowledgeLibrary(
  library: unknown = GROWTH_PATH_AI_KNOWLEDGE,
): GrowthPathAIKnowledgeLibraryValidation {
  try {
    return validate(library);
  } catch {
    return { ok: false, errors: ["validation failed: unsafe input"] };
  }
}

function validate(library: unknown): GrowthPathAIKnowledgeLibraryValidation {
  const errors: string[] = [];
  const root = expectRecord(library, "root", [
    "responsibility", "allowedInputs", "allowedOutputs", "limits", "stageSkeletonRequirements",
    "evidence", "uncertainty", "versioning", "audit", "failures", "prohibitions",
  ], errors);

  if (root === undefined) return { ok: false, errors };

  expectValue(root.responsibility, "goal_analysis", "responsibility", errors);
  expectValues(root.allowedInputs, GROWTH_PATH_AI_ALLOWED_INPUTS, "allowedInputs", errors, "the canonical input set");
  expectValues(root.allowedOutputs, GROWTH_PATH_AI_ALLOWED_OUTPUTS, "allowedOutputs", errors, "only goal_understanding, roadmap_summary, stage_skeletons");

  const limits = expectRecord(root.limits, "limits", ["stageCount", "summaryNodeCount"], errors);
  if (limits !== undefined) {
    expectRange(limits.stageCount, 3, 8, "limits.stageCount", errors);
    expectRange(limits.summaryNodeCount, 3, 6, "limits.summaryNodeCount", errors);
  }

  const stageRequirements = expectRecord(root.stageSkeletonRequirements, "stageSkeletonRequirements", ["requiredEvidenceBoundaries", "dependenciesRequired"], errors);
  if (stageRequirements !== undefined) {
    expectValues(stageRequirements.requiredEvidenceBoundaries, GROWTH_PATH_AI_STAGE_EVIDENCE_BOUNDARIES, "stageSkeletonRequirements.requiredEvidenceBoundaries", errors, "the canonical evidence boundaries", true);
    expectValue(stageRequirements.dependenciesRequired, true, "stageSkeletonRequirements.dependenciesRequired", errors);
  }

  const evidence = expectRecord(root.evidence, "evidence", ["sourceKinds", "claimsMustBeTraceable", "unsupportedClaimsForbidden", "missingContextMustBecomeWarning"], errors);
  if (evidence !== undefined) {
    expectValues(evidence.sourceKinds, GROWTH_PATH_AI_ALLOWED_INPUTS, "evidence.sourceKinds", errors, "the canonical input set");
    expectValue(evidence.claimsMustBeTraceable, true, "evidence.claimsMustBeTraceable", errors);
    expectValue(evidence.unsupportedClaimsForbidden, true, "evidence.unsupportedClaimsForbidden", errors);
    expectValue(evidence.missingContextMustBecomeWarning, true, "evidence.missingContextMustBecomeWarning", errors);
  }

  const uncertainty = expectRecord(root.uncertainty, "uncertainty", ["confidenceRange", "lowConfidenceThreshold", "lowConfidenceRequiresWarning", "candidateMayNotAssertCanonicalTruth"], errors);
  if (uncertainty !== undefined) {
    expectRange(uncertainty.confidenceRange, 0, 1, "uncertainty.confidenceRange", errors);
    expectValue(uncertainty.lowConfidenceThreshold, 0.6, "uncertainty.lowConfidenceThreshold", errors);
    expectValue(uncertainty.lowConfidenceRequiresWarning, true, "uncertainty.lowConfidenceRequiresWarning", errors);
    expectValue(uncertainty.candidateMayNotAssertCanonicalTruth, true, "uncertainty.candidateMayNotAssertCanonicalTruth", errors);
  }

  const versioning = expectRecord(root.versioning, "versioning", ["knowledgeVersion", "promptVersionRequired", "schemaVersionRequired", "modelIdentifierRequired"], errors);
  if (versioning !== undefined) {
    expectValue(versioning.knowledgeVersion, "1.0.0", "versioning.knowledgeVersion", errors);
    expectValue(versioning.promptVersionRequired, true, "versioning.promptVersionRequired", errors);
    expectValue(versioning.schemaVersionRequired, true, "versioning.schemaVersionRequired", errors);
    expectValue(versioning.modelIdentifierRequired, true, "versioning.modelIdentifierRequired", errors);
  }

  const audit = expectRecord(root.audit, "audit", ["requiredFields", "publicPresentationFields"], errors);
  if (audit !== undefined) {
    expectValues(audit.requiredFields, GROWTH_PATH_AI_AUDIT_FIELDS, "audit.requiredFields", errors, "the canonical audit fields");
    expectValues(audit.publicPresentationFields, [], "audit.publicPresentationFields", errors, "the canonical public presentation field set");
  }

  const failures = expectRecord(root.failures, "failures", ["terminalStatuses", "canonicalWriteAllowed", "preserveLastConfirmedAggregate", "retryRequiresNewRequestIdentity"], errors);
  if (failures !== undefined) {
    expectValues(failures.terminalStatuses, GROWTH_PATH_AI_FAILURE_STATUSES, "failures.terminalStatuses", errors, "the canonical failure status set");
    expectValue(failures.canonicalWriteAllowed, false, "failures.canonicalWriteAllowed", errors);
    expectValue(failures.preserveLastConfirmedAggregate, true, "failures.preserveLastConfirmedAggregate", errors);
    expectValue(failures.retryRequiresNewRequestIdentity, true, "failures.retryRequiresNewRequestIdentity", errors);
  }

  expectValues(root.prohibitions, GROWTH_PATH_AI_PROHIBITIONS, "prohibitions", errors, "the canonical prohibitions");
  return { ok: errors.length === 0, errors };
}

function expectRecord(value: unknown, path: string, allowedKeys: readonly string[], errors: string[]): UnknownRecord | undefined {
  if (value === null || typeof value !== "object" || Array.isArray(value)) {
    errors.push(`${path} must be an object`);
    return undefined;
  }
  const record = value as UnknownRecord;
  const ownKeys = Reflect.ownKeys(record);
  for (const key of ownKeys) {
    if (typeof key !== "string" || !allowedKeys.includes(key)) {
      errors.push(`unknown key ${path}.${String(key)}`);
      continue;
    }
    const descriptor = Reflect.getOwnPropertyDescriptor(record, key);
    if (descriptor === undefined || !("value" in descriptor)) {
      errors.push(`${path}.${key} must be a data property`);
    }
  }
  for (const key of allowedKeys) {
    if (Reflect.getOwnPropertyDescriptor(record, key) === undefined) errors.push(`${path}.${key} is required`);
  }
  return record;
}

function expectRange(value: unknown, min: number, max: number, path: string, errors: string[]): void {
  const range = expectRecord(value, path, ["min", "max"], errors);
  if (range === undefined) return;
  expectValue(range.min, min, `${path}.min`, errors);
  expectValue(range.max, max, `${path}.max`, errors);
}

function expectValue(actual: unknown, expected: string | number | boolean, path: string, errors: string[]): void {
  if (actual !== expected) errors.push(`${path} must be ${String(expected)}`);
}

function expectValues(actual: unknown, expected: readonly string[], path: string, errors: string[], description: string, ordered = false): void {
  if (!Array.isArray(actual)) {
    errors.push(`${path} must contain ${description}`);
    return;
  }
  const lengthDescriptor = Reflect.getOwnPropertyDescriptor(actual, "length");
  const length = lengthDescriptor !== undefined && "value" in lengthDescriptor
    ? lengthDescriptor.value
    : undefined;
  if (typeof length !== "number" || length !== expected.length) {
    errors.push(`${path} must contain ${description}`);
    return;
  }
  const expectedKeys = new Set<string>(["length"]);
  for (let index = 0; index < length; index += 1) expectedKeys.add(String(index));
  const ownKeys = Reflect.ownKeys(actual);
  if (ownKeys.length !== expectedKeys.size || ownKeys.some((key) => typeof key !== "string" || !expectedKeys.has(key))) {
    errors.push(`${path} must contain ${description}`);
    return;
  }
  const values: string[] = [];
  for (let index = 0; index < length; index += 1) {
    const descriptor = Reflect.getOwnPropertyDescriptor(actual, String(index));
    if (descriptor === undefined || !("value" in descriptor) || typeof descriptor.value !== "string") {
      errors.push(`${path} must contain ${description}`);
      return;
    }
    values.push(descriptor.value);
  }
  let matches = true;
  if (ordered) {
    for (let index = 0; index < length; index += 1) {
      if (values[index] !== expected[index]) matches = false;
    }
  } else {
    const seen = new Set<string>();
    for (const value of values) seen.add(value);
    if (seen.size !== expected.length) matches = false;
    for (const expectedValue of expected) {
      if (!seen.has(expectedValue)) matches = false;
    }
  }
  if (!matches) errors.push(`${path} must contain ${description}`);
}
