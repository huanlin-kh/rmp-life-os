import { describe, expect, test } from "vitest";

import {
  applyUnknownFallbackChoice,
  handleUserInputForGoalSwitch,
} from "../../src/core/conversation-state";
import { runResultClarificationPipeline } from "../../src/core/kernel";

function enterFreeTextPending() {
  const pipeline = runResultClarificationPipeline({
    rawInput: "我想有一个好身材",
    userChoice: "",
  });

  return applyUnknownFallbackChoice(pipeline.state, "E");
}

describe("free_text_pending regression", () => {
  test("choosing E enters free_text_pending", () => {
    const state = enterFreeTextPending();

    expect(state.currentStep).toBe("free_text_pending");
  });

  test("next user input is saved as free result and consumes free_text_pending", () => {
    const pending = enterFreeTextPending();

    const next = handleUserInputForGoalSwitch(pending, "我想有一个好身材");
    const goal = next.goals[next.activeGoalId!];

    expect(goal.rawInput).toBe("我想有一个好身材");
    expect(goal.result ?? goal.freeTextResult).toBe("我想有一个好身材");
    expect(next.currentStep).not.toBe("free_text_pending");
    expect(next.currentStep).toBe("result_confirming");
    expect(next.activeCandidateSet).toBeUndefined();
    expect(goal.activeCandidateSet).toBeUndefined();
  });

  test("free text consumption does not ask the direct description prompt again", () => {
    const pending = enterFreeTextPending();

    const next = handleUserInputForGoalSwitch(pending, "我想有一个好身材");

    expect(next.history.at(-1)?.reason).not.toBe("unknown_fallback_free_text");
    expect(next.history.at(-1)?.reason).not.toBe("candidate_question_asked");
  });

  test("free text consumption does not call UnknownFallbackLayer again", () => {
    const pending = enterFreeTextPending();

    const next = handleUserInputForGoalSwitch(pending, "我想有一个好身材");

    expect(next.history.filter((item) => item.reason === "candidate_question_asked")).toHaveLength(1);
    expect(next.lastQuestionId).toBeUndefined();
    expect(next.lastCandidateSetId).toBeUndefined();
  });

  test("result or freeTextResult exists after consumption", () => {
    const pending = enterFreeTextPending();

    const next = handleUserInputForGoalSwitch(pending, "我想有一个好身材");
    const goal = next.goals[next.activeGoalId!];

    expect(goal.result ?? goal.freeTextResult).toBeTruthy();
  });

  test("history records free_text_consumed", () => {
    const pending = enterFreeTextPending();

    const next = handleUserInputForGoalSwitch(pending, "我想有一个好身材");

    expect(next.history.at(-1)).toMatchObject({
      type: "update_goal",
      reason: "free_text_consumed",
    });
  });

  test("pressing E twice does not create a free text dead loop", () => {
    const pending = enterFreeTextPending();

    const next = handleUserInputForGoalSwitch(pending, "e");
    const goal = next.goals[next.activeGoalId!];

    expect(next.currentStep).toBe("result_confirming");
    expect(goal.result ?? goal.freeTextResult).toBe("e");
  });

  test("free_text_pending consumes input even when clarification target was not persisted", () => {
    const pending = {
      ...enterFreeTextPending(),
      activeClarificationTarget: undefined,
    };

    const next = handleUserInputForGoalSwitch(pending, "我想收获爱情");
    const goal = next.goals[next.activeGoalId!];

    expect(next.history.at(-1)?.reason).toBe("free_text_consumed");
    expect(goal.result).toBe("我想收获爱情");
    expect(next.currentStep).toBe("result_confirming");
  });
});
