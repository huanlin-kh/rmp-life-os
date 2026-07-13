export type RMPStep =
  | "idle"
  | "intent"
  | "goal_switch_pending"
  | "unknown_disambiguation"
  | "result_selecting"
  | "free_text_pending"
  | "direct_free_text_pending"
  | "result_depth_followup"
  | "result_confirming"
  | "verification"
  | "stage_generation"
  | "position"
  | "blueprint"
  | "action"
  | "feedback"
  | "complete";

export type EngineStatus =
  | "idle"
  | "running"
  | "waiting_user"
  | "confirmed"
  | "blocked"
  | "completed"
  | "error";

export type GoalStatus =
  | "active"
  | "paused"
  | "completed"
  | "abandoned";

export type HistoryType =
  | "create_session"
  | "create_goal"
  | "update_goal"
  | "transition_step"
  | "engine_patch"
  | "switch_pending"
  | "switch_confirmed"
  | "switch_cancelled"
  | "rollback"
  | "error";

export type EngineName =
  | "conversation_state"
  | "intent"
  | "result_retrieval"
  | "result_confirm"
  | "verification"
  | "stage"
  | "stage_retrieval"
  | "position_evaluation"
  | "blueprint_retrieval"
  | "action_retrieval"
  | "position"
  | "blueprint"
  | "action"
  | "feedback";

export interface Goal {
  goalId: string;
  rawInput: string;
  normalizedGoal: string;
  goalIdentity: string;
  domain?: string;
  intentType?: string;
  resultCandidates?: Array<{
    id: string;
    domain: string;
    category: string;
    title: string;
    description: string;
    verificationTemplateId: string;
  }>;
  activeCandidateSet?: CandidateSet;
  resultCandidateId?: string;
  verificationTemplateId?: string;
  result?: string;
  freeTextResult?: string;
  verificationGoal?: string;
  stages?: Stage[];
  currentStageId?: string;
  currentGateId?: string;
  currentPosition?: PositionResult;
  blueprint?: BlueprintResult;
  currentAction?: ActionResult;
  feedback?: {
    completed: boolean;
    evidenceText?: string;
    createdAt: number;
  };
  status: GoalStatus;
  createdAt: number;
  updatedAt: number;
}

export interface CandidateSet {
  candidateSetId: string;
  questionId: string;
  targetType?: string;
  prompt?: string;
  status: "active" | "consumed";
  consumed?: boolean;
  createdAt?: number;
  candidates: CandidateBinding[];
}

export interface CandidateBinding {
  candidateId?: string;
  option: "A" | "B" | "C" | "D" | "E";
  label: string;
  result?: string;
  domain?: string;
  mappedDomain?: string;
  mappedIntentType?: string;
  intentType?: string;
  nextCandidateSetId?: string;
}

export interface Stage {
  stageId: string;
  name: string;
  evidenceGoal: string;
  gates: Gate[];
  status: "locked" | "current" | "completed";
}

export interface Gate {
  gateId: string;
  name: string;
  evidence: string;
  status: "locked" | "current" | "completed";
}

export interface PositionResult {
  currentStageId: string;
  currentGateId: string;
  confidence: number;
  reason: string;
  missingEvidence: string[];
}

export interface BlueprintResult {
  currentStageId: string;
  currentGateId: string;
  currentPositionId: string;
  keySteps: KeyStep[];
}

export interface KeyStep {
  stepId: string;
  title: string;
  description: string;
  order: number;
  successCriteria: string;
  expectedEvidence: string;
  suggestedActionType: "research" | "contact" | "create" | "practice" | "record" | "submit" | "review";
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

export interface SwitchPending {
  oldGoalId: string;
  newRawInput: string;
  newNormalizedGoal: string;
  newGoalIdentity: string;
  createdAt: number;
}

export interface ActiveClarificationTarget {
  goalId: string;
  rawInput: string;
  normalizedGoal: string;
  targetType: "result" | "fallback" | "free_text";
}

export interface HistoryItem {
  id: string;
  timestamp: number;
  type: HistoryType;
  engine: EngineName;
  goalId?: string;
  fromStep?: RMPStep;
  toStep?: RMPStep;
  reason: string;
  patch?: unknown;
  errorCode?: string;
  questionId?: string;
  candidateSetId?: string;
}

export interface ConversationState {
  sessionId: string;
  version: number;
  createdAt: number;
  updatedAt: number;
  status: EngineStatus;
  currentStep: RMPStep;
  activeGoalId: string | null;
  goals: Record<string, Goal>;
  switchPending?: SwitchPending;
  activeCandidateSet?: CandidateSet & {
    consumed: boolean;
    createdAt: number;
  };
  activeClarificationTarget?: ActiveClarificationTarget | string;
  lastQuestionId?: string;
  lastCandidateSetId?: string;
  lastAskedAt?: number;
  history: HistoryItem[];
  lastError?: {
    code: string;
    message: string;
    engine: EngineName;
    timestamp: number;
  };
}
