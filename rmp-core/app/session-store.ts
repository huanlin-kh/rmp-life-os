import { createRMPState } from "../core/rmp-state";
import type { RMPState } from "../core/rmp-types";

export type RMPSessionStore = {
  state: RMPState;
  setState(nextState: RMPState): void;
  reset(): void;
};

export function createRMPSessionStore(initialState: RMPState = createRMPState()): RMPSessionStore {
  return {
    state: initialState,
    setState(nextState: RMPState) {
      this.state = nextState;
    },
    reset() {
      this.state = createRMPState();
    },
  };
}
