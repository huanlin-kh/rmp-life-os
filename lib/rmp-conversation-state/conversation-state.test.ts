import { describe, expect, it } from "vitest";

import {
  applyEnginePatch,
  canProceed,
  compareGoalSimilarity,
  confirmGoalSwitch,
  createConversationState,
  createGoal,
  getGoalIdentity,
  handleUserInputForGoalSwitch,
  normalizeGoal,
  transitionStep,
} from "./conversation-state";

describe("RMP Conversation State Engine", () => {
  it("creates an empty conversation state", () => {
    const state = createConversationState();

    expect(state.version).toBe(1);
    expect(state.currentStep).toBe("idle");
    expect(state.status).toBe("idle");
    expect(state.activeGoalId).toBeNull();
    expect(state.goals).toEqual({});
    expect(state.history).toEqual([]);
  });

  it("normalizes raw goals without generating candidates or domains", () => {
    expect(normalizeGoal("我想赚钱但是不知道做什么")).toBe("赚钱");
    expect(normalizeGoal("我想搞钱")).toBe("赚钱");
    expect(normalizeGoal("我想财富自由")).toBe("赚钱");
    expect(normalizeGoal("我想变漂亮")).toBe("变美");
    expect(normalizeGoal("我想颜值提升")).toBe("变美");
    expect(normalizeGoal("我想考过教师资格证")).toBe("教师资格证");
    expect(normalizeGoal("我想家庭和睦")).toBe("家庭和睦");
  });

  it("maps normalized goals to stable identities", () => {
    expect(getGoalIdentity("赚钱")).toBe("wealth_income");
    expect(getGoalIdentity("搞钱")).toBe("wealth_income");
    expect(getGoalIdentity("财富自由")).toBe("wealth_income");
    expect(getGoalIdentity("暴富")).toBe("wealth_income");
    expect(getGoalIdentity("变美")).toBe("appearance");
    expect(getGoalIdentity("变瘦")).toBe("weight_loss");
    expect(getGoalIdentity("电工证")).toBe("exam_certificate");
    expect(getGoalIdentity("改善家庭关系")).toBe("family_harmony");
    expect(getGoalIdentity("脱单")).toBe("relationship");
    expect(getGoalIdentity("拖延")).toBe("execution");
    expect(getGoalIdentity("找方向")).toBe("life_direction");
  });

  it("creates a wealth goal and pauses the old active goal on second create", () => {
    const firstState = createGoal(createConversationState(), "我想赚钱");
    const firstGoalId = firstState.activeGoalId;

    expect(firstGoalId).toBeTruthy();
    expect(firstState.currentStep).toBe("intent");
    expect(firstState.status).toBe("running");
    expect(firstState.version).toBe(2);
    expect(firstState.goals[firstGoalId!].goalIdentity).toBe("wealth_income");

    const secondState = createGoal(firstState, "我想变美");
    const secondGoalId = secondState.activeGoalId;

    expect(secondGoalId).not.toBe(firstGoalId);
    expect(secondState.goals[firstGoalId!].status).toBe("paused");
    expect(secondState.goals[secondGoalId!].status).toBe("active");
    expect(secondState.version).toBe(3);
  });

  it("compares goal similarity by stable identity family", () => {
    expect(compareGoalSimilarity("wealth_income", "wealth_income")).toBe("same_goal");
    expect(compareGoalSimilarity("wealth_income", "wealth_asset")).toBe("goal_update");
    expect(compareGoalSimilarity("wealth_income", "appearance")).toBe("new_goal");
    expect(compareGoalSimilarity("exam_certificate", "exam_certificate")).toBe("same_goal");
    expect(compareGoalSimilarity("exam_certificate", "career_offer")).toBe("new_goal");
  });

  it("does not trigger switch for repeated same-goal input", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const goalId = state.activeGoalId!;

    const next = handleUserInputForGoalSwitch(state, "我想赚钱但是不知道做什么");

    expect(next.activeGoalId).toBe(goalId);
    expect(Object.keys(next.goals)).toHaveLength(1);
    expect(next.switchPending).toBeUndefined();
    expect(next.history.at(-1)?.reason).toBe("same_goal_input");
  });

  it("enters switchPending for a different new goal", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const goalId = state.activeGoalId!;

    const next = handleUserInputForGoalSwitch(state, "我想变美");

    expect(next.activeGoalId).toBe(goalId);
    expect(Object.keys(next.goals)).toHaveLength(1);
    expect(next.status).toBe("waiting_user");
    expect(next.switchPending).toEqual({
      oldGoalId: goalId,
      newRawInput: "我想变美",
      newNormalizedGoal: "变美",
      newGoalIdentity: "appearance",
    });
  });

  it("continues old goal and clears switchPending", () => {
    const pending = handleUserInputForGoalSwitch(createGoal(createConversationState(), "我想赚钱"), "我想变美");
    const oldGoalId = pending.activeGoalId!;

    const next = confirmGoalSwitch(pending, "continue_old");

    expect(next.switchPending).toBeUndefined();
    expect(next.activeGoalId).toBe(oldGoalId);
    expect(next.goals[oldGoalId].status).toBe("active");
    expect(next.status).toBe("running");
    expect(next.history.at(-1)?.type).toBe("switch_cancelled");
  });

  it("switch_to_new abandons old goal and creates an isolated new active goal", () => {
    const withOldResult = applyEnginePatch(createGoal(createConversationState(), "我想赚钱"), "test", {
      result: "月收入达到1万元",
    }, "set_result");
    const oldGoalId = withOldResult.activeGoalId!;
    const pending = handleUserInputForGoalSwitch(withOldResult, "我想变美");

    const next = confirmGoalSwitch(pending, "switch_to_new");
    const newGoalId = next.activeGoalId!;

    expect(next.goals[oldGoalId].status).toBe("abandoned");
    expect(next.goals[newGoalId].goalIdentity).toBe("appearance");
    expect(next.goals[newGoalId].result).toBeUndefined();
    expect(next.goals[newGoalId].rawInput).toBe("我想变美");
    expect(next.switchPending).toBeUndefined();
  });

  it("create_new pauses old goal and creates an isolated new active goal", () => {
    const withOldResult = applyEnginePatch(createGoal(createConversationState(), "我想赚钱"), "test", {
      result: "赚到1000万",
    }, "set_result");
    const oldGoalId = withOldResult.activeGoalId!;
    const pending = handleUserInputForGoalSwitch(withOldResult, "我想考过电工证");

    const next = confirmGoalSwitch(pending, "create_new");
    const newGoalId = next.activeGoalId!;

    expect(next.goals[oldGoalId].status).toBe("paused");
    expect(next.goals[newGoalId].goalIdentity).toBe("exam_certificate");
    expect(next.goals[newGoalId].result).toBeUndefined();
    expect(next.goals[newGoalId].normalizedGoal).toBe("电工证");
  });

  it("updates only the active goal through engine patches", () => {
    const first = createGoal(createConversationState(), "我想赚钱");
    const oldGoalId = first.activeGoalId!;
    const second = createGoal(first, "我想变美");
    const activeGoalId = second.activeGoalId!;

    const next = applyEnginePatch(second, "result_engine", { result: "改善皮肤" }, "engine_patch");

    expect(next.goals[activeGoalId].result).toBe("改善皮肤");
    expect(next.goals[oldGoalId].result).toBeUndefined();
    expect(next.history.at(-1)?.patch).toEqual({ engineName: "result_engine", result: "改善皮肤" });
  });

  it("reports error when an engine patch attempts to modify goalId", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const goalId = state.activeGoalId!;

    const next = applyEnginePatch(state, "bad_engine", { goalId: "other" }, "bad_patch");

    expect(next.status).toBe("error");
    expect(next.lastError).toBe("PATCH_GOAL_ID_FORBIDDEN");
    expect(next.goals[goalId].goalId).toBe(goalId);
  });

  it("blocks invalid step transitions and allows valid forward/back transitions", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    const invalid = transitionStep(state, "blueprint", "skip_steps");
    expect(invalid.currentStep).toBe("intent");
    expect(invalid.status).toBe("blocked");
    expect(invalid.lastError).toBe("INVALID_STEP_TRANSITION");

    const selecting = transitionStep(state, "result_selecting", "intent_done");
    const confirming = transitionStep(selecting, "result_confirming", "selected");
    const back = transitionStep(confirming, "result_selecting", "revise");

    expect(confirming.currentStep).toBe("result_confirming");
    expect(back.currentStep).toBe("result_selecting");
  });

  it("checks whether the active goal can proceed at gated steps", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    expect(canProceed(state)).toBe(false);

    const withDomain = applyEnginePatch(state, "domain_engine", { domain: "财富" }, "set_domain");
    expect(canProceed(withDomain)).toBe(true);

    const selecting = transitionStep(withDomain, "result_selecting", "domain_done");
    expect(canProceed(selecting)).toBe(false);

    const withResult = applyEnginePatch(selecting, "result_engine", { result: "月收入达到1万元" }, "set_result");
    expect(canProceed(withResult)).toBe(true);
  });

  it("does not loop switchPending when the pending goal is repeated", () => {
    const pending = handleUserInputForGoalSwitch(createGoal(createConversationState(), "我想赚钱"), "我想变美");

    const repeatedPending = handleUserInputForGoalSwitch(pending, "我想变漂亮");

    expect(repeatedPending.switchPending).toEqual(pending.switchPending);
    expect(repeatedPending.status).toBe("waiting_user");
    expect(Object.keys(repeatedPending.goals)).toHaveLength(1);
    expect(repeatedPending.history.at(-1)?.reason).toBe("switch_pending_same_goal_input");
  });

  it("reports an error when confirming without switchPending", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    const next = confirmGoalSwitch(state, "switch_to_new");

    expect(next.status).toBe("error");
    expect(next.lastError).toBe("NO_SWITCH_PENDING");
    expect(next.activeGoalId).toBe(state.activeGoalId);
  });
});
