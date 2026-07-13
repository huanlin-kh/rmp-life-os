import type { CandidateSet, Goal } from "../conversation-state";

export type ClarificationDepth = "too_abstract" | "direction_only" | "actionable_result";

export type ClarificationStrategyType =
  | "domain_disambiguation"
  | "result_type_disambiguation"
  | "depth_followup"
  | "specific_result_confirm"
  | "free_text_required"
  | "verification_ready"
  | "blocked_already_confirmed";

export type ClarificationNextStep =
  | "fallback_disambiguation"
  | "result_depth_followup"
  | "free_text_pending"
  | "result_confirming"
  | "verification";

export interface ClarificationStrategyInput {
  rawInput: string;
  routeType: string;
  currentStep: string;
  activeGoal?: Goal & { resultStatus?: string };
  activeCandidateSet?: CandidateSet;
  depth?: ClarificationDepth;
  depthCandidateSetId?: string;
  selectedCandidateId?: string;
  selectedResult?: string;
}

export interface ClarificationStrategyResult {
  ok: boolean;
  strategyType: ClarificationStrategyType;
  candidateSetId?: string;
  nextStep: ClarificationNextStep;
  reason: string;
}

export interface ClarificationStrategyTableItem {
  strategyId: string;
  triggerType: string;
  triggerKeywords: string[];
  candidateSetId: string;
  nextStep: ClarificationNextStep;
  depth: ClarificationDepth;
}
