import type {
  GrowthPathAIAuditField,
  GrowthPathAIAllowedOutput,
  GrowthPathAIEvidenceSourceKind,
  GrowthPathAIFailureStatus,
  GrowthPathAIKnowledgeLibrary,
  GrowthPathAIProhibition,
  GrowthPathAIStageEvidenceBoundary,
} from "./types";

function deepFreeze<T>(value: T): T {
  if (value !== null && typeof value === "object" && !Object.isFrozen(value)) {
    for (const nestedValue of Object.values(value as Record<string, unknown>)) {
      deepFreeze(nestedValue);
    }
    Object.freeze(value);
  }
  return value;
}

export const GROWTH_PATH_AI_ALLOWED_INPUTS = deepFreeze([
  "user_goal",
  "deadline",
  "user_context",
] as const satisfies readonly GrowthPathAIEvidenceSourceKind[]);

export const GROWTH_PATH_AI_ALLOWED_OUTPUTS = deepFreeze([
  "goal_understanding",
  "roadmap_summary",
  "stage_skeletons",
] as const satisfies readonly GrowthPathAIAllowedOutput[]);

export const GROWTH_PATH_AI_STAGE_EVIDENCE_BOUNDARIES = deepFreeze([
  "entry_evidence",
  "completion_evidence",
] as const satisfies readonly GrowthPathAIStageEvidenceBoundary[]);

export const GROWTH_PATH_AI_FAILURE_STATUSES = deepFreeze([
  "timeout",
  "malformed",
  "invalid",
  "stale",
  "provider_failed",
] as const satisfies readonly GrowthPathAIFailureStatus[]);

export const GROWTH_PATH_AI_AUDIT_FIELDS = deepFreeze([
  "generation_id",
  "request_id",
  "request_fingerprint",
  "knowledge_version",
  "prompt_version",
  "schema_version",
  "model_identifier",
  "started_at",
  "completed_at",
  "latency_milliseconds",
  "raw_response",
  "validation_result",
] as const satisfies readonly GrowthPathAIAuditField[]);

export const GROWTH_PATH_AI_PROHIBITIONS = deepFreeze([
  "positioning_generation",
  "quest_generation",
  "milestone_generation",
  "step_generation",
  "today_action_generation",
  "dynamic_replanning",
  "m7",
  "personal_evolution_runtime",
  "direct_aggregate_write",
  "direct_event_publish",
  "direct_route_advance",
  "ui_provider_access",
  "engine",
  "provider_invocation",
  "persistence",
] as const satisfies readonly GrowthPathAIProhibition[]);

export const GROWTH_PATH_AI_KNOWLEDGE = deepFreeze({
  responsibility: "goal_analysis",
  allowedInputs: GROWTH_PATH_AI_ALLOWED_INPUTS,
  allowedOutputs: GROWTH_PATH_AI_ALLOWED_OUTPUTS,
  limits: {
    stageCount: { min: 3, max: 8 },
    summaryNodeCount: { min: 3, max: 6 },
  },
  stageSkeletonRequirements: {
    requiredEvidenceBoundaries: GROWTH_PATH_AI_STAGE_EVIDENCE_BOUNDARIES,
    dependenciesRequired: true,
  },
  evidence: {
    sourceKinds: GROWTH_PATH_AI_ALLOWED_INPUTS,
    claimsMustBeTraceable: true,
    unsupportedClaimsForbidden: true,
    missingContextMustBecomeWarning: true,
  },
  uncertainty: {
    confidenceRange: { min: 0, max: 1 },
    lowConfidenceThreshold: 0.6,
    lowConfidenceRequiresWarning: true,
    candidateMayNotAssertCanonicalTruth: true,
  },
  versioning: {
    knowledgeVersion: "1.0.0",
    promptVersionRequired: true,
    schemaVersionRequired: true,
    modelIdentifierRequired: true,
  },
  audit: {
    requiredFields: GROWTH_PATH_AI_AUDIT_FIELDS,
    publicPresentationFields: [],
  },
  failures: {
    terminalStatuses: GROWTH_PATH_AI_FAILURE_STATUSES,
    canonicalWriteAllowed: false,
    preserveLastConfirmedAggregate: true,
    retryRequiresNewRequestIdentity: true,
  },
  prohibitions: GROWTH_PATH_AI_PROHIBITIONS,
} as const satisfies GrowthPathAIKnowledgeLibrary);
