import type { CandidateSet, Goal } from "../conversation-state";

export interface ResultDepthGateInput {
  rawInput: string;
  candidateResult?: string;
  activeGoal?: Goal;
}

export type ResultDepth = "too_abstract" | "direction_only" | "actionable_result";

export interface ResultDepthGateResult {
  ok: boolean;
  depth: ResultDepth;
  shouldConfirm: boolean;
  shouldAskFollowUp: boolean;
  followUpCandidateSetId?: string;
  reason: string;
}

export type ResultDepthFollowUpCandidateSet = CandidateSet & {
  targetType: "result_depth_followup";
  prompt: string;
};
