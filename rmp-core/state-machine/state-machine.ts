/**
 * Phase 4 · State Machine（只做状态，不做逻辑）
 * 只做一件事：根据 patch 更新 currentStage
 * 禁止：业务推理 / 候选生成 / 跨模块调用
 */

import type { RMPStage } from "../shared-types/rmp-state";
import { assertJsonInput, ok, type ModuleOutput } from "../shared-types/module-contract";

export const MODULE_NAME = "state-machine";

const STAGE_ORDER: RMPStage[] = [
  "goal_identity",
  "result_clarification",
  "verification_goal",
  "position",
  "blueprint",
  "action",
  "complete",
];

export type StateMachineInput = {
  currentStage: RMPStage;
  /** 触发阶段推进的事件 */
  event: "result_confirmed" | "verification_set" | "position_set" | "blueprint_ready" | "action_started";
};

export type StateMachineData = {
  previousStage: RMPStage;
  currentStage: RMPStage;
};

function nextStage(current: RMPStage, event: StateMachineInput["event"]): RMPStage {
  const map: Record<StateMachineInput["event"], RMPStage> = {
    result_confirmed: "verification_goal",
    verification_set: "position",
    position_set: "blueprint",
    blueprint_ready: "action",
    action_started: "complete",
  };
  const next = map[event];
  const currentIdx = STAGE_ORDER.indexOf(current);
  const nextIdx = STAGE_ORDER.indexOf(next);
  if (nextIdx <= currentIdx) return current;
  return next;
}

export function runStateMachine(input: unknown): ModuleOutput<StateMachineData> {
  const validation = assertJsonInput(input, ["currentStage", "event"]);
  if (validation) {
    return { ...validation, module: MODULE_NAME };
  }

  const { currentStage, event } = input as StateMachineInput;
  const next = nextStage(currentStage, event);

  return ok(MODULE_NAME, { currentStage: next }, {
    previousStage: currentStage,
    currentStage: next,
  });
}
