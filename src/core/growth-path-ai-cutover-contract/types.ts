import type { GoalAnalysisCandidate } from "../planning-contract";
import type { GrowthPathAIGenerationAudit } from "../growth-path-ai-contract";

export interface GrowthPathAICutoverCommitEnvelope {
  readonly schemaVersion: "1.0.0";
  readonly responsibility: "goal_analysis";
  readonly goalId: string;
  readonly expectedAggregateVersion: number;
  readonly generationId: string;
  readonly requestFingerprint: string;
  readonly candidate: GoalAnalysisCandidate;
  readonly audit: GrowthPathAIGenerationAudit;
}
export interface GrowthPathAICutoverExpectedContext { readonly goalId: string; readonly aggregateVersion: number; readonly generationId: string; readonly requestFingerprint: string; }
export type GrowthPathAICutoverIssueCode = "INVALID_ENVELOPE" | "UNKNOWN_COMMIT_FIELD" | "INVALID_CANDIDATE" | "AUDIT_INCOMPLETE" | "GENERATION_NOT_VALIDATED" | "STALE_GOAL" | "STALE_AGGREGATE_VERSION" | "STALE_GENERATION_ID" | "STALE_REQUEST_FINGERPRINT";
export interface GrowthPathAICutoverIssue { readonly code: GrowthPathAICutoverIssueCode; readonly path: string; readonly message: string; }
export interface GrowthPathAICutoverValidationResult { readonly ok: boolean; readonly issues: readonly GrowthPathAICutoverIssue[]; }
