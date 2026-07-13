import { describe, expect, test } from "vitest";

import { applyEnginePatch, createConversationState, createGoal, transitionStep } from "../conversation-state";
import { validateEngineResult } from "../engine-contract";
import { runIntentEngine } from "./intent-engine";

describe("kernel intent engine integration", () => {
  test("returns an engine-contract-valid intent patch with domain only", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    const result = runIntentEngine({ state, userInput: "我想赚钱" });

    expect(result.ok).toBe(true);
    expect(result.engine).toBe("intent");
    expect(result.patch).toEqual({ domain: "wealth_income" });
    expect(Object.keys(result.patch ?? {})).toEqual(["domain"]);
    expect(validateEngineResult(result)).toBe(true);
  });

  test("allows the conversation state engine to merge intent output and advance one step", () => {
    const state = createGoal(createConversationState(), "我想考过电工证");
    const result = runIntentEngine({ state, userInput: "我想考过电工证" });

    expect(result.ok).toBe(true);

    const patched = applyEnginePatch(state, "intent", result.patch);
    const next = transitionStep(patched, "result_selecting", "domain ready");

    expect(patched.goals[patched.activeGoalId!].domain).toBe("exam_certificate");
    expect(next.currentStep).toBe("result_selecting");
  });

  test("does not mutate conversation state or transition steps", () => {
    const state = createGoal(createConversationState(), "我想脱单");
    const before = structuredClone(state);

    runIntentEngine({ state, userInput: "我想脱单" });

    expect(state).toEqual(before);
  });

  test("returns unknown as a valid low-confidence intent patch for unresolved input", () => {
    const state = createGoal(createConversationState(), "今天外面下雨了");

    const result = runIntentEngine({ state, userInput: "今天外面下雨了" });

    expect(result).toMatchObject({
      ok: true,
      engine: "intent",
      patch: { domain: "unknown" },
      meta: {
        confidence: expect.any(Number),
        reason: "unknown_domain",
      },
    });
    expect(result.meta?.confidence).toBeLessThanOrEqual(0.4);
    expect(validateEngineResult(result)).toBe(true);
  });

  test.each(["我想有底气", "我想变好", "我想更自信", "我想不内耗", "我想安心", "我想有安全感"])(
    "%s is classified as abstract emotional need",
    (userInput) => {
      const state = createGoal(createConversationState(), userInput);

      const result = runIntentEngine({ state, userInput });

      expect(result.ok).toBe(true);
      expect(result.patch).toEqual({
        domain: "abstract_state",
        intentType: "emotional_need",
      });
      expect(validateEngineResult(result)).toBe(true);
    },
  );
});
