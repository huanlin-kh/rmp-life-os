import type { EngineName } from "./types";

export const ENGINE_PATCH_ALLOWED_FIELDS: Record<EngineName, string[]> = {
  intent: ["domain", "intentType"],
  result_retrieval: ["resultCandidates"],
  result_confirm: ["result"],
  verification: ["verificationGoal"],
  stage: ["stages"],
  stage_retrieval: ["stages"],
  position_evaluation: ["currentStageId", "currentGateId", "currentPosition"],
  blueprint_retrieval: ["blueprint"],
  action_retrieval: ["currentAction"],
  position: ["currentStageId", "currentGateId", "currentPosition"],
  blueprint: ["blueprint"],
  action: ["currentAction"],
  feedback: ["feedback"],
};
