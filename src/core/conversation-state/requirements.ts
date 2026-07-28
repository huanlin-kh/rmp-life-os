import type { ConversationState, RMPStep } from "./types";
import { getActiveGoal } from "./validators";

export function checkStepRequirement(state: ConversationState, nextStep: RMPStep): boolean {
  const activeGoal = getActiveGoal(state);

  switch (nextStep) {
    case "idle":
      return true;
    case "intent":
      return activeGoal !== null && activeGoal.status === "active";
    case "goal_switch_pending":
      return Boolean(state.switchPending);
    case "unknown_disambiguation":
      return Boolean(state.activeClarificationTarget);
    case "result_selecting":
      return Boolean(activeGoal?.domain);
    case "free_text_pending":
      return state.currentStep === "result_selecting";
    case "direct_free_text_pending":
      return state.currentStep === "result_selecting";
    case "result_depth_followup":
      return state.activeCandidateSet?.targetType === "result_depth_followup";
    case "result_confirming":
      return Boolean(activeGoal?.result);
    case "verification":
      return state.status === "confirmed";
    case "stage_generation":
      return Boolean(activeGoal?.verificationGoal);
    case "position":
      return Array.isArray(activeGoal?.stages) && activeGoal.stages.length > 0;
    case "blueprint":
      return Boolean(activeGoal?.currentPosition && activeGoal.currentStageId);
    case "action":
      if (state.currentStep === "feedback") {
        return Boolean(activeGoal?.currentAction);
      }

      return Boolean(activeGoal?.blueprint);
    case "feedback":
      return Boolean(activeGoal?.currentAction);
    case "complete":
      return true;
  }
}
