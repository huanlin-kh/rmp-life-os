import { describe, expect, test } from "vitest";

import {
  confirmActiveResult,
  createConversationState,
  createGoal,
  transitionStep,
  type ConversationState,
} from "../../src/core/conversation-state";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";

function activeGoal(state: ConversationState) {
  if (!state.activeGoalId) {
    throw new Error("Expected active goal");
  }

  return state.goals[state.activeGoalId];
}

function ask(rawInput: string): ConversationState {
  const state = createGoal(createConversationState(), rawInput);

  return applyResultClarificationOrchestratorResult(
    state,
    runResultClarificationOrchestrator({ state, userInput: rawInput }),
  );
}

function choose(state: ConversationState, userInput: string): ConversationState {
  return applyResultClarificationOrchestratorResult(
    state,
    runResultClarificationOrchestrator({ state, userInput }),
  );
}

function renderResultClarificationText(state: ConversationState): string {
  if (state.currentStep === "free_text_pending") {
    return "请直接用一句话描述：你真正想要达成的具体结果是什么？";
  }

  if (state.activeCandidateSet?.status === "active") {
    return [
      state.activeCandidateSet.prompt ?? "",
      ...state.activeCandidateSet.candidates.map((candidate) => `${candidate.option}. ${candidate.label}`),
    ].join("\n");
  }

  const goal = activeGoal(state);

  return goal.result ? `结果澄清完成：${goal.result}` : "";
}

describe("wealth direction depth regression", () => {
  test.each(["我想有很多钱", "我想有钱", "我想变有钱", "我想财务自由"] as const)(
    "%s must ask wealth follow-up instead of confirming",
    (rawInput) => {
      const state = ask(rawInput);

      expect(activeGoal(state).result).toBeUndefined();
      expect(state.currentStep).toBe("result_depth_followup");
      expect(state.activeCandidateSet?.candidateSetId).toBe("wealth_followup");
      expect(renderResultClarificationText(state)).not.toContain("结果澄清完成");
      expect(state.currentStep).not.toBe("verification");
    },
  );

  test("wealth follow-up uses concrete wealth choices", () => {
    const state = ask("我想有很多钱");

    expect(state.activeCandidateSet?.prompt).toContain("有很多钱");
    expect(state.activeCandidateSet?.candidates).toEqual(
      expect.arrayContaining([
        expect.objectContaining({ option: "A", result: "获得第一笔副业收入" }),
        expect.objectContaining({ option: "B", result: "每月增加3000元收入" }),
        expect.objectContaining({ option: "C", result: "存下1万元" }),
        expect.objectContaining({ option: "D", result: "找到一个可执行赚钱方向" }),
      ]),
    );
  });

  test("choosing A confirms first side income result", () => {
    const state = choose(ask("我想有很多钱"), "A");

    expect(activeGoal(state).result).toBe("获得第一笔副业收入");
    expect(state.currentStep).toBe("result_confirming");
  });

  test("choosing B confirms monthly income result", () => {
    const state = choose(ask("我想有很多钱"), "B");

    expect(activeGoal(state).result).toBe("每月增加3000元收入");
    expect(state.currentStep).toBe("result_confirming");
  });

  test("only concrete wealth result can enter verification", () => {
    const direction = ask("我想有很多钱");
    const blockedConfirm = confirmActiveResult(direction);
    const blockedVerification = transitionStep(blockedConfirm, "verification", "user_confirmed");

    expect(activeGoal(direction).result).toBeUndefined();
    expect(blockedVerification.currentStep).not.toBe("verification");

    const actionable = choose(direction, "A");
    const confirmed = confirmActiveResult(actionable);
    const verified = transitionStep(confirmed, "verification", "user_confirmed");

    expect(activeGoal(confirmed).result).toBe("获得第一笔副业收入");
    expect(verified.currentStep).toBe("verification");
  });
});
