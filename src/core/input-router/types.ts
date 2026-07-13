import type { ConversationState } from "../conversation-state";

export type InputRouteType =
  | "option_choice"
  | "free_text_answer"
  | "specific_goal"
  | "abstract_wish"
  | "domain_unknown"
  | "goal_switch"
  | "continue_current_goal"
  | "new_goal";

export interface InputRouterInput {
  state: ConversationState;
  userInput: string;
}

export interface InputRouterResult {
  routeType: InputRouteType;
  normalizedInput: string;
  confidence: number;
  reason: string;
  optionChoice?: "A" | "B" | "C" | "D" | "E";
  candidateSetId?: string;
  nextStepHint?: string;
}

export interface FixedCandidate {
  candidateId: string;
  option: "A" | "B" | "C" | "D" | "E";
  label: string;
  result?: string;
  mappedDomain?: string;
  mappedIntentType?: string;
  nextCandidateSetId?: string;
}

export interface FixedCandidateSet {
  candidateSetId: string;
  questionId: string;
  targetType: string;
  prompt: string;
  candidates: FixedCandidate[];
}
