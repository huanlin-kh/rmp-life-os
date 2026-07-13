import { describe, expect, test } from "vitest";

import {
  confirmActiveResult,
  createConversationState,
  createGoal,
  type ConversationState,
} from "../../src/core/conversation-state";
import { transitionStep } from "../../src/core/conversation-state/transitions";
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

describe("result depth follow-up chain regression", () => {
  test("实现梦想 must ask greatness follow-up instead of direct confirmation", () => {
    const state = ask("实现梦想");

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.currentStep).toBe("result_depth_followup");
    expect(state.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
  });

  test("choosing concrete work/project does not enter free_text_pending", () => {
    const state = choose(ask("实现梦想"), "A");

    expect(state.currentStep).toBe("result_depth_followup");
    expect(state.currentStep).not.toBe("free_text_pending");
    expect(renderResultClarificationText(state)).not.toContain("请直接用一句话描述");
  });

  test("choosing concrete work/project opens project_work_followup", () => {
    const state = choose(ask("实现梦想"), "A");

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.activeCandidateSet?.candidateSetId).toBe("project_work_followup");
    expect(renderResultClarificationText(state)).toContain("你想先完成哪种具体作品或项目？");
  });

  test("project_work_followup contains project choices", () => {
    const state = choose(ask("实现梦想"), "A");
    const labels = state.activeCandidateSet?.candidates.map((candidate) => candidate.label);

    expect(labels).toEqual(
      expect.arrayContaining(["一个 App / 产品", "一个内容账号 / 作品集", "一篇论文 / 理论作品", "一个商业项目"]),
    );
  });

  test("choosing App/product binds actionable result and candidateId", () => {
    const selected = choose(choose(ask("实现梦想"), "A"), "A");
    const goal = activeGoal(selected);

    expect(goal.result).toBe("完成一个可上线 App 或产品");
    expect(goal.resultCandidateId).toBe("project_work_followup_a");
    expect(selected.currentStep).toBe("result_confirming");
  });

  test("only actionable result can enter verification", () => {
    const firstLayerSelected = choose(ask("实现梦想"), "A");
    const blockedConfirm = confirmActiveResult(firstLayerSelected);
    const blockedVerification = transitionStep(blockedConfirm, "verification", "user_confirmed");

    expect(activeGoal(firstLayerSelected).result).toBeUndefined();
    expect(blockedVerification.currentStep).not.toBe("verification");

    const actionableSelected = choose(firstLayerSelected, "A");
    const confirmed = confirmActiveResult(actionableSelected);
    const verified = transitionStep(confirmed, "verification", "user_confirmed");

    expect(confirmed.status).toBe("confirmed");
    expect(verified.currentStep).toBe("verification");
  });

  test("direction_only does not display completion text", () => {
    const state = choose(ask("实现梦想"), "A");

    expect(renderResultClarificationText(state)).not.toContain("结果澄清完成");
  });

  test("choosing A does not repeat the free text prompt", () => {
    const state = choose(ask("实现梦想"), "A");

    expect(renderResultClarificationText(state)).not.toContain("请直接用一句话描述");
  });
});
