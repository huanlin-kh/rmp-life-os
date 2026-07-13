import type {
  ActiveClarificationTarget,
  CandidateSet,
  ConversationState,
  EngineStatus,
  Goal,
  RMPStep,
} from "../conversation-state";

export type ResultClarificationHandler =
  | "option_choice_handler"
  | "free_text_handler"
  | "goal_switch_handler"
  | "intent_handler"
  | "unknown_fallback_handler"
  | "result_retrieval_handler"
  | "result_confirm_handler";

export interface ResultClarificationOrchestratorInput {
  state: ConversationState;
  userInput: string;
}

export interface EnginePatch {
  activeGoalPatch?: Partial<Goal>;
  activeCandidateSet?: CandidateSet & {
    consumed: boolean;
    createdAt: number;
  };
  clearActiveCandidateSet?: boolean;
  activeClarificationTarget?: ActiveClarificationTarget | string;
  clearActiveClarificationTarget?: boolean;
  clearLastQuestionId?: boolean;
  clearLastCandidateSetId?: boolean;
  clearLastAskedAt?: boolean;
  lastQuestionId?: string;
  lastCandidateSetId?: string;
  currentStep?: RMPStep;
  status?: EngineStatus;
  historyReason: string;
  questionId?: string;
  candidateSetId?: string;
  selectedCandidate?: {
    candidateSetId: string;
    questionId: string;
    candidateId: string;
    option: "A" | "B" | "C" | "D" | "E";
    result: string;
  };
}

export interface ResultClarificationOrchestratorResult {
  ok: boolean;
  statePatch?: EnginePatch;
  nextStep?: string;
  consumedBy: ResultClarificationHandler;
  error?: {
    code: string;
    message: string;
  };
  meta: {
    routeType: string;
    handlerCalled: string;
    blockedHandlers: string[];
  };
}
