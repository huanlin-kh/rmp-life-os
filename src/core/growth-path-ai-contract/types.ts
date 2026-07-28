import type { GoalAnalysisCandidate } from "../planning-contract";

export interface GrowthPathAIValidationResult {
  readonly ok: boolean;
  readonly errors: readonly string[];
}

export interface GrowthPathAIRequest {
  readonly schemaVersion: "1.0.0";
  readonly requestId: string;
  readonly generationId: string;
  readonly aggregateId: string;
  readonly expectedAggregateVersion: number;
  readonly requestFingerprint: string;
  readonly knowledgeVersion: "1.0.0";
  readonly promptVersion: string;
  readonly outputSchemaVersion: "1.0.0";
  readonly input: { readonly goalText: string; readonly deadline: string; readonly optionalContext: string | null };
}

export interface GrowthPathAIGenerationAudit {
  readonly knowledgeVersion: "1.0.0";
  readonly promptVersion: string;
  readonly outputSchemaVersion: "1.0.0";
  readonly modelIdentifier: string;
  readonly providerRequestId: string | null;
  readonly startedAt: string;
  readonly completedAt: string;
  readonly latencyMilliseconds: number;
  readonly rawResponse: string;
  readonly validationResult: GrowthPathAIValidationResult;
}

export interface GrowthPathAIResponse {
  readonly schemaVersion: "1.0.0";
  readonly requestId: string;
  readonly generationId: string;
  readonly requestFingerprint: string;
  readonly responsibility: "goal_analysis";
  readonly candidate: GoalAnalysisCandidate;
  readonly audit: GrowthPathAIGenerationAudit;
}

export interface GrowthPathAIPatch {
  readonly candidate: GoalAnalysisCandidate;
  readonly generationId: string;
  readonly requestFingerprint: string;
}
