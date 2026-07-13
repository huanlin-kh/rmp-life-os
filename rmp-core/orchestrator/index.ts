/**
 * RMP Orchestrator — 仅合并 patch，不包含业务逻辑。
 * 所有模块通过 shared-state 交互，禁止跨模块直接调用。
 */

import {
  applyPatch,
  EMPTY_RMP_STATE,
  type RMPState,
  type RMPStatePatch,
} from "../shared-types/rmp-state";
import type { ModuleOutput } from "../shared-types/module-contract";
import { runResultSelection } from "../result-clarification";
import { runGoalNormalizer } from "../goal-identity";
import { runDomainClassifier } from "../domain-classifier";
import { runStateMachine } from "../state-machine";
import { runResultRetrieval } from "../result-retrieval";
import { runVerificationGoal } from "../verification-goal";
import { runPositionEngine } from "../position-engine";
import { runBlueprintEngine } from "../blueprint-engine";
import { runActionEngine } from "../action-engine";

export type RMPModuleId =
  | "goal-identity"
  | "result-clarification"
  | "result-retrieval"
  | "domain-classifier"
  | "state-machine"
  | "verification-goal"
  | "position-engine"
  | "blueprint-engine"
  | "action-engine";

const MODULE_RUNNERS: Record<RMPModuleId, (input: unknown) => ModuleOutput> = {
  "goal-identity": runGoalNormalizer,
  "result-clarification": runResultSelection,
  "result-retrieval": runResultRetrieval,
  "domain-classifier": runDomainClassifier,
  "state-machine": runStateMachine,
  "verification-goal": runVerificationGoal,
  "position-engine": runPositionEngine,
  "blueprint-engine": runBlueprintEngine,
  "action-engine": runActionEngine,
};

export type OrchestratorTurn = {
  moduleId: RMPModuleId;
  input: unknown;
  stateBefore: RMPState;
  output: ModuleOutput;
  stateAfter: RMPState;
};

/**
 * 运行单个模块并合并 patch 到 state。
 * 模块不得读取其他模块内部实现，只读 state + 自己的 input。
 */
export function runModule(
  state: RMPState,
  moduleId: RMPModuleId,
  input: unknown
): OrchestratorTurn {
  const runner = MODULE_RUNNERS[moduleId];
  const output = runner(input);
  const stateAfter =
    output.status === "ok"
      ? applyPatch(state, output.patch as RMPStatePatch)
      : state;

  return {
    moduleId,
    input,
    stateBefore: state,
    output,
    stateAfter,
  };
}

export function createInitialState(): RMPState {
  return structuredClone(EMPTY_RMP_STATE);
}

export { runStandardPipeline } from "./pipeline";
export type { PipelineResult } from "./pipeline";
export {
  runRMPMVP,
  runRMPMVPActionEngine,
  runRMPMVPIntentEngine,
  runRMPMVPResultEngine,
  runRMPMVPVerificationEngine,
} from "./mvp-pipeline";
export type {
  RMPMVPAction,
  RMPMVPDomain,
  RMPMVPResult,
  RMPMVPState,
  RMPMVPStatus,
  Stage,
} from "./mvp-pipeline";
