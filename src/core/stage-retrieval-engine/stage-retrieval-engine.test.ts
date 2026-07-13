import { describe, expect, test, vi } from "vitest";

import { createConversationState, createGoal, type ConversationState } from "../conversation-state";
import { validateEngineResult, validatePatchFields } from "../engine-contract";
import { validateStagePatch } from "../stage-contract";
import { runStageRetrievalEngine } from ".";

const FORBIDDEN_RESULT_FIELDS = [
  "currentStep",
  "result",
  "verificationGoal",
  "blueprint",
  "currentAction",
  "version",
  "history",
  "goals",
  "activeGoalId",
] as const;

function stateWithVerificationGoal(verificationGoal = "验证目标"): ConversationState {
  const state = createGoal(createConversationState(), "我想完成一个结果");
  const activeGoalId = state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  return {
    ...state,
    goals: {
      ...state.goals,
      [activeGoalId]: {
        ...state.goals[activeGoalId],
        verificationGoal,
      },
    },
  };
}

function expectSuccessfulStageRetrieval(
  result: ReturnType<typeof runStageRetrievalEngine>,
  { requireStageStatuses = false }: { requireStageStatuses?: boolean } = {},
) {
  expect(result.ok).toBe(true);
  expect(result.engine).toBe("stage_retrieval");
  expect(Object.keys(result.patch ?? {})).toEqual(["stages"]);
  expect(result.patch?.stages).toHaveLength(4);
  expect(result.patch).not.toHaveProperty("blueprint");
  expect(result.patch).not.toHaveProperty("currentAction");
  expect(result.patch).not.toHaveProperty("currentStep");
  expect(validateStagePatch(result.patch)).toBe(true);
  expect(validatePatchFields("stage_retrieval", result.patch)).toBe(true);
  expect(validateEngineResult(result)).toBe(true);

  if (requireStageStatuses) {
    expect(result.patch?.stages[0].status).toBe("current");
    expect(result.patch?.stages.slice(1).every((stage) => stage.status === "locked")).toBe(true);
    expect(result.patch?.stages[0].gates[0].status).toBe("current");
    expect(result.patch?.stages[0].gates.slice(1).every((gate) => gate.status === "locked")).toBe(true);
    expect(result.patch?.stages.slice(1).flatMap((stage) => stage.gates).every((gate) => gate.status === "locked")).toBe(
      true,
    );
  }
}

describe("Stage Retrieval Engine", () => {
  test.each([
    ["获得副业收入", "wealth_001", "vt_income"],
    ["获得Offer", "career_002", "vt_career_opportunity"],
    ["获得证书", "exam_002", "vt_credential"],
    ["减重5kg", "health_001", "vt_body_management"],
    ["改善家庭沟通", "family_001", "vt_family_relationship"],
  ])("%s returns 4 stages from the Stage Library", (title, resultCandidateId, verificationTemplateId) => {
    const state = stateWithVerificationGoal();

    const result = runStageRetrievalEngine({ state, resultCandidateId, verificationTemplateId });

    expectSuccessfulStageRetrieval(result, {
      requireStageStatuses: title === "获得副业收入" || title === "获得证书",
    });
  });

  test("activeGoal missing returns NO_ACTIVE_GOAL", () => {
    const result = runStageRetrievalEngine({
      state: createConversationState(),
      resultCandidateId: "wealth_001",
      verificationTemplateId: "vt_income",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("stage_retrieval");
    expect(result.error?.code).toBe("NO_ACTIVE_GOAL");
  });

  test("verificationGoal missing returns NO_VERIFICATION_GOAL", () => {
    const result = runStageRetrievalEngine({
      state: createGoal(createConversationState(), "我想获得副业收入"),
      resultCandidateId: "wealth_001",
      verificationTemplateId: "vt_income",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("stage_retrieval");
    expect(result.error?.code).toBe("NO_VERIFICATION_GOAL");
  });

  test.each(["", undefined])("resultCandidateId %s returns RESULT_CANDIDATE_ID_MISSING", (resultCandidateId) => {
    const result = runStageRetrievalEngine({
      state: stateWithVerificationGoal(),
      resultCandidateId: resultCandidateId as string,
      verificationTemplateId: "vt_income",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("stage_retrieval");
    expect(result.error?.code).toBe("RESULT_CANDIDATE_ID_MISSING");
  });

  test.each(["", undefined])(
    "verificationTemplateId %s returns VERIFICATION_TEMPLATE_ID_MISSING",
    (verificationTemplateId) => {
      const result = runStageRetrievalEngine({
        state: stateWithVerificationGoal(),
        resultCandidateId: "wealth_001",
        verificationTemplateId: verificationTemplateId as string,
      });

      expect(result.ok).toBe(false);
      expect(result.engine).toBe("stage_retrieval");
      expect(result.error?.code).toBe("VERIFICATION_TEMPLATE_ID_MISSING");
    },
  );

  test("unknown route returns STAGE_ROUTE_NOT_FOUND", () => {
    const result = runStageRetrievalEngine({
      state: stateWithVerificationGoal(),
      resultCandidateId: "missing_candidate",
      verificationTemplateId: "missing_template",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("stage_retrieval");
    expect(result.error?.code).toBe("STAGE_ROUTE_NOT_FOUND");
  });

  test("successful patch only contains stages and passes contracts", () => {
    const result = runStageRetrievalEngine({
      state: stateWithVerificationGoal(),
      resultCandidateId: "wealth_001",
      verificationTemplateId: "vt_income",
    });

    expectSuccessfulStageRetrieval(result);
  });

  test("does not mutate the provided conversation state", () => {
    const state = stateWithVerificationGoal();
    const before = structuredClone(state);

    runStageRetrievalEngine({
      state,
      resultCandidateId: "wealth_001",
      verificationTemplateId: "vt_income",
    });

    expect(state).toEqual(before);
  });

  test("does not return forbidden downstream or state fields", () => {
    const result = runStageRetrievalEngine({
      state: stateWithVerificationGoal(),
      resultCandidateId: "wealth_001",
      verificationTemplateId: "vt_income",
    });

    for (const field of FORBIDDEN_RESULT_FIELDS) {
      expect(result).not.toHaveProperty(field);
      expect(result.patch).not.toHaveProperty(field);
    }
  });

  test("does not call fetch or an LLM", () => {
    const originalFetch = globalThis.fetch;
    const fetchSpy = vi.fn();
    globalThis.fetch = fetchSpy;

    try {
      runStageRetrievalEngine({
        state: stateWithVerificationGoal(),
        resultCandidateId: "wealth_001",
        verificationTemplateId: "vt_income",
      });
    } finally {
      globalThis.fetch = originalFetch;
    }

    expect(fetchSpy).not.toHaveBeenCalled();
  });
});
