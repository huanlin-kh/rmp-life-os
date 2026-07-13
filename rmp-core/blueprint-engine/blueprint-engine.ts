/**
 * Phase 5 · Blueprint Engine
 * 只做一件事：result + verificationGoal + position → BlueprintSnapshot（全量13字段）
 * 禁止：调用 action 模块、修改 goal、二次 AI 推理
 */

import type { BlueprintSnapshot } from "../shared-types/rmp-state";
import { assertJsonInput, needMoreInput, ok, type ModuleOutput } from "../shared-types/module-contract";
import { buildBlueprintFromTemplates } from "../shared-types/evidence-templates";

export const MODULE_NAME = "blueprint-engine";

export type BlueprintEngineInput = {
  result: string;
  verificationGoal: string;
  currentPosition?: string;
  positionReason?: string;
};

export type BlueprintEngineData = {
  blueprint: BlueprintSnapshot;
};

export function runBlueprintEngine(input: unknown): ModuleOutput<BlueprintEngineData> {
  const validation = assertJsonInput(input, ["result", "verificationGoal"]);
  if (validation) {
    return { ...validation, module: MODULE_NAME };
  }

  const { result, verificationGoal, currentPosition, positionReason } = input as BlueprintEngineInput;
  const trimmedResult = result.trim();
  const trimmedGoal = verificationGoal.trim();

  if (!trimmedResult) {
    return needMoreInput(MODULE_NAME, "result 不能为空", ["result"]);
  }
  if (!trimmedGoal) {
    return needMoreInput(MODULE_NAME, "verificationGoal 不能为空", ["verificationGoal"]);
  }

  const built = buildBlueprintFromTemplates(
    trimmedResult,
    trimmedGoal,
    currentPosition?.trim() || "阶段1起点",
    positionReason?.trim() || "尚未获得后续阶段所需证据"
  );

  const blueprint: BlueprintSnapshot = {
    goalResult: built.goalResult,
    verificationGoal: built.verificationGoal,
    stages: built.stages,
    currentPosition: built.currentPosition,
    positionReason: built.positionReason,
    currentGap: built.currentGap,
    evidenceStages: built.evidenceStages,
    currentEvidenceGate: built.currentEvidenceGate,
    keySteps: built.keySteps,
    firstFlag: built.firstFlag,
    causalReason: built.causalReason,
    newEvidenceAfterDone: built.newEvidenceAfterDone,
    riskPrediction: built.riskPrediction,
    routeAdjustment: built.routeAdjustment,
    gateStateChange: built.gateStateChange,
  };

  return ok(MODULE_NAME, {
    blueprint,
    currentStage: "blueprint",
  }, { blueprint });
}
