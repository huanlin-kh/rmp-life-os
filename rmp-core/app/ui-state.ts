import type { RMPState } from "../core/rmp-types";

export type RMPUIState = {
  status: RMPState["status"];
  currentStage: number | null;
  stageCount: number;
  result: string | null;
  verificationGoal: string | null;
};

export function toRMPUIState(state: RMPState): RMPUIState {
  return {
    status: state.status,
    currentStage: state.currentStage,
    stageCount: state.stages.length,
    result: state.result,
    verificationGoal: state.verificationGoal,
  };
}
