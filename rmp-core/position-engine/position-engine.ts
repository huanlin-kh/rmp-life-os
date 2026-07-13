/**
 * Phase 5 · Position Engine（简化本地预判）
 * 只做一件事：verificationGoal → AI 预判当前位置（默认阶段1）
 * 禁止：改 goal、生成蓝图、生成行动
 */

import { assertJsonInput, needMoreInput, ok, type ModuleOutput } from "../shared-types/module-contract";
import { resolveBlueprintDomain, stageLabelsForDomain } from "../shared-types/evidence-templates";

export const MODULE_NAME = "position-engine";

export type PositionEngineInput = {
  verificationGoal: string;
  result?: string;
};

export type PositionEngineData = {
  stageIndex: number;
  label: string;
  reason: string;
  nextGap: string;
  nextActionHint: string;
  canProceed: boolean;
};

export function runPositionEngine(input: unknown): ModuleOutput<PositionEngineData> {
  const validation = assertJsonInput(input, ["verificationGoal"]);
  if (validation) {
    return { ...validation, module: MODULE_NAME };
  }

  const { verificationGoal, result = "" } = input as PositionEngineInput;
  const goal = verificationGoal.trim();
  if (!goal) {
    return needMoreInput(MODULE_NAME, "verificationGoal 不能为空", ["verificationGoal"]);
  }

  const corpus = `${goal} ${result}`.toLowerCase();
  const domain = resolveBlueprintDomain(corpus);
  const stages = stageLabelsForDomain(domain, goal);
  const first = stages[0];

  const data: PositionEngineData = {
    stageIndex: 1,
    label: first.name,
    reason: "尚未获得后续阶段所需证据，默认位于第一阶段起点",
    nextGap: stages[1]?.name ?? "下一阶段证据",
    nextActionHint: first.firstActionTitle,
    canProceed: true,
  };

  return ok(MODULE_NAME, {
    currentPosition: {
      stageIndex: 1,
      label: first.name,
      reason: data.reason,
    },
    currentStage: "position",
  }, data);
}
