/**
 * Phase 3 · Domain Classifier（仅分类）
 * 只做一件事：userInput → domain
 * 禁止：结果选择 / 候选生成 / 状态机
 */

import type { RMPDomain } from "../shared-types/rmp-state";
import { assertJsonInput, needMoreInput, ok, type ModuleOutput } from "../shared-types/module-contract";
import { resolveIntentDomain } from "../result-clarification/result-library";

export const MODULE_NAME = "domain-classifier";

export type DomainClassifierInput = {
  userInput: string;
};

export type DomainClassifierData = {
  domain: RMPDomain;
};

export function runDomainClassifier(input: unknown): ModuleOutput<DomainClassifierData> {
  const validation = assertJsonInput(input, ["userInput"]);
  if (validation) {
    return { ...validation, module: MODULE_NAME };
  }

  const { userInput } = input as DomainClassifierInput;
  const trimmed = userInput.trim();
  if (!trimmed) {
    return needMoreInput(MODULE_NAME, "userInput 不能为空", ["userInput"]);
  }

  const domain = resolveIntentDomain(trimmed);

  return ok(MODULE_NAME, { domain }, { domain });
}
