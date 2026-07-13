import { describe, expect, test } from "vitest";

import {
  createConversationState,
  createGoal,
  handleUserInputForGoalSwitch,
  markCandidateQuestionAsked,
  transitionStep,
} from "../../src/core/conversation-state";

describe("goal switch P0 regression", () => {
  test("abstract supplement does not trigger goal switch while clarification target is locked", () => {
    const initial = createGoal(createConversationState(), "我想赚钱但不知道做什么");
    const goalId = initial.activeGoalId!;
    const asking = markCandidateQuestionAsked(initial, {
      questionId: "money_direction_split",
      candidateSetId: "money-direction-v1",
      target: {
        goalId,
        rawInput: "我想赚钱但不知道做什么",
        normalizedGoal: "赚钱",
        targetType: "result",
      },
    });

    const next = handleUserInputForGoalSwitch(asking, "我想改变命运");

    expect(next.activeGoalId).toBe(goalId);
    expect(next.switchPending).toBeUndefined();
    expect(next.activeClarificationTarget).toMatchObject({
      goalId,
      normalizedGoal: "赚钱",
      targetType: "result",
    });
    expect(next.history.at(-1)?.reason).toBe("clarification_target_locked");
  });

  test("selecting B while switchPending exists consumes pending and activates the new goal", () => {
    const pending = handleUserInputForGoalSwitch(createGoal(createConversationState(), "我想赚钱"), "我想变美");
    const oldGoalId = pending.activeGoalId!;

    const next = handleUserInputForGoalSwitch(pending, "b");
    const newGoalId = next.activeGoalId!;

    expect(next.switchPending).toBeUndefined();
    expect(newGoalId).not.toBe(oldGoalId);
    expect(next.goals[oldGoalId].status).toBe("abandoned");
    expect(next.goals[newGoalId]).toMatchObject({
      rawInput: "我想变美",
      goalIdentity: "appearance",
      status: "active",
    });
  });

  test("free text pending treats the next user input as the current clarification answer", () => {
    const initial = createGoal(createConversationState(), "我想改变命运");
    const goalId = initial.activeGoalId!;
    const asking = markCandidateQuestionAsked(initial, {
      questionId: "abstract_state_grounding_split",
      candidateSetId: "grounding-options-v1",
      target: {
        goalId,
        rawInput: "我想改变命运",
        normalizedGoal: "改变命运",
        targetType: "result",
      },
    });
    const freeText = transitionStep(asking, "free_text_pending", "none_of_above_selected");

    const next = handleUserInputForGoalSwitch(freeText, "做自媒体赚到钱");

    expect(next.activeGoalId).toBe(goalId);
    expect(next.switchPending).toBeUndefined();
    expect(next.currentStep).toBe("result_confirming");
    expect(next.goals[goalId].result).toBe("做自媒体赚到钱");
    expect(next.activeClarificationTarget).toBeUndefined();
  });
});
