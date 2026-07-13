/**
 * Phase 6 · Action Engine
 * 只做一件事：firstFlag → 今日可执行行动（15分钟）
 * 禁止：生成蓝图、修改验证目标、跨模块推理
 */

import type { ActionSnapshot } from "../shared-types/rmp-state";
import { assertJsonInput, needMoreInput, ok, type ModuleOutput } from "../shared-types/module-contract";

export const MODULE_NAME = "action-engine";

export type ActionEngineInput = {
  firstFlag: string;
  causalReason?: string;
  newEvidenceAfterDone?: string;
  estimatedMinutes?: number;
};

export type ActionEngineData = {
  action: ActionSnapshot;
};

const DEFAULT_MINUTES = 15;

function normalizeActionTitle(firstFlag: string): string {
  if (/联系3个潜在用户/.test(firstFlag)) {
    return "给3个潜在用户发消息";
  }
  return firstFlag;
}

function targetForAction(title: string): string {
  if (/3个潜在用户/.test(title)) {
    return "获得1个回应";
  }
  if (/报价/.test(title)) {
    return "获得1次报价反馈";
  }
  if (/投递|岗位/.test(title)) {
    return "获得1条市场反馈";
  }
  if (/测量|体重|围度/.test(title)) {
    return "获得1条可对比身体数据";
  }
  return "产出1条可核对的新证据";
}

function feedbackPromptForAction(title: string): string {
  if (/3个潜在用户/.test(title)) {
    return "完成后记录：回应数、拒绝数、下一次要调整的话术";
  }
  return "完成后记录：实际结果、证据链接、下一次调整";
}

export function runActionEngine(input: unknown): ModuleOutput<ActionEngineData> {
  const validation = assertJsonInput(input, ["firstFlag"]);
  if (validation) {
    return { ...validation, module: MODULE_NAME };
  }

  const { firstFlag, causalReason, newEvidenceAfterDone, estimatedMinutes } = input as ActionEngineInput;
  const rawTitle = firstFlag.trim();
  if (!rawTitle) {
    return needMoreInput(MODULE_NAME, "firstFlag 不能为空", ["firstFlag"]);
  }
  const title = normalizeActionTitle(rawTitle);

  const minutes =
    typeof estimatedMinutes === "number" && estimatedMinutes > 0
      ? Math.min(estimatedMinutes, 60)
      : DEFAULT_MINUTES;
  const target = targetForAction(title);

  const action: ActionSnapshot = {
    title,
    target,
    completionStandard: `在${minutes}分钟内完成「${rawTitle}」，目标是${target}，并留下可核对记录`,
    estimatedMinutes: minutes,
    causalReason: causalReason?.trim() || "这是当前阶段获得下一份证据的最小动作",
    evidenceGained: newEvidenceAfterDone?.trim() || "产出1条可核对的新证据",
    feedbackPrompt: feedbackPromptForAction(title),
  };

  return ok(MODULE_NAME, {
    action,
    currentStage: "action",
  }, { action });
}
