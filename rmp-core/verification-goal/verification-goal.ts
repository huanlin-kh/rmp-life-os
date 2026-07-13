/**
 * Phase 5 · Verification Goal
 * 只做一件事：result → verificationGoal（保守/标准/挑战三档）
 * 禁止：蓝图、位置、行动、状态机业务逻辑
 */

import { assertJsonInput, needMoreInput, ok, type ModuleOutput } from "../shared-types/module-contract";
import { corpusTiers, VERIFICATION_BY_RESULT_ID } from "./verification-templates";

export const MODULE_NAME = "verification-goal";

export type VerificationGoalInput = {
  result: string;
  resultId?: string;
};

export type VerificationGoalData = {
  validatedResult: string;
  conservativeGoal: string;
  standardGoal: string;
  aggressiveGoal: string;
  recommendedGoal: string;
  goalType: string;
  whyReasons: string[];
  canProceed: boolean;
};

export function runVerificationGoal(input: unknown): ModuleOutput<VerificationGoalData> {
  const validation = assertJsonInput(input, ["result"]);
  if (validation) {
    return { ...validation, module: MODULE_NAME };
  }

  const { result, resultId } = input as VerificationGoalInput;
  const trimmed = result.trim();
  if (!trimmed) {
    return needMoreInput(MODULE_NAME, "result 不能为空", ["result"]);
  }

  const tiers =
    resultId && VERIFICATION_BY_RESULT_ID[resultId]
      ? VERIFICATION_BY_RESULT_ID[resultId]
      : corpusTiers(trimmed);

  const data: VerificationGoalData = {
    validatedResult: trimmed,
    conservativeGoal: tiers.conservative,
    standardGoal: tiers.standard,
    aggressiveGoal: tiers.aggressive,
    recommendedGoal: tiers.standard,
    goalType: tiers.goalType,
    whyReasons: tiers.whyReasons,
    canProceed: true,
  };

  return ok(MODULE_NAME, {
    verificationGoal: tiers.standard,
    currentStage: "verification_goal",
  }, data);
}
