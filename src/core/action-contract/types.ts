import type { ConversationState } from "../conversation-state";
import type { BlueprintResult } from "../blueprint-contract";
import type { EngineResult } from "../engine-contract";

export interface ActionRetrievalInput {
  readonly state: Readonly<ConversationState>;
  readonly blueprint: BlueprintResult;
  readonly currentStepId: string;
}

export interface ActionPatch {
  currentAction: ActionResult;
}

export interface ActionResult {
  actionId: string;
  title: string;
  description: string;
  durationMinutes: number;
  successCriteria: string;
  expectedEvidence: string;
  fallbackStrategy: string;
  nextActionHint: string;
}

export type ActionRetrievalResult = EngineResult<ActionPatch>;

export type ActionRetrievalErrorCode =
  | "NO_ACTIVE_GOAL"
  | "NO_BLUEPRINT"
  | "NO_STEP"
  | "STEP_NOT_FOUND"
  | "ACTION_NOT_FOUND"
  | "INVALID_ACTION_PATCH";

export const ACTION_RETRIEVAL_ERROR_CODES: readonly ActionRetrievalErrorCode[] = [
  "NO_ACTIVE_GOAL",
  "NO_BLUEPRINT",
  "NO_STEP",
  "STEP_NOT_FOUND",
  "ACTION_NOT_FOUND",
  "INVALID_ACTION_PATCH",
];
