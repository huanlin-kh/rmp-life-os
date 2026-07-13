import type { ConversationState, Stage } from "../conversation-state";
import type { EngineResult } from "../engine-contract";

export type EvidenceValue = number | boolean | string;

export interface EvidenceRecord {
  evidenceId: string;
  value: EvidenceValue;
  source?: string;
  createdAt?: number;
}

export interface PositionEvaluationInput {
  readonly state: ConversationState;
  readonly stages: readonly Stage[];
  readonly evidence: readonly EvidenceRecord[];
}

export interface PositionResult {
  currentStageId: string;
  currentGateId: string;
  confidence: number;
  reason: string;
  missingEvidence: string[];
}

export interface PositionPatch {
  currentStageId: string;
  currentGateId: string;
  currentPosition: PositionResult;
}

export type PositionEvaluationResult = EngineResult<PositionPatch>;

export type PositionEvaluationErrorCode =
  | "NO_ACTIVE_GOAL"
  | "NO_STAGE"
  | "NO_EVIDENCE"
  | "POSITION_RULE_NOT_FOUND"
  | "INVALID_POSITION_PATCH";

export const POSITION_EVALUATION_ERROR_CODES: readonly PositionEvaluationErrorCode[] = [
  "NO_ACTIVE_GOAL",
  "NO_STAGE",
  "NO_EVIDENCE",
  "POSITION_RULE_NOT_FOUND",
  "INVALID_POSITION_PATCH",
];
