import { describe, expect, test } from "vitest";

import { createConversationState, createGoal, type ConversationState } from "../../src/core/conversation-state";
import { getFixedCandidateSet } from "../../src/core/input-router";
import { runResultConfirmEngine } from "../../src/core/result-confirm-engine";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";
import { runResultClarificationPipeline } from "../../src/core/kernel";

type PipelineResult = ReturnType<typeof runResultClarificationPipeline>;

function activeGoalFromResult(result: PipelineResult) {
  return activeGoal(result.state);
}

function activeGoal(state: ConversationState) {
  const activeGoalId = state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  return state.goals[activeGoalId];
}

function ask(rawInput: string): ConversationState {
  const state = createGoal(createConversationState(), rawInput);
  const result = runResultClarificationOrchestrator({ state, userInput: rawInput });

  return applyResultClarificationOrchestratorResult(state, result);
}

function choose(state: ConversationState, userInput: string) {
  const result = runResultClarificationOrchestrator({ state, userInput });

  return {
    result,
    state: applyResultClarificationOrchestratorResult(state, result),
  };
}

function selectedCandidate(state: ConversationState, option: "A" | "B" | "C" | "D" | "E") {
  const candidate = state.activeCandidateSet?.candidates.find((item) => item.option === option);

  if (!candidate) {
    throw new Error(`Expected candidate ${option}`);
  }

  return candidate;
}

describe("candidate id binding regression", () => {
  test("Test 1: A binds current candidateId and result for agency candidates", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: "A" });
    const goal = activeGoalFromResult(result);
    const candidate = selectedCandidate(result.state, "A");

    expect(goal.result).toBe("获得经济选择权");
    expect(goal.resultCandidateId).toBe(candidate.candidateId);
    expect(candidate.candidateId).toBe("A001");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("abstract_agency");
    expect(result.state.activeCandidateSet?.consumed).toBe(true);
    expect(["result_confirming", "verification"]).toContain(result.state.currentStep);
    expect(goal.verificationGoal).not.toContain("连续执行计划30天");
  });

  test.each([
    ["B", "获得职业选择权"],
    ["C", "获得生活地点选择权"],
    ["D", "获得时间自主权"],
  ] as const)("Test 2: %s binds current candidate result %s", (choice, expectedResult) => {
    const result = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: choice });
    const goal = activeGoalFromResult(result);
    const candidate = selectedCandidate(result.state, choice);

    expect(goal.result).toBe(expectedResult);
    expect(goal.result).toBe(candidate.result);
    expect(goal.resultCandidateId).toBe(candidate.candidateId);
  });

  test("Test 3: E consumes candidates and enters free_text_pending without writing result", () => {
    const asked = ask("我想有选择权");
    const selected = choose(asked, "E").state;

    expect(activeGoal(selected).result).toBeUndefined();
    expect(selected.currentStep).toBe("free_text_pending");
    expect(selected.activeCandidateSet?.consumed).toBe(true);

    const freeText = choose(selected, "我自己描述一个结果");
    expect(freeText.result.consumedBy).toBe("free_text_handler");
    expect(activeGoal(freeText.state).freeTextResult).toBe("我自己描述一个结果");
  });

  test("Test 4: property A binds property candidate and never becomes side income", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "A" });
    const goal = activeGoalFromResult(result);
    const candidate = selectedCandidate(result.state, "A");
    const stateText = JSON.stringify(result.state);

    expect(goal.result).toBe("买到一套目标房产");
    expect(goal.resultCandidateId).toBe("P001");
    expect(goal.resultCandidateId).toBe(candidate.candidateId);
    expect(stateText).not.toContain("副业收入");
    expect(stateText).not.toContain("你更想通过它获得哪种收入");
  });

  test("Test 5: consumed candidateSet cannot confirm a stale candidate again", () => {
    const asked = ask("我想有选择权");
    const first = choose(asked, "A").state;
    const beforeResult = activeGoal(first).result;
    const repeated = runResultClarificationOrchestrator({ state: first, userInput: "A" });
    const after = applyResultClarificationOrchestratorResult(first, repeated);

    expect(repeated.ok).toBe(false);
    expect(repeated.error?.code).toMatch(/CANDIDATE_SET_ALREADY_CONSUMED|INVALID_OPTION_CHOICE|NO_ACTIVE_CANDIDATE_SET/);
    expect(activeGoal(after).result).toBe(beforeResult);
    expect(after.activeCandidateSet?.candidateSetId).toBe("abstract_agency");
    expect(after.activeCandidateSet?.consumed).toBe(true);
  });

  test("Test 6: Result Confirm cannot confirm without activeCandidateSet", () => {
    const state = createGoal(createConversationState(), "我想有选择权");
    const result = runResultConfirmEngine({ state, userChoice: "A" });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toMatch(/NO_ACTIVE_CANDIDATE_SET|INVALID_OPTION_CHOICE/);
    expect(activeGoal(state).result).toBeUndefined();
  });

  test("Test 7: selection reads current activeCandidateSetId, not stale goal or last ids", () => {
    const state = ask("我想买别墅");
    const staleSet = getFixedCandidateSet("abstract_agency");

    if (!state.activeGoalId || !staleSet) {
      throw new Error("Expected setup state");
    }

    const poisoned: ConversationState = {
      ...state,
      lastCandidateSetId: "abstract_agency",
      goals: {
        ...state.goals,
        [state.activeGoalId]: {
          ...activeGoal(state),
          activeCandidateSet: {
            ...staleSet,
            status: "active",
            consumed: false,
            createdAt: Date.now(),
            candidates: staleSet.candidates.map((candidate) => ({
              ...candidate,
              result: candidate.result ?? candidate.label,
              domain: candidate.mappedDomain,
              intentType: candidate.mappedIntentType,
            })),
          },
        },
      },
    };

    const selected = choose(poisoned, "A").state;
    const goal = activeGoal(selected);

    expect(selected.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(goal.result).toBe("买到一套目标房产");
    expect(goal.resultCandidateId).toBe("P001");
    expect(goal.result).not.toBe("获得经济选择权");
  });

  test("Test 8: option choice blocks retrieval, fallback, intent, and LLM-style handlers", () => {
    const asked = ask("我想有选择权");
    const selection = choose(asked, "A");

    expect(selection.result.consumedBy).toBe("option_choice_handler");
    expect(selection.result.meta.handlerCalled).toBe("option_choice_handler");
    expect(selection.result.meta.blockedHandlers).toEqual(
      expect.arrayContaining(["result_retrieval_handler", "unknown_fallback_handler", "result_confirm_handler"]),
    );
    expect(selection.state.history.map((item) => item.reason)).not.toContain("rco_result_candidates_retrieved");
  });

  test("Test 9: A-D advances currentStep beyond selection states", () => {
    const selected = choose(ask("我想有选择权"), "A").state;

    expect(["result_confirming", "verification"]).toContain(selected.currentStep);
    expect(["fallback_disambiguation", "unknown_disambiguation", "result_selecting"]).not.toContain(selected.currentStep);
  });

  test("Test 10: history records candidate_selected and version increments once", () => {
    const asked = ask("我想有选择权");
    const beforeVersion = asked.version;
    const selected = choose(asked, "A").state;
    const event = selected.history.find((item) => item.reason === "candidate_selected");

    expect(selected.version).toBe(beforeVersion + 1);
    expect(event?.candidateSetId).toBe("abstract_agency");
    expect(event?.patch).toMatchObject({
      candidateId: "A001",
      option: "A",
      result: "获得经济选择权",
    });
  });

  test.each([
    ["我想有选择权", "A", "获得经济选择权", "连续执行计划30天"],
    ["我想买别墅", "A", "买到一套目标房产", "副业收入"],
  ] as const)("regression: %s -> %s binds fixed result", (rawInput, choice, expectedResult, forbiddenText) => {
    const result = runResultClarificationPipeline({ rawInput, userChoice: choice });
    const goal = activeGoalFromResult(result);

    expect(goal.result).toBe(expectedResult);
    expect(JSON.stringify(result.state)).not.toContain(forbiddenText);
  });

  test("regression: 我想成功 -> A enters project work follow-up without binding first-layer direction", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想成功", userChoice: "A" });
    const goal = activeGoalFromResult(result);

    expect(goal.result).toBeUndefined();
    expect(goal.resultCandidateId).toBeUndefined();
    expect(result.state.currentStep).toBe("result_depth_followup");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("project_work_followup");
    expect(JSON.stringify(result.state)).not.toContain("连续执行计划30天");
  });

  test("regression: project work follow-up A binds second-level candidateId and actionable result", () => {
    const firstLayer = choose(ask("我想成功"), "A").state;
    const secondLayer = choose(firstLayer, "A").state;
    const goal = activeGoal(secondLayer);

    expect(goal.result).toBe("完成一个可上线 App 或产品");
    expect(goal.resultCandidateId).toBe("project_work_followup_a");
    expect(secondLayer.currentStep).toBe("result_confirming");
  });

  test("regression: money uncertainty A binds current candidate and does not ask income source again", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想赚钱但不知道做什么", userChoice: "A" });
    const goal = activeGoalFromResult(result);

    expect(goal.result).toBe("获得第一笔副业收入");
    expect(goal.resultCandidateId).toBe("wealth_followup_a");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("wealth_followup");
    expect(result.state.activeCandidateSet?.consumed).toBe(true);
    expect(JSON.stringify(result.state)).not.toContain("你更想通过它获得哪种收入");
  });
});
