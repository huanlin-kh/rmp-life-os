import { describe, expect, test, vi } from "vitest";

import { VALID_BLUEPRINT_ACTION_TYPES, validateBlueprintPatch } from "../blueprint-contract";
import { BLUEPRINT_KNOWLEDGE_LIBRARY } from "../blueprint-knowledge-library";
import { createConversationState, createGoal, type ConversationState } from "../conversation-state";
import { validateEngineResult, validatePatchFields } from "../engine-contract";
import { runBlueprintRetrievalEngine } from ".";

const FORBIDDEN_PATCH_FIELDS = [
  "stages",
  "currentStageId",
  "currentGateId",
  "currentPosition",
  "currentAction",
  "verificationGoal",
  "result",
  "currentStep",
  "version",
  "history",
  "goals",
  "activeGoalId",
] as const;

const ROUTES = [
  ["获得副业收入", "wealth_001_stage_1", "wealth_001_stage_1_gate_1", "wealth_001_status_confirmed_stage_1"],
  ["获得Offer", "career_002_stage_1", "career_002_stage_1_gate_1", "career_002_stage_1_job_target_recorded"],
  ["获得证书", "exam_002_stage_1", "exam_002_stage_1_gate_1", "exam_002_stage_1_certificate_target_recorded"],
  ["减重5kg", "health_001_stage_1", "health_001_stage_1_gate_1", "health_001_stage_1_body_baseline_recorded"],
  ["改善家庭沟通", "family_001_stage_1", "family_001_stage_1_gate_1", "family_001_stage_1_conflict_baseline_recorded"],
] as const;

function stateWithPosition(
  currentStageId = "wealth_001_stage_1",
  currentGateId = "wealth_001_stage_1_gate_1",
): ConversationState {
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
        currentStageId,
        currentGateId,
        currentPosition: {
          currentStageId,
          currentGateId,
          confidence: 1,
          reason: "position_ready",
          missingEvidence: [],
        },
      },
    },
  };
}

function expectSuccessfulBlueprintRetrieval(result: ReturnType<typeof runBlueprintRetrievalEngine>) {
  expect(result.ok).toBe(true);
  expect(result.engine).toBe("blueprint_retrieval");
  expect(Object.keys(result.patch ?? {})).toEqual(["blueprint"]);
  expect(result.patch?.blueprint.keySteps.length).toBeGreaterThanOrEqual(3);
  result.patch?.blueprint.keySteps.forEach((keyStep, index) => {
    expect(keyStep.order).toBe(index + 1);
    expect(keyStep.stepId).toEqual(expect.any(String));
    expect(keyStep.stepId.trim().length).toBeGreaterThan(0);
    expect(keyStep.title).toEqual(expect.any(String));
    expect(keyStep.title.trim().length).toBeGreaterThan(0);
    expect(keyStep.successCriteria).toEqual(expect.any(String));
    expect(keyStep.successCriteria.trim().length).toBeGreaterThan(0);
    expect(keyStep.expectedEvidence).toEqual(expect.any(String));
    expect(keyStep.expectedEvidence.trim().length).toBeGreaterThan(0);
    expect(VALID_BLUEPRINT_ACTION_TYPES).toContain(keyStep.suggestedActionType);
  });
  expect(result.meta).toEqual({
    confidence: 1,
    reason: "retrieved_from_blueprint_knowledge_library",
  });
  expect(validateBlueprintPatch(result.patch)).toBe(true);
  expect(validatePatchFields("blueprint_retrieval", result.patch)).toBe(true);
  expect(validateEngineResult(result)).toBe(true);
}

describe("Blueprint Retrieval Engine", () => {
  test.each(ROUTES)("%s returns a valid blueprint", (_title, currentStageId, currentGateId, currentPositionId) => {
    const result = runBlueprintRetrievalEngine({
      state: stateWithPosition(currentStageId, currentGateId),
      currentStageId,
      currentGateId,
      currentPositionId,
    });

    expectSuccessfulBlueprintRetrieval(result);
    expect(result.patch?.blueprint).toMatchObject({
      currentStageId,
      currentGateId,
      currentPositionId,
    });
  });

  test("activeGoal missing returns NO_ACTIVE_GOAL", () => {
    const result = runBlueprintRetrievalEngine({
      state: createConversationState(),
      currentStageId: "wealth_001_stage_1",
      currentGateId: "wealth_001_stage_1_gate_1",
      currentPositionId: "wealth_001_status_confirmed_stage_1",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("blueprint_retrieval");
    expect(result.error?.code).toBe("NO_ACTIVE_GOAL");
  });

  test("currentPosition missing returns NO_POSITION", () => {
    const result = runBlueprintRetrievalEngine({
      state: createGoal(createConversationState(), "我想获得副业收入"),
      currentStageId: "wealth_001_stage_1",
      currentGateId: "wealth_001_stage_1_gate_1",
      currentPositionId: "wealth_001_status_confirmed_stage_1",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("blueprint_retrieval");
    expect(result.error?.code).toBe("NO_POSITION");
  });

  test.each(["", undefined])("currentStageId %s returns CURRENT_STAGE_ID_MISSING", (currentStageId) => {
    const result = runBlueprintRetrievalEngine({
      state: stateWithPosition(),
      currentStageId: currentStageId as string,
      currentGateId: "wealth_001_stage_1_gate_1",
      currentPositionId: "wealth_001_status_confirmed_stage_1",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("blueprint_retrieval");
    expect(result.error?.code).toBe("CURRENT_STAGE_ID_MISSING");
  });

  test.each(["", undefined])("currentGateId %s returns CURRENT_GATE_ID_MISSING", (currentGateId) => {
    const result = runBlueprintRetrievalEngine({
      state: stateWithPosition(),
      currentStageId: "wealth_001_stage_1",
      currentGateId: currentGateId as string,
      currentPositionId: "wealth_001_status_confirmed_stage_1",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("blueprint_retrieval");
    expect(result.error?.code).toBe("CURRENT_GATE_ID_MISSING");
  });

  test.each(["", undefined])("currentPositionId %s returns CURRENT_POSITION_ID_MISSING", (currentPositionId) => {
    const result = runBlueprintRetrievalEngine({
      state: stateWithPosition(),
      currentStageId: "wealth_001_stage_1",
      currentGateId: "wealth_001_stage_1_gate_1",
      currentPositionId: currentPositionId as string,
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("blueprint_retrieval");
    expect(result.error?.code).toBe("CURRENT_POSITION_ID_MISSING");
  });

  test("unknown blueprint returns BLUEPRINT_NOT_FOUND", () => {
    const result = runBlueprintRetrievalEngine({
      state: stateWithPosition(),
      currentStageId: "missing_stage",
      currentGateId: "missing_gate",
      currentPositionId: "missing_position",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("blueprint_retrieval");
    expect(result.error?.code).toBe("BLUEPRINT_NOT_FOUND");
  });

  test("successful patch only contains blueprint and no forbidden fields", () => {
    const [first] = BLUEPRINT_KNOWLEDGE_LIBRARY;
    const result = runBlueprintRetrievalEngine({
      state: stateWithPosition(first.stageId, first.gateId),
      currentStageId: first.stageId,
      currentGateId: first.gateId,
      currentPositionId: first.currentPositionId,
    });

    expectSuccessfulBlueprintRetrieval(result);

    for (const field of FORBIDDEN_PATCH_FIELDS) {
      expect(result.patch).not.toHaveProperty(field);
    }
  });

  test("offer route returns no currentAction or currentStep", () => {
    const [_title, currentStageId, currentGateId, currentPositionId] = ROUTES[1];
    const result = runBlueprintRetrievalEngine({
      state: stateWithPosition(currentStageId, currentGateId),
      currentStageId,
      currentGateId,
      currentPositionId,
    });

    expectSuccessfulBlueprintRetrieval(result);

    expect(result.patch?.blueprint).not.toHaveProperty("currentAction");
    expect(result.patch?.blueprint).not.toHaveProperty("currentStep");
  });

  test("does not mutate the provided conversation state", () => {
    const [first] = BLUEPRINT_KNOWLEDGE_LIBRARY;
    const state = stateWithPosition(first.stageId, first.gateId);
    const before = structuredClone(state);

    runBlueprintRetrievalEngine({
      state,
      currentStageId: first.stageId,
      currentGateId: first.gateId,
      currentPositionId: first.currentPositionId,
    });

    expect(state).toEqual(before);
  });

  test("does not call fetch or an LLM", () => {
    const [first] = BLUEPRINT_KNOWLEDGE_LIBRARY;
    const originalFetch = globalThis.fetch;
    const fetchSpy = vi.fn();
    globalThis.fetch = fetchSpy;

    try {
      runBlueprintRetrievalEngine({
        state: stateWithPosition(first.stageId, first.gateId),
        currentStageId: first.stageId,
        currentGateId: first.gateId,
        currentPositionId: first.currentPositionId,
      });
    } finally {
      globalThis.fetch = originalFetch;
    }

    expect(fetchSpy).not.toHaveBeenCalled();
  });
});
