import type {
  ActionResult,
  BlueprintResult,
  ConversationState,
  EngineName as ConversationEngineName,
  PositionResult,
  Stage,
} from "../conversation-state/types";

export type EngineName = Exclude<ConversationEngineName, "conversation_state">;

export type Domain = string;

export interface EngineResult<TPatch> {
  ok: boolean;
  engine: EngineName;
  patch?: TPatch;
  error?: EngineError;
  meta?: {
    confidence?: number;
    reason?: string;
    warnings?: string[];
  };
}

export interface EngineError {
  code: string;
  message: string;
}

export interface IntentEngineInput {
  state: ConversationState;
  userInput: string;
}

export interface IntentPatch {
  domain: Domain;
  intentType?: string;
}

export interface ResultRetrievalInput {
  state: ConversationState;
  domain: Domain;
}

export interface ResultCandidate {
  id: string;
  domain: Domain;
  category: string;
  title: string;
  description: string;
  verificationTemplateId: string;
}

export interface VerificationTemplate {
  id: string;
  title: string;
  defaultGoal: string;
  variables: string[];
}

export interface ResultRetrievalPatch {
  resultCandidates: ResultCandidate[];
}

export interface ResultConfirmInput {
  state: ConversationState;
  userChoice: string;
}

export interface ResultConfirmPatch {
  result: string;
}

export interface VerificationInput {
  state: ConversationState;
  result: string;
}

export interface VerificationPatch {
  verificationGoal: string;
}

export interface StageInput {
  state: ConversationState;
  verificationGoal: string;
}

export interface StagePatch {
  stages: Stage[];
}

export interface PositionInput {
  state: ConversationState;
  evidenceIds?: string[];
}

export interface PositionPatch {
  currentStageId: string;
  currentGateId: string;
  currentPosition: PositionResult;
}

export interface BlueprintInput {
  state: ConversationState;
}

export interface BlueprintPatch {
  blueprint: BlueprintResult;
}

export interface ActionInput {
  state: ConversationState;
}

export interface ActionPatch {
  currentAction: ActionResult;
}

export interface FeedbackInput {
  state: ConversationState;
  completed: boolean;
  evidenceText?: string;
}

export interface FeedbackPatch {
  feedback: {
    completed: boolean;
    evidenceText?: string;
    createdAt: number;
  };
}
