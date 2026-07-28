import {
  GROWTH_PATH_AI_ALLOWED_INPUTS,
  GROWTH_PATH_AI_ALLOWED_OUTPUTS,
  GROWTH_PATH_AI_AUDIT_FIELDS,
  GROWTH_PATH_AI_FAILURE_STATUSES,
  GROWTH_PATH_AI_KNOWLEDGE,
  GROWTH_PATH_AI_PROHIBITIONS,
  GROWTH_PATH_AI_STAGE_EVIDENCE_BOUNDARIES,
} from "./library";
import type {
  GrowthPathAIKnowledgeLibrary,
  GrowthPathAIKnowledgeLibraryValidation,
} from "./types";

export function validateGrowthPathAIKnowledgeLibrary(
  library: GrowthPathAIKnowledgeLibrary = GROWTH_PATH_AI_KNOWLEDGE,
): GrowthPathAIKnowledgeLibraryValidation {
  const errors: string[] = [];

  expectValue(library.responsibility, "goal_analysis", "responsibility", errors);
  expectValues(library.allowedInputs, GROWTH_PATH_AI_ALLOWED_INPUTS, "allowedInputs", errors);
  expectValues(
    library.allowedOutputs,
    GROWTH_PATH_AI_ALLOWED_OUTPUTS,
    "allowedOutputs",
    errors,
    "only goal_understanding, roadmap_summary, stage_skeletons",
  );
  expectRange(library.limits.stageCount, 3, 8, "limits.stageCount", errors);
  expectRange(library.limits.summaryNodeCount, 3, 6, "limits.summaryNodeCount", errors);
  expectValues(
    library.stageSkeletonRequirements.requiredEvidenceBoundaries,
    GROWTH_PATH_AI_STAGE_EVIDENCE_BOUNDARIES,
    "stageSkeletonRequirements.requiredEvidenceBoundaries",
    errors,
    "the canonical evidence boundaries",
  );
  expectValue(
    library.stageSkeletonRequirements.dependenciesRequired,
    true,
    "stageSkeletonRequirements.dependenciesRequired",
    errors,
  );

  expectValues(library.evidence.sourceKinds, GROWTH_PATH_AI_ALLOWED_INPUTS, "evidence.sourceKinds", errors);
  expectValue(library.evidence.claimsMustBeTraceable, true, "evidence.claimsMustBeTraceable", errors);
  expectValue(library.evidence.unsupportedClaimsForbidden, true, "evidence.unsupportedClaimsForbidden", errors);
  expectValue(library.evidence.missingContextMustBecomeWarning, true, "evidence.missingContextMustBecomeWarning", errors);

  expectRange(library.uncertainty.confidenceRange, 0, 1, "uncertainty.confidenceRange", errors);
  expectValue(library.uncertainty.lowConfidenceThreshold, 0.6, "uncertainty.lowConfidenceThreshold", errors);
  expectValue(library.uncertainty.lowConfidenceRequiresWarning, true, "uncertainty.lowConfidenceRequiresWarning", errors);
  expectValue(library.uncertainty.candidateMayNotAssertCanonicalTruth, true, "uncertainty.candidateMayNotAssertCanonicalTruth", errors);

  expectValue(library.versioning.knowledgeVersion, "1.0.0", "versioning.knowledgeVersion", errors);
  expectValue(library.versioning.promptVersionRequired, true, "versioning.promptVersionRequired", errors);
  expectValue(library.versioning.schemaVersionRequired, true, "versioning.schemaVersionRequired", errors);
  expectValue(library.versioning.modelIdentifierRequired, true, "versioning.modelIdentifierRequired", errors);

  expectValues(
    library.audit.requiredFields,
    GROWTH_PATH_AI_AUDIT_FIELDS,
    "audit.requiredFields",
    errors,
    "the canonical audit fields",
  );
  expectValues(library.audit.publicPresentationFields, [], "audit.publicPresentationFields", errors);

  expectValues(library.failures.terminalStatuses, GROWTH_PATH_AI_FAILURE_STATUSES, "failures.terminalStatuses", errors);
  expectValue(library.failures.canonicalWriteAllowed, false, "failures.canonicalWriteAllowed", errors);
  expectValue(library.failures.preserveLastConfirmedAggregate, true, "failures.preserveLastConfirmedAggregate", errors);
  expectValue(library.failures.retryRequiresNewRequestIdentity, true, "failures.retryRequiresNewRequestIdentity", errors);

  expectValues(
    library.prohibitions,
    GROWTH_PATH_AI_PROHIBITIONS,
    "prohibitions",
    errors,
    "the canonical prohibitions",
  );

  return { ok: errors.length === 0, errors };
}

function expectRange(
  actual: { readonly min: number; readonly max: number },
  min: number,
  max: number,
  path: string,
  errors: string[],
): void {
  expectValue(actual.min, min, `${path}.min`, errors);
  expectValue(actual.max, max, `${path}.max`, errors);
}

function expectValue(
  actual: string | number | boolean,
  expected: string | number | boolean,
  path: string,
  errors: string[],
): void {
  if (actual !== expected) {
    errors.push(`${path} must be ${String(expected)}`);
  }
}

function expectValues(
  actual: readonly string[],
  expected: readonly string[],
  path: string,
  errors: string[],
  description = JSON.stringify(expected),
): void {
  if (
    actual.length !== expected.length ||
    actual.some((value, index) => value !== expected[index])
  ) {
    errors.push(`${path} must contain ${description}`);
  }
}
