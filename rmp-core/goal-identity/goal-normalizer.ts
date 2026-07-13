/**
 * Phase 2 · Goal Normalizer（去重）
 * 只做一件事：rawInput → normalizedGoal + goalId
 * 禁止：领域分类 / 结果选择 / 状态机
 */

import { assertJsonInput, needMoreInput, ok, type ModuleOutput } from "../shared-types/module-contract";

export const MODULE_NAME = "goal-identity";

export type GoalNormalizerInput = {
  rawInput: string;
  existingGoalKeys?: string[];
};

export type GoalNormalizerData = {
  normalizedGoal: string;
  goalId: string;
  isDuplicate: boolean;
};

function normalize(text: string): string {
  return text.trim().replace(/\s+/g, "").toLowerCase();
}

function goalKey(text: string): string {
  return normalize(text);
}

export function runGoalNormalizer(input: unknown): ModuleOutput<GoalNormalizerData> {
  const validation = assertJsonInput(input, ["rawInput"]);
  if (validation) {
    return { ...validation, module: MODULE_NAME };
  }

  const { rawInput, existingGoalKeys = [] } = input as GoalNormalizerInput;
  const trimmed = rawInput.trim();
  if (!trimmed) {
    return needMoreInput(MODULE_NAME, "rawInput 不能为空", ["rawInput"]);
  }

  const normalizedGoal = trimmed;
  const key = goalKey(trimmed);
  const isDuplicate = existingGoalKeys.some((k) => goalKey(k) === key);

  return ok(MODULE_NAME, {
    normalizedGoal,
    goalId: key,
    rawInput: trimmed,
    currentStage: "goal_identity",
  }, {
    normalizedGoal,
    goalId: key,
    isDuplicate,
  });
}
