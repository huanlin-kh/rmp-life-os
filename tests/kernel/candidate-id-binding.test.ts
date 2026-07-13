import { describe, expect, test } from "vitest";

import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";
import { createConversationState, createGoal, type CandidateSet, type ConversationState } from "../../src/core/conversation-state";
import { getFixedCandidateSet } from "../../src/core/input-router";
import { runResultClarificationPipeline } from "../../src/core/kernel";

interface ActiveCandidateSet {
  candidateSetId: string;
  questionId: string;
  status: "active" | "consumed";
  candidates: Array<{
    candidateId: string;
    option: "A" | "B" | "C" | "D" | "E";
    label: string;
    result: string;
    domain: string;
    intentType: string;
  }>;
  consumed: boolean;
  createdAt: number;
}

function activeGoal(state: ConversationState) {
  if (!state.activeGoalId) {
    throw new Error("Expected active goal");
  }

  return state.goals[state.activeGoalId];
}

function ask(rawInput: string): ConversationState {
  const initial = createGoal(createConversationState(), rawInput);
  const asked = runResultClarificationOrchestrator({ state: initial, userInput: rawInput });

  return applyResultClarificationOrchestratorResult(initial, asked);
}

function choose(state: ConversationState, userInput: string) {
  const result = runResultClarificationOrchestrator({ state, userInput });

  return {
    result,
    state: applyResultClarificationOrchestratorResult(state, result),
  };
}

function assertCompleteActiveCandidateSet(candidateSet: CandidateSet | undefined): asserts candidateSet is ActiveCandidateSet {
  expect(candidateSet).toBeTruthy();
  expect(candidateSet?.candidateSetId).toEqual(expect.any(String));
  expect(candidateSet?.questionId).toEqual(expect.any(String));
  expect(candidateSet?.consumed).toEqual(expect.any(Boolean));
  expect(candidateSet?.createdAt).toEqual(expect.any(Number));

  for (const candidate of candidateSet?.candidates ?? []) {
    expect(candidate).toMatchObject({
      candidateId: expect.any(String),
      option: expect.stringMatching(/^[A-E]$/),
      label: expect.any(String),
      result: expect.any(String),
      domain: expect.any(String),
      intentType: expect.any(String),
    });
  }
}

function candidateA(state: ConversationState) {
  const candidate = state.activeCandidateSet?.candidates.find((item) => item.option === "A");

  if (!candidate) {
    throw new Error("Expected candidate A");
  }

  return candidate;
}

describe("CandidateId Binding", () => {
  test("Test 1: agency A binds A001 result without guessing execution result", () => {
    const selected = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: "A" });
    const goal = activeGoal(selected.state);
    const selectedCandidate = candidateA(selected.state);

    assertCompleteActiveCandidateSet(selected.state.activeCandidateSet);
    expect(selectedCandidate).toMatchObject({
      candidateId: "A001",
      option: "A",
      label: "经济选择权",
      result: "获得经济选择权",
      domain: "wealth_income",
      intentType: "agency_need",
    });
    expect(goal.resultCandidateId).toBe("A001");
    expect(goal.result).toBe("获得经济选择权");
    expect(goal.result).not.toBe("连续执行计划30天");
  });

  test("Test 2: property A binds P001 result without falling into side income", () => {
    const selected = runResultClarificationPipeline({ rawInput: "买别墅", userChoice: "A" });
    const goal = activeGoal(selected.state);
    const selectedCandidate = candidateA(selected.state);

    expect(selectedCandidate).toMatchObject({
      candidateId: "P001",
      option: "A",
      label: "买到一套目标房产",
      result: "买到一套目标房产",
      domain: "asset_purchase",
      intentType: "property_goal",
    });
    expect(goal.resultCandidateId).toBe("P001");
    expect(goal.result).toBe("买到一套目标房产");
    expect(goal.result).not.toBe("获得副业收入");
  });

  test("Test 3: consumed CandidateSet rejects repeated A confirmation", () => {
    const asked = ask("我想有选择权");
    const selected = choose(asked, "A").state;
    const repeated = runResultClarificationOrchestrator({ state: selected, userInput: "A" });

    expect(selected.activeCandidateSet?.consumed).toBe(true);
    expect(repeated.ok).toBe(false);
    expect(repeated.error?.code).toMatch(/CANDIDATE_SET_ALREADY_CONSUMED|NO_ACTIVE_CANDIDATE_SET|RESULT_ALREADY_SELECTED/);
    expect(repeated.consumedBy).toBe("option_choice_handler");
    expect(repeated.meta.handlerCalled).not.toBe("result_confirm_handler");
  });

  test("Test 4: selection reads current candidateSetId instead of historical goal candidate", () => {
    const state = ask("买别墅");
    const historicalSet = getFixedCandidateSet("abstract_agency");

    if (!state.activeGoalId || !historicalSet) {
      throw new Error("Expected setup state");
    }

    const withHistoricalGoalCandidate: ConversationState = {
      ...state,
      goals: {
        ...state.goals,
        [state.activeGoalId]: {
          ...activeGoal(state),
          activeCandidateSet: {
            ...historicalSet,
            status: "active",
            consumed: false,
            createdAt: Date.now(),
            candidates: historicalSet.candidates.map((candidate) => ({
              ...candidate,
              domain: candidate.mappedDomain,
              intentType: candidate.mappedIntentType,
            })),
          },
        },
      },
    };

    const selected = choose(withHistoricalGoalCandidate, "A").state;
    const goal = activeGoal(selected);

    expect(selected.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(goal.resultCandidateId).toBe("P001");
    expect(goal.result).toBe("买到一套目标房产");
    expect(goal.result).not.toBe("获得经济选择权");
  });

  test("Test 5: choosing A does not call Result Retrieval, Intent, or UnknownFallback", () => {
    const asked = ask("我想有选择权");
    const selection = choose(asked, "A");

    expect(selection.result.consumedBy).toBe("option_choice_handler");
    expect(selection.result.nextStep).toBe("result_confirming");
    expect(selection.result.meta.blockedHandlers).toEqual(
      expect.arrayContaining(["result_retrieval_handler", "unknown_fallback_handler", "result_confirm_handler"]),
    );
    expect(selection.result.meta.handlerCalled).not.toBe("result_retrieval_handler");
    expect(selection.result.meta.handlerCalled).not.toBe("unknown_fallback_handler");
  });

  test("Test 6: choosing A produces exactly one bound Result", () => {
    const selected = choose(ask("我想有选择权"), "A").state;
    const resultWrites = selected.history.filter((item) => {
      const patch = item.patch as { activeGoalPatch?: { result?: string } } | undefined;

      return Boolean(patch?.activeGoalPatch?.result);
    });

    expect(activeGoal(selected).result).toBe("获得经济选择权");
    expect(resultWrites).toHaveLength(1);
  });

  test("Test 7: candidateId, result, and verification stay bound to the same selected candidate", () => {
    const selected = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: "A" });
    const goal = activeGoal(selected.state);
    const selectedCandidate = candidateA(selected.state);

    expect(goal.resultCandidateId).toBe(selectedCandidate.candidateId);
    expect(goal.result).toBe(selectedCandidate.result);
    expect(goal.verificationGoal).toContain(selectedCandidate.result);
    expect(goal.verificationGoal).not.toContain("连续执行计划30天");
  });

  test("Test 8: history records candidate_selected with candidateId", () => {
    const selected = choose(ask("我想有选择权"), "A").state;
    const event = selected.history.find((item) => item.reason === "candidate_selected");

    expect(event?.candidateSetId).toBe("abstract_agency");
    expect(event?.patch).toMatchObject({
      candidateId: "A001",
      result: "获得经济选择权",
      option: "A",
    });
  });

  test("Test 9: selecting A increments version", () => {
    const asked = ask("我想有选择权");
    const selected = choose(asked, "A").state;

    expect(selected.version).toBe(asked.version + 1);
  });

  test("Test 10: selecting A advances beyond result_selecting", () => {
    const selected = choose(ask("我想有选择权"), "A").state;

    expect(["result_confirming", "verification"]).toContain(selected.currentStep);
    expect(selected.currentStep).not.toBe("result_selecting");
  });
});
