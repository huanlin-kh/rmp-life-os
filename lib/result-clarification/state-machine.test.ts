import { describe, expect, it } from "vitest";

import cases from "../../docs/testing/ai-result-clarification-100-cases.json";
import {
  ClarificationStateMachine,
  RESULT_CANDIDATE_LIBRARY,
  SEMANTIC_CLASSES,
  SEMANTIC_RESULT_ENTRIES,
  normalizeToSemanticClass,
  type RegressionCase,
  runClarificationRegression,
} from "./state-machine";

describe("AI result clarification state machine", () => {
  it("deduplicates repeated wealth inputs without triggering goal switch", () => {
    const machine = new ClarificationStateMachine();

    const first = machine.submit("我想赚钱");
    const second = machine.submit("我想赚钱但不知道做什么");
    const third = machine.submit("我想赚钱");

    expect(first.type).toBe("candidate_selection");
    expect(first.domain).toBe("wealth_income");
    expect(second.type).toBe("duplicate_goal");
    expect(second.stage).toBe("choosing_result");
    expect(third.type).toBe("duplicate_goal");
    expect(machine.getState().pendingSwitch).toBeNull();
  });

  it("requires confirmation before switching to a different goal", () => {
    const machine = new ClarificationStateMachine();

    machine.submit("我想赚钱");
    const output = machine.submit("我想变美");

    expect(output.type).toBe("goal_switch_confirmation");
    if (output.type !== "goal_switch_confirmation") {
      throw new Error("Expected goal switch confirmation output");
    }
    expect(output.options.map((option) => option.action)).toEqual([
      "continue_current",
      "switch_goal",
      "create_new_goal",
    ]);
    expect(machine.getState().stage).toBe("goal_switch_pending");
  });

  it("keeps candidate options inside the locked domain", () => {
    const machine = new ClarificationStateMachine();

    const wealth = machine.submit("我想赚钱");
    const appearance = new ClarificationStateMachine().submit("我想变美");

    expect(wealth.type).toBe("candidate_selection");
    if (wealth.type !== "candidate_selection") {
      throw new Error("Expected wealth candidate output");
    }
    expect(wealth.candidates.every((candidate) => candidate.domain === "wealth_income")).toBe(true);
    expect(wealth.candidates.some((candidate) => /减肥|体重|穿搭|皮肤/.test(candidate.text))).toBe(false);

    expect(appearance.type).toBe("candidate_selection");
    if (appearance.type !== "candidate_selection") {
      throw new Error("Expected appearance candidate output");
    }
    expect(appearance.candidates.every((candidate) => candidate.domain === "appearance")).toBe(true);
    expect(appearance.candidates.some((candidate) => /副业|收入|存款|赚钱/.test(candidate.text))).toBe(false);
  });

  it("does not converge vision or means inputs as final results", () => {
    const success = new ClarificationStateMachine().submit("我想成功");
    const startup = new ClarificationStateMachine().submit("我想创业");

    expect(success.type).toBe("clarification_needed");
    if (success.type !== "clarification_needed") {
      throw new Error("Expected vision clarification output");
    }
    expect(success.reason).toBe("vision_is_not_result");
    expect(success.stage).not.toBe("converged");

    expect(startup.type).toBe("clarification_needed");
    if (startup.type !== "clarification_needed") {
      throw new Error("Expected means clarification output");
    }
    expect(startup.reason).toBe("means_is_not_result");
    expect(startup.stage).not.toBe("converged");
  });

  it("advances after A/B/C/D selection and does not repeat the same question", () => {
    const machine = new ClarificationStateMachine();

    const first = machine.submit("我想赚钱");
    const selected = machine.submit("A");

    expect(first.type).toBe("candidate_selection");
    expect(selected.type).toBe("result_confirmation");
    if (first.type !== "candidate_selection" || selected.type !== "result_confirmation") {
      throw new Error("Expected candidate selection followed by result confirmation");
    }
    expect(selected.confirmedResult).toBe(first.candidates[0].text);
    expect(machine.getState().stage).toBe("confirming_result");
    expect(machine.getState().lastPromptFingerprint).not.toBe(first.promptFingerprint);
  });

  it("normalizes unlimited expressions into the fixed 20 semantic classes", () => {
    expect(SEMANTIC_CLASSES).toHaveLength(20);
    expect(normalizeToSemanticClass("我想赚钱但不知道做什么").semanticClass).toBe("wealth");
    expect(normalizeToSemanticClass("我想拿大厂Offer").semanticClass).toBe("career");
    expect(normalizeToSemanticClass("我想做项目变现").semanticClass).toBe("startup");
    expect(normalizeToSemanticClass("我想提升穿搭和气质").semanticClass).toBe("appearance");
  });

  it("maps each semantic class to isolated finite result entrances", () => {
    expect(SEMANTIC_RESULT_ENTRIES.wealth.map((entry) => entry.text)).toEqual([
      "获得副业收入",
      "增加月收入",
      "获得第一桶金",
      "获得稳定现金流",
    ]);
    expect(SEMANTIC_RESULT_ENTRIES.health.some((entry) => /赚钱|收入|副业/.test(entry.text))).toBe(false);
    expect(SEMANTIC_RESULT_ENTRIES.appearance.some((entry) => /赚钱|收入|副业/.test(entry.text))).toBe(false);
  });

  it("does not jump directly from raw input to final result before semantic result selection", () => {
    const machine = new ClarificationStateMachine();
    const output = machine.submit("我想每月多赚5000");

    expect(output.type).toBe("candidate_selection");
    if (output.type !== "candidate_selection") {
      throw new Error("Expected semantic result entrance selection");
    }
    expect(output.semanticClass).toBe("wealth");
    expect(output.candidates.map((candidate) => candidate.text)).toEqual([
      "获得副业收入",
      "增加月收入",
      "获得第一桶金",
      "获得稳定现金流",
    ]);
  });

  it("treats money refinements as part of an existing life vision instead of a goal switch", () => {
    const machine = new ClarificationStateMachine();

    const first = machine.submit("我想改变命运");
    const refined = machine.submit("我想有很多钱");

    expect(first.type).toBe("clarification_needed");
    expect(refined.type).toBe("candidate_selection");
    expect(refined.domain).toBe("wealth_income");
    expect(machine.getState().pendingSwitch).toBeNull();
    if (refined.type !== "candidate_selection") {
      throw new Error("Expected wealth candidate selection");
    }
    expect(refined.candidates.map((candidate) => candidate.text)).toEqual([
      "获得副业收入",
      "增加月收入",
      "获得第一桶金",
      "获得稳定现金流",
    ]);
  });

  it("exposes a strong result candidate library", () => {
    expect(RESULT_CANDIDATE_LIBRARY.wealth_income.length).toBeGreaterThanOrEqual(4);
    expect(RESULT_CANDIDATE_LIBRARY.appearance.length).toBeGreaterThanOrEqual(4);
    expect(
      Object.values(RESULT_CANDIDATE_LIBRARY)
        .flat()
        .every((candidate) => candidate.resultStrength === "strong"),
    ).toBe(true);
  });

  it("passes the 100-case acceptance suite above the required threshold", () => {
    const report = runClarificationRegression(cases as RegressionCase[]);

    expect(report.total).toBe(100);
    expect(report.passRate).toBeGreaterThanOrEqual(0.85);
    expect(report.failures).toEqual([]);
  });
});
