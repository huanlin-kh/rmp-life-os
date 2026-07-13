import { describe, expect, test } from "vitest";

import {
  applyEnginePatch,
  confirmGoalSwitch,
  createConversationState,
  createGoal,
  handleUserInputForGoalSwitch,
} from "../../src/core/conversation-state";

describe("Kernel Acceptance F: historical regressions", () => {
  test("F1 repeated money input does not switch goals", () => {
    const first = createGoal(createConversationState(), "我想赚钱");
    const second = handleUserInputForGoalSwitch(first, "我想赚钱");
    const third = handleUserInputForGoalSwitch(second, "我想赚钱但是不知道做什么");

    expect(Object.keys(third.goals)).toHaveLength(1);
    expect(third.switchPending).toBeUndefined();
  });

  test("F2 appearance goal keeps appearance identity without business engine assertions", () => {
    const state = createGoal(createConversationState(), "我想变美");

    expect(state.goals[state.activeGoalId!].goalIdentity).toBe("appearance");
  });

  test("F3 electrician certificate result is never stitched with money result", () => {
    const certificate = applyEnginePatch(createGoal(createConversationState(), "我想考过电工证"), "result_confirm", {
      result: "通过考试",
    });
    const oldGoalId = certificate.activeGoalId!;
    const pending = handleUserInputForGoalSwitch(certificate, "我想赚钱");
    const money = confirmGoalSwitch(pending, "switch_to_new");
    const final = applyEnginePatch(money, "result_confirm", { result: "赚到1000万" });
    const newGoalId = final.activeGoalId!;

    expect(final.goals[newGoalId].result).toBe("赚到1000万");
    expect(final.goals[oldGoalId].result).toBe("通过考试");
    expect(final.goals[newGoalId].result).not.toBe("通过考试 · 赚到1000万");
  });

  test("F4 family harmony switch clears pending and returns to intent", () => {
    const pending = handleUserInputForGoalSwitch(createGoal(createConversationState(), "我想考过教师资格证"), "我想家庭和睦");

    const next = confirmGoalSwitch(pending, "switch_to_new");

    expect(next.goals[next.activeGoalId!].goalIdentity).toBe("family_harmony");
    expect(next.switchPending).toBeUndefined();
    expect(next.currentStep).toBe("intent");
  });

  test("F5 invalid patches are not merged", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const goalId = state.activeGoalId!;

    const next = applyEnginePatch(state, "intent", {
      domain: "wealth_income",
      result: "获得副业收入",
    });

    expect(next.goals[goalId].domain).toBeUndefined();
    expect(next.goals[goalId].result).toBeUndefined();
    expect(next.status).toBe("error");
    expect(next.lastError?.code).toBe("INVALID_ENGINE_PATCH");
  });
});
