import { describe, expect, test, vi } from "vitest";

import { createConversationState, createGoal, type ConversationState, type Stage } from "../conversation-state";
import { validateEngineResult, validatePatchFields } from "../engine-contract";
import {
  POSITION_EVALUATION_ERROR_CODES,
  runPositionEvaluationEngine,
  validatePositionPatch,
  type EvidenceRecord,
  type PositionPatch,
} from ".";

const FORBIDDEN_PATCH_FIELDS = [
  "stages",
  "blueprint",
  "currentAction",
  "verificationGoal",
  "currentStep",
  "version",
  "history",
  "goals",
  "activeGoalId",
  "result",
] as const;

function activeState(): ConversationState {
  return createGoal(createConversationState(), "我想获得副业收入");
}

function wealthStages(): Stage[] {
  return [
    stage("wealth_001_stage_1", "现状确认", "wealth_001_stage_1_gate_1"),
    stage("wealth_001_stage_2", "路径验证", "wealth_001_stage_2_gate_1"),
    stage("wealth_001_stage_3", "结果推进", "wealth_001_stage_3_gate_1"),
    stage("wealth_001_stage_4", "结果验收", "wealth_001_stage_4_gate_1"),
  ];
}

function stage(stageId: string, name: string, gateId: string): Stage {
  return {
    stageId,
    name,
    evidenceGoal: `${name} evidence goal`,
    status: stageId.endsWith("_stage_1") ? "current" : "locked",
    gates: [
      {
        gateId,
        name: `${name} gate`,
        evidence: `${name} evidence`,
        status: stageId.endsWith("_stage_1") ? "current" : "locked",
      },
    ],
  };
}

function validPatch(overrides: Partial<PositionPatch> = {}): PositionPatch {
  return {
    currentStageId: "wealth_001_stage_2",
    currentGateId: "wealth_001_stage_2_gate_1",
    currentPosition: {
      currentStageId: "wealth_001_stage_2",
      currentGateId: "wealth_001_stage_2_gate_1",
      confidence: 0.92,
      reason: "已经完成需求验证，路径验证证据达到Stage2。",
      missingEvidence: ["first_real_transaction"],
    },
    ...overrides,
  };
}

function evidence(evidenceId: string, value: EvidenceRecord["value"]): EvidenceRecord {
  return {
    evidenceId,
    value,
    source: "test",
  };
}

describe("Position Contract", () => {
  test("valid PositionPatch passes validation", () => {
    expect(validatePositionPatch(validPatch(), wealthStages())).toBe(true);
  });

  test("valid PositionPatch passes validatePatchFields for position_evaluation", () => {
    expect(validatePatchFields("position_evaluation", validPatch())).toBe(true);
  });

  test("valid EngineResult<PositionPatch> passes engine result validation", () => {
    const result = runPositionEvaluationEngine({
      state: activeState(),
      stages: wealthStages(),
      evidence: [evidence("user_interview_count", 3)],
    });

    expect(validateEngineResult(result)).toBe(true);
  });

  test("patch must contain exactly currentStageId currentGateId and currentPosition", () => {
    expect(Object.keys(validPatch())).toEqual(["currentStageId", "currentGateId", "currentPosition"]);
  });

  test.each(FORBIDDEN_PATCH_FIELDS)("patch containing %s fails validation", (field) => {
    expect(validatePositionPatch({ ...validPatch(), [field]: "forbidden" }, wealthStages())).toBe(false);
  });

  test("currentStageId must exist in stages", () => {
    expect(validatePositionPatch(validPatch({ currentStageId: "missing_stage" }), wealthStages())).toBe(false);
  });

  test("currentGateId must exist under the current stage", () => {
    expect(validatePositionPatch(validPatch({ currentGateId: "missing_gate" }), wealthStages())).toBe(false);
  });

  test("currentPosition stage and gate must mirror patch stage and gate", () => {
    const patch = validPatch({
      currentPosition: {
        ...validPatch().currentPosition,
        currentGateId: "wealth_001_stage_1_gate_1",
      },
    });

    expect(validatePositionPatch(patch, wealthStages())).toBe(false);
  });

  test.each([0, 1])("confidence boundary %s passes", (confidence) => {
    expect(
      validatePositionPatch(
        validPatch({
          currentPosition: {
            ...validPatch().currentPosition,
            confidence,
          },
        }),
        wealthStages(),
      ),
    ).toBe(true);
  });

  test.each([-0.01, 1.01, Number.NaN, Number.POSITIVE_INFINITY])("confidence %s fails", (confidence) => {
    expect(
      validatePositionPatch(
        validPatch({
          currentPosition: {
            ...validPatch().currentPosition,
            confidence,
          },
        }),
        wealthStages(),
      ),
    ).toBe(false);
  });

  test("reason must be non-empty", () => {
    expect(
      validatePositionPatch(
        validPatch({
          currentPosition: {
            ...validPatch().currentPosition,
            reason: " ",
          },
        }),
        wealthStages(),
      ),
    ).toBe(false);
  });

  test("missingEvidence must be an array", () => {
    expect(
      validatePositionPatch(
        validPatch({
          currentPosition: {
            ...validPatch().currentPosition,
            missingEvidence: "first_real_transaction" as unknown as string[],
          },
        }),
        wealthStages(),
      ),
    ).toBe(false);
  });

  test("missingEvidence must contain only strings", () => {
    expect(
      validatePositionPatch(
        validPatch({
          currentPosition: {
            ...validPatch().currentPosition,
            missingEvidence: [123] as unknown as string[],
          },
        }),
        wealthStages(),
      ),
    ).toBe(false);
  });

  test("NO_ACTIVE_GOAL is returned when state has no active goal", () => {
    const result = runPositionEvaluationEngine({
      state: createConversationState(),
      stages: wealthStages(),
      evidence: [evidence("user_interview_count", 3)],
    });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("NO_ACTIVE_GOAL");
  });

  test("NO_STAGE is returned when stages are empty", () => {
    const result = runPositionEvaluationEngine({
      state: activeState(),
      stages: [],
      evidence: [evidence("user_interview_count", 3)],
    });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("NO_STAGE");
  });

  test("NO_EVIDENCE is returned when evidence is empty", () => {
    const result = runPositionEvaluationEngine({
      state: activeState(),
      stages: wealthStages(),
      evidence: [],
    });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("NO_EVIDENCE");
  });

  test("POSITION_RULE_NOT_FOUND is returned when no DecisionRule matches evidence", () => {
    const result = runPositionEvaluationEngine({
      state: activeState(),
      stages: wealthStages(),
      evidence: [evidence("unknown_evidence", 1)],
    });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("POSITION_RULE_NOT_FOUND");
  });

  test("supports all required error codes", () => {
    expect(POSITION_EVALUATION_ERROR_CODES).toEqual([
      "NO_ACTIVE_GOAL",
      "NO_STAGE",
      "NO_EVIDENCE",
      "POSITION_RULE_NOT_FOUND",
      "INVALID_POSITION_PATCH",
    ]);
  });

  test("evaluates DecisionRule evidence into PositionOutput", () => {
    const result = runPositionEvaluationEngine({
      state: activeState(),
      stages: wealthStages(),
      evidence: [evidence("user_interview_count", 3)],
    });

    expect(result.ok).toBe(true);
    expect(result.patch).toEqual(validPatch());
  });

  test("when multiple rules match, the highest confidence output wins", () => {
    const result = runPositionEvaluationEngine({
      state: activeState(),
      stages: wealthStages(),
      evidence: [
        evidence("user_interview_count", 3),
        evidence("first_real_transaction", true),
        evidence("payment_received_amount", 10),
        evidence("income_proof_text", "收款截图已记录"),
      ],
    });

    expect(result.ok).toBe(true);
    expect(result.patch?.currentStageId).toBe("wealth_001_stage_4");
    expect(result.patch?.currentGateId).toBe("wealth_001_stage_4_gate_1");
    expect(result.patch?.currentPosition.confidence).toBe(0.96);
  });

  test("uses evidence system records instead of reparsing userInput", () => {
    const state = createGoal(createConversationState(), "我已经收到第一笔副业收入");

    const result = runPositionEvaluationEngine({
      state,
      stages: wealthStages(),
      evidence: [evidence("user_interview_count", 3)],
    });

    expect(result.ok).toBe(true);
    expect(result.patch?.currentStageId).toBe("wealth_001_stage_2");
  });

  test("does not mutate ConversationState or stages", () => {
    const state = activeState();
    const stages = wealthStages();
    const beforeState = structuredClone(state);
    const beforeStages = structuredClone(stages);

    runPositionEvaluationEngine({
      state,
      stages,
      evidence: [evidence("user_interview_count", 3)],
    });

    expect(state).toEqual(beforeState);
    expect(stages).toEqual(beforeStages);
  });

  test("does not call fetch or an LLM", () => {
    const originalFetch = globalThis.fetch;
    const fetchSpy = vi.fn();
    globalThis.fetch = fetchSpy;

    try {
      runPositionEvaluationEngine({
        state: activeState(),
        stages: wealthStages(),
        evidence: [evidence("user_interview_count", 3)],
      });
    } finally {
      globalThis.fetch = originalFetch;
    }

    expect(fetchSpy).not.toHaveBeenCalled();
  });
});
