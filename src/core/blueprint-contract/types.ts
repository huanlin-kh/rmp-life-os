import type { ConversationState } from "../conversation-state";
import type { EngineResult } from "../engine-contract";

export const VALID_BLUEPRINT_ACTION_TYPES = [
  "research",
  "contact",
  "create",
  "practice",
  "record",
  "submit",
  "review",
] as const;

export type BlueprintSuggestedActionType = (typeof VALID_BLUEPRINT_ACTION_TYPES)[number];

export interface BlueprintPositionSnapshot {
  readonly currentStageId: string;
  readonly currentGateId: string;
  readonly currentPositionId: string;
}

export interface BlueprintRetrievalInput {
  readonly state: Readonly<ConversationState> & {
    readonly currentPosition: BlueprintPositionSnapshot;
  };
  readonly currentStageId: string;
  readonly currentGateId: string;
  readonly currentPositionId: string;
}

export interface BlueprintPatch {
  blueprint: BlueprintResult;
}

export interface BlueprintResult {
  currentStageId: string;
  currentGateId: string;
  currentPositionId: string;
  keySteps: BlueprintStep[];
}

export interface BlueprintStep {
  stepId: string;
  title: string;
  description: string;
  order: number;
  successCriteria: string;
  expectedEvidence: string;
  suggestedActionType: BlueprintSuggestedActionType;
}

export type BlueprintRetrievalResult = EngineResult<BlueprintPatch>;

export type BlueprintRetrievalErrorCode =
  | "NO_ACTIVE_GOAL"
  | "NO_POSITION"
  | "CURRENT_STAGE_ID_MISSING"
  | "CURRENT_GATE_ID_MISSING"
  | "CURRENT_POSITION_ID_MISSING"
  | "BLUEPRINT_NOT_FOUND"
  | "INVALID_BLUEPRINT_PATCH";

export const BLUEPRINT_RETRIEVAL_ERROR_CODES: readonly BlueprintRetrievalErrorCode[] = [
  "NO_ACTIVE_GOAL",
  "NO_POSITION",
  "CURRENT_STAGE_ID_MISSING",
  "CURRENT_GATE_ID_MISSING",
  "CURRENT_POSITION_ID_MISSING",
  "BLUEPRINT_NOT_FOUND",
  "INVALID_BLUEPRINT_PATCH",
];
