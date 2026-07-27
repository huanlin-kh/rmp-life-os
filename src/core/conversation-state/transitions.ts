import type { ConversationState, RMPStep } from "./types";
import { ConversationErrorMessages, type ConversationErrorCode } from "./errors";
import { createHistoryItem } from "./history";
import { checkStepRequirement } from "./requirements";

const allowedTransitions: Record<RMPStep, RMPStep[]> = {
  idle: ["intent"],
  intent: ["result_selecting", "unknown_disambiguation"],
  goal_switch_pending: [],
  unknown_disambiguation: ["result_selecting", "free_text_pending"],
  result_selecting: ["result_confirming", "free_text_pending"],
  free_text_pending: ["result_selecting"],
  direct_free_text_pending: ["result_confirming", "result_selecting"],
  result_depth_followup: ["result_confirming", "free_text_pending"],
  result_confirming: ["verification", "result_selecting"],
  verification: ["stage_generation"],
  stage_generation: ["position"],
  position: ["blueprint", "stage_generation"],
  blueprint: ["action", "position"],
  action: ["feedback"],
  feedback: ["action", "complete"],
  complete: [],
};

const rollbackTransitions = new Set<string>([
  "result_confirming->result_selecting",
  "position->stage_generation",
  "blueprint->position",
]);

export function isAllowedTransition(from: RMPStep, to: RMPStep): boolean {
  return allowedTransitions[from].includes(to);
}

export function transitionStep(
  state: ConversationState,
  nextStep: RMPStep,
  reason: string,
): ConversationState {
  const fromStep = state.currentStep;

  if (!isAllowedTransition(fromStep, nextStep)) {
    return blockTransition(state, nextStep, reason, "INVALID_STEP_TRANSITION");
  }

  if (!isRollbackTransition(fromStep, nextStep) && !checkStepRequirement(state, nextStep)) {
    return blockTransition(state, nextStep, reason, "STEP_REQUIREMENT_NOT_MET");
  }

  const now = Date.now();
  const completedGoal =
    nextStep === "complete" && state.activeGoalId
      ? {
          [state.activeGoalId]: {
            ...state.goals[state.activeGoalId],
            status: "completed" as const,
            updatedAt: now,
          },
        }
      : undefined;

  return {
    ...state,
    currentStep: nextStep,
    status: nextStep === "complete" ? "completed" : "running",
    version: state.version + 1,
    updatedAt: now,
    lastError: undefined,
    goals: completedGoal
      ? {
          ...state.goals,
          ...completedGoal,
        }
      : state.goals,
    history: [
      ...state.history,
      createHistoryItem({
        type: "transition_step",
        engine: "conversation_state",
        goalId: state.activeGoalId ?? undefined,
        fromStep,
        toStep: nextStep,
        reason,
      }),
    ],
  };
}

function isRollbackTransition(from: RMPStep, to: RMPStep): boolean {
  return rollbackTransitions.has(`${from}->${to}`);
}

function blockTransition(
  state: ConversationState,
  nextStep: RMPStep,
  reason: string,
  errorCode: ConversationErrorCode,
): ConversationState {
  const timestamp = Date.now();

  return {
    ...state,
    status: "blocked",
    version: state.version + 1,
    updatedAt: timestamp,
    lastError: {
      code: errorCode,
      message: ConversationErrorMessages[errorCode],
      engine: "conversation_state",
      timestamp,
    },
    history: [
      ...state.history,
      createHistoryItem({
        type: "error",
        engine: "conversation_state",
        goalId: state.activeGoalId ?? undefined,
        fromStep: state.currentStep,
        toStep: nextStep,
        reason,
        errorCode,
      }),
    ],
  };
}
