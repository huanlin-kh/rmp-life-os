export type ConversationErrorCode =
  | "NO_ACTIVE_GOAL"
  | "GOAL_NOT_FOUND"
  | "PATCH_GOAL_ID_FORBIDDEN"
  | "INVALID_STEP_TRANSITION"
  | "STEP_REQUIREMENT_NOT_MET"
  | "INVALID_ENGINE_PATCH"
  | "MULTIPLE_ACTIVE_GOALS"
  | "SWITCH_PENDING_EXISTS"
  | "NO_SWITCH_PENDING"
  | "ROLLBACK_NOT_AVAILABLE"
  | "NEED_OTHER_ENGINE"
  | "REPEATED_QUESTION";

export const ConversationErrorMessages: Record<ConversationErrorCode, string> = {
  NO_ACTIVE_GOAL: "No active goal is available.",
  GOAL_NOT_FOUND: "The requested goal was not found.",
  PATCH_GOAL_ID_FORBIDDEN: "Engine patches cannot modify goalId.",
  INVALID_STEP_TRANSITION: "The requested step transition is invalid.",
  STEP_REQUIREMENT_NOT_MET: "Step requirement is not met.",
  INVALID_ENGINE_PATCH: "The engine patch shape is invalid.",
  MULTIPLE_ACTIVE_GOALS: "Only one goal can be active at a time.",
  SWITCH_PENDING_EXISTS: "A goal switch is already pending.",
  NO_SWITCH_PENDING: "No pending goal switch exists.",
  ROLLBACK_NOT_AVAILABLE: "Rollback snapshot is not available.",
  NEED_OTHER_ENGINE: "This operation must be handled by another engine.",
  REPEATED_QUESTION: "The same candidate question cannot be asked repeatedly.",
};
