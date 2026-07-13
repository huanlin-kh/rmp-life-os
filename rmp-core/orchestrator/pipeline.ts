/**
 * 端到端流水线 — 仅通过 orchestrator 串联，模块之间无直接调用。
 */

import type { RMPState } from "../shared-types/rmp-state";
import { createInitialState, runModule } from "./index";

export type PipelineResult = {
  state: RMPState;
  turns: string[];
};

/**
 * 标准路径：结果确认 → 验证目标 → 位置 → 蓝图 → 行动
 */
export function runStandardPipeline(result: string, resultId: string): PipelineResult {
  let state = createInitialState();
  const turns: string[] = [];

  const r1 = runModule(state, "result-clarification", { userInput: result });
  turns.push("result-clarification");
  if (r1.output.status !== "ok") return { state: r1.stateAfter, turns };

  state = r1.stateAfter;

  const r2 = runModule(state, "verification-goal", {
    result: state.result ?? result,
    resultId,
  });
  turns.push("verification-goal");
  if (r2.output.status !== "ok") return { state: r2.stateAfter, turns };
  state = r2.stateAfter;

  const r3 = runModule(state, "position-engine", {
    verificationGoal: state.verificationGoal ?? "",
    result: state.result ?? result,
  });
  turns.push("position-engine");
  if (r3.output.status !== "ok") return { state: r3.stateAfter, turns };
  state = r3.stateAfter;

  const r4 = runModule(state, "blueprint-engine", {
    result: state.result ?? result,
    verificationGoal: state.verificationGoal ?? "",
    currentPosition: state.currentPosition?.label,
    positionReason: state.currentPosition?.reason,
  });
  turns.push("blueprint-engine");
  if (r4.output.status !== "ok") return { state: r4.stateAfter, turns };
  state = r4.stateAfter;

  const blueprint = state.blueprint;
  if (!blueprint) return { state, turns };

  const r5 = runModule(state, "action-engine", {
    firstFlag: blueprint.firstFlag,
    causalReason: blueprint.causalReason,
    newEvidenceAfterDone: blueprint.newEvidenceAfterDone,
  });
  turns.push("action-engine");
  state = r5.stateAfter;

  return { state, turns };
}
