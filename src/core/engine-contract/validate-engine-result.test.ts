import { describe, expect, test } from "vitest";
import { validateEngineResult, validatePatchFields } from "./validate-engine-result";
import type { EngineResult } from "./types";

const validBlueprintPatch = {
  blueprint: {
    currentStageId: "stage-1",
    currentGateId: "gate-1",
    currentPositionId: "position-1",
    keySteps: [
      {
        stepId: "step-1",
        title: "Do next thing",
        description: "Complete the next thing.",
        order: 1,
        successCriteria: "Evidence exists",
        expectedEvidence: "Screenshot",
        suggestedActionType: "record",
      },
      {
        stepId: "step-2",
        title: "Review evidence",
        description: "Review the collected evidence.",
        order: 2,
        successCriteria: "Evidence has been reviewed",
        expectedEvidence: "Review notes",
        suggestedActionType: "review",
      },
      {
        stepId: "step-3",
        title: "Submit summary",
        description: "Submit a short summary.",
        order: 3,
        successCriteria: "Summary submitted",
        expectedEvidence: "Submitted summary",
        suggestedActionType: "submit",
      },
    ],
  },
};

describe("engine contract validation", () => {
  test("intent patch only contains domain", () => {
    expect(validatePatchFields("intent", { domain: "wealth_income" })).toBe(true);
  });

  test("intent patch fails when it contains result", () => {
    expect(validatePatchFields("intent", { domain: "wealth_income", result: "earn income" })).toBe(false);
  });

  test("result_retrieval patch only contains resultCandidates", () => {
    expect(
      validatePatchFields("result_retrieval", {
        resultCandidates: [
          {
            id: "income-1",
            title: "Earn side income",
            domain: "wealth_income",
            category: "income",
            description: "Earn income outside the main job.",
            verificationTemplateId: "vt-income-1",
          },
        ],
      }),
    ).toBe(true);
  });

  test("result_retrieval patch fails when it contains verificationGoal", () => {
    expect(
      validatePatchFields("result_retrieval", {
        resultCandidates: [],
        verificationGoal: "30 days to first income",
      }),
    ).toBe(false);
  });

  test("result_confirm patch only contains result", () => {
    expect(validatePatchFields("result_confirm", { result: "earn first side income" })).toBe(true);
  });

  test("result_confirm patch fails when it contains currentStep", () => {
    expect(validatePatchFields("result_confirm", { result: "earn income", currentStep: "verification" })).toBe(false);
  });

  test("verification patch contains verificationGoal", () => {
    expect(validatePatchFields("verification", { verificationGoal: "show first paid order" })).toBe(true);
  });

  test("verification patch fails when it contains stages", () => {
    expect(validatePatchFields("verification", { verificationGoal: "show first paid order", stages: [] })).toBe(false);
  });

  test("blueprint patch contains blueprint", () => {
    expect(validatePatchFields("blueprint", validBlueprintPatch)).toBe(true);
  });

  test("blueprint patch fails when it contains currentAction", () => {
    expect(
      validatePatchFields("blueprint", {
        ...validBlueprintPatch,
        currentAction: { actionId: "action-1" },
      }),
    ).toBe(false);
  });

  test("patch fails when it contains goalId", () => {
    expect(validatePatchFields("intent", { domain: "wealth_income", goalId: "goal-1" })).toBe(false);
  });

  test("patch fails when it contains version", () => {
    expect(validatePatchFields("intent", { domain: "wealth_income", version: 2 })).toBe(false);
  });

  test("ok true fails when patch is missing", () => {
    const result: EngineResult<unknown> = { ok: true, engine: "intent" };

    expect(validateEngineResult(result)).toBe(false);
  });

  test("ok false fails when error is missing", () => {
    const result: EngineResult<unknown> = { ok: false, engine: "intent" };

    expect(validateEngineResult(result)).toBe(false);
  });

  test("result_confirm rejects a stitched result", () => {
    expect(validatePatchFields("result_confirm", { result: "考过电工证 · 赚到1000万" })).toBe(false);
  });
});
