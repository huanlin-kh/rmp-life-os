export type GrowthPathAIResponsibility =
  | "goal_analysis"
  | "positioning_generation"
  | "quest_generation"
  | "milestone_generation"
  | "step_generation";

export type GrowthPathAIAllowedOutput =
  | "goal_understanding"
  | "roadmap_summary"
  | "stage_skeletons";

export type GrowthPathAIStageEvidenceBoundary =
  | "entry_evidence"
  | "completion_evidence";

export type GrowthPathAIProhibition =
  | "positioning_generation"
  | "quest_generation"
  | "milestone_generation"
  | "step_generation"
  | "today_action_generation"
  | "dynamic_replanning"
  | "m7"
  | "personal_evolution_runtime"
  | "direct_aggregate_write"
  | "direct_event_publish"
  | "direct_route_advance"
  | "ui_provider_access"
  | "engine"
  | "provider_invocation"
  | "persistence";

export type GrowthPathAIEvidenceSourceKind =
  | "user_goal"
  | "deadline"
  | "user_context";

export type GrowthPathAIFailureStatus =
  | "timeout"
  | "malformed"
  | "invalid"
  | "stale"
  | "provider_failed";

export type GrowthPathAIAuditField =
  | "generation_id"
  | "request_id"
  | "request_fingerprint"
  | "knowledge_version"
  | "prompt_version"
  | "schema_version"
  | "model_identifier"
  | "started_at"
  | "completed_at"
  | "latency_milliseconds"
  | "raw_response"
  | "validation_result";

export interface GrowthPathAIKnowledgeLibrary {
  readonly responsibility: GrowthPathAIResponsibility;
  readonly allowedInputs: readonly GrowthPathAIEvidenceSourceKind[];
  readonly allowedOutputs: readonly GrowthPathAIAllowedOutput[];
  readonly limits: {
    readonly stageCount: { readonly min: number; readonly max: number };
    readonly summaryNodeCount: { readonly min: number; readonly max: number };
  };
  readonly stageSkeletonRequirements: {
    readonly requiredEvidenceBoundaries: readonly GrowthPathAIStageEvidenceBoundary[];
    readonly dependenciesRequired: boolean;
  };
  readonly evidence: {
    readonly sourceKinds: readonly GrowthPathAIEvidenceSourceKind[];
    readonly claimsMustBeTraceable: boolean;
    readonly unsupportedClaimsForbidden: boolean;
    readonly missingContextMustBecomeWarning: boolean;
  };
  readonly uncertainty: {
    readonly confidenceRange: { readonly min: number; readonly max: number };
    readonly lowConfidenceThreshold: number;
    readonly lowConfidenceRequiresWarning: boolean;
    readonly candidateMayNotAssertCanonicalTruth: boolean;
  };
  readonly versioning: {
    readonly knowledgeVersion: string;
    readonly promptVersionRequired: boolean;
    readonly schemaVersionRequired: boolean;
    readonly modelIdentifierRequired: boolean;
  };
  readonly audit: {
    readonly requiredFields: readonly GrowthPathAIAuditField[];
    readonly publicPresentationFields: readonly GrowthPathAIAuditField[];
  };
  readonly failures: {
    readonly terminalStatuses: readonly GrowthPathAIFailureStatus[];
    readonly canonicalWriteAllowed: boolean;
    readonly preserveLastConfirmedAggregate: boolean;
    readonly retryRequiresNewRequestIdentity: boolean;
  };
  readonly prohibitions: readonly GrowthPathAIProhibition[];
}

export interface GrowthPathAIKnowledgeLibraryValidation {
  readonly ok: boolean;
  readonly errors: readonly string[];
}
