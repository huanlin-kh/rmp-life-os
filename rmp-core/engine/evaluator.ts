import type { RMPState } from "../core/rmp-types";

export type EvaluationResult = {
  canAct: boolean;
  missing: string[];
};

export function Evaluator(state: RMPState): EvaluationResult {
  const missing = [
    state.domain ? null : "domain",
    state.result ? null : "result",
    state.verificationGoal ? null : "verificationGoal",
    state.stages.length > 0 ? null : "stages",
  ].filter((item): item is string => item !== null);

  return {
    canAct: state.status === "action" && missing.length === 0,
    missing,
  };
}
