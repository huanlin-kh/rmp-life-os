import type { RMPState, RMPStatePatch } from "../../core/rmp-types";
import { updateRMPState } from "../../core/rmp-state";

export const StateManager = {
  update(state: RMPState, patch: RMPStatePatch): RMPState {
    return updateRMPState(state, patch);
  },
};
