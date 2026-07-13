import { describe, expect, test, vi } from "vitest";

import { applyEnginePatch, createConversationState, createGoal, type ConversationState } from "../conversation-state";
import { validateEngineResult, validatePatchFields } from "../engine-contract";
import type { ResultCandidate } from "../engine-contract";
import { runVerificationEngine } from ".";

function stateWithResult(
  result: string,
  extraGoalFields: Partial<ConversationState["goals"][string]> = {},
): ConversationState {
  const state = createGoal(createConversationState(), `我想${result}`);

  return applyEnginePatch(state, "result_confirm", { result: extraGoalFields.result ?? result });
}

function stateWithCandidate(candidate: ResultCandidate): ConversationState {
  const state = stateWithResult(candidate.title);
  const activeGoalId = state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  return {
    ...state,
    goals: {
      ...state.goals,
      [activeGoalId]: {
        ...state.goals[activeGoalId],
        resultCandidates: [candidate],
      },
    },
  };
}

describe("verification engine", () => {
  test.each([
    ["获得副业收入", "30天内获得第一笔副业收入或累计≥1000元"],
    ["获得证书", "90天内通过目标考试并获得证书或通过证明"],
    ["改善家庭沟通", "14天内完成3次低冲突沟通，并记录一次正向反馈"],
  ])("%s returns the verification template default goal", (result, verificationGoal) => {
    const state = stateWithResult(result);

    const output = runVerificationEngine({ state, result });

    expect(output).toEqual({
      ok: true,
      engine: "verification",
      patch: { verificationGoal },
      meta: {
        confidence: 1,
        reason: "from_verification_template",
      },
    });
  });

  test("activeGoal missing returns NO_ACTIVE_GOAL", () => {
    const output = runVerificationEngine({ state: createConversationState(), result: "获得副业收入" });

    expect(output.ok).toBe(false);
    expect(output.engine).toBe("verification");
    expect(output.error?.code).toBe("NO_ACTIVE_GOAL");
  });

  test("activeGoal.result missing returns NO_RESULT_SELECTED", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    const output = runVerificationEngine({ state, result: "获得副业收入" });

    expect(output.ok).toBe(false);
    expect(output.engine).toBe("verification");
    expect(output.error?.code).toBe("NO_RESULT_SELECTED");
  });

  test("result mismatch returns RESULT_MISMATCH", () => {
    const state = stateWithResult("获得副业收入");

    const output = runVerificationEngine({ state, result: "增加月收入" });

    expect(output.ok).toBe(false);
    expect(output.engine).toBe("verification");
    expect(output.error?.code).toBe("RESULT_MISMATCH");
  });

  test("result without candidate returns RESULT_CANDIDATE_NOT_FOUND", () => {
    const state = stateWithResult("不存在的结果");

    const output = runVerificationEngine({ state, result: "不存在的结果" });

    expect(output.ok).toBe(false);
    expect(output.engine).toBe("verification");
    expect(output.error?.code).toBe("RESULT_CANDIDATE_NOT_FOUND");
  });

  test("candidate without template returns NO_VERIFICATION_TEMPLATE", () => {
    const state = stateWithCandidate({
      id: "test_missing_template",
      domain: "wealth_income",
      category: "income",
      title: "测试缺失模板",
      description: "测试用候选",
      verificationTemplateId: "missing_template",
    });

    const output = runVerificationEngine({ state, result: "测试缺失模板" });

    expect(output.ok).toBe(false);
    expect(output.engine).toBe("verification");
    expect(output.error?.code).toBe("NO_VERIFICATION_TEMPLATE");
    expect(output.error?.message).toBe("No verification template found.");
  });

  test("result library candidate takes precedence over active goal candidate snapshots", () => {
    const state = stateWithCandidate({
      id: "stale_wealth_001",
      domain: "wealth_income",
      category: "income",
      title: "获得副业收入",
      description: "测试用过期候选",
      verificationTemplateId: "missing_template",
    });

    const output = runVerificationEngine({ state, result: "获得副业收入" });

    expect(output.ok).toBe(true);
    expect(output.patch).toEqual({
      verificationGoal: "30天内获得第一笔副业收入或累计≥1000元",
    });
  });

  test("successful patch only contains verificationGoal and passes contracts", () => {
    const state = stateWithResult("获得副业收入");

    const output = runVerificationEngine({ state, result: "获得副业收入" });

    expect(Object.keys(output.patch ?? {})).toEqual(["verificationGoal"]);
    expect(validatePatchFields("verification", output.patch)).toBe(true);
    expect(validateEngineResult(output)).toBe(true);
  });

  test("does not mutate the provided conversation state", () => {
    const state = stateWithResult("获得副业收入");
    const before = structuredClone(state);

    runVerificationEngine({ state, result: "获得副业收入" });

    expect(state).toEqual(before);
  });

  test("does not return forbidden downstream or state fields", () => {
    const state = stateWithResult("获得副业收入");

    const output = runVerificationEngine({ state, result: "获得副业收入" });

    expect(output.patch).not.toHaveProperty("stages");
    expect(output.patch).not.toHaveProperty("blueprint");
    expect(output.patch).not.toHaveProperty("currentStep");
    expect(output.patch).not.toHaveProperty("currentAction");
    expect(output.patch).not.toHaveProperty("result");
    expect(output.patch).not.toHaveProperty("domain");
  });

  test("does not call fetch or an LLM", () => {
    const state = stateWithResult("获得副业收入");
    const originalFetch = globalThis.fetch;
    const fetchSpy = vi.fn();
    globalThis.fetch = fetchSpy;

    try {
      runVerificationEngine({ state, result: "获得副业收入" });
    } finally {
      globalThis.fetch = originalFetch;
    }

    expect(fetchSpy).not.toHaveBeenCalled();
  });
});
