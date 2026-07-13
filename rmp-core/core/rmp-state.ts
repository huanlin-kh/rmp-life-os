import type { RMPState, RMPStatePatch } from "./rmp-types";

export function createRMPState(): RMPState {
  return {
    version: 0,
    input: null,
    domain: null,
    result: null,
    verificationGoal: null,
    stages: [],
    currentStage: null,
    status: "idle",
  };
}

export function updateRMPState(state: RMPState, patch: RMPStatePatch): RMPState {
  return {
    ...state,
    ...patch,
    version: state.version + 1,
  };
}
