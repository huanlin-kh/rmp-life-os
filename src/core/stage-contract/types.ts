import type { ConversationState, Stage } from "../conversation-state/types";
import type { EngineResult } from "../engine-contract/types";

export interface StageRetrievalInput {
  readonly state: ConversationState;
  resultCandidateId: string;
  verificationTemplateId: string;
}

export interface StagePatch {
  stages: Stage[];
}

export type StageEngineResult = EngineResult<StagePatch>;

export type StageRetrievalErrorCode =
  | "STAGE_ROUTE_NOT_FOUND"
  | "INVALID_STAGE_PATCH"
  | "NO_ACTIVE_GOAL"
  | "NO_VERIFICATION_GOAL"
  | "RESULT_CANDIDATE_ID_MISSING"
  | "VERIFICATION_TEMPLATE_ID_MISSING";

export type StageInput = StageRetrievalInput;
export type StageErrorCode = StageRetrievalErrorCode;

export const STAGE_RETRIEVAL_ERROR_CODES: readonly StageRetrievalErrorCode[] = [
  "STAGE_ROUTE_NOT_FOUND",
  "INVALID_STAGE_PATCH",
  "NO_ACTIVE_GOAL",
  "NO_VERIFICATION_GOAL",
  "RESULT_CANDIDATE_ID_MISSING",
  "VERIFICATION_TEMPLATE_ID_MISSING",
];

export const STAGE_ERROR_CODES = STAGE_RETRIEVAL_ERROR_CODES;
