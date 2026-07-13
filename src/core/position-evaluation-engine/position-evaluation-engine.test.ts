import { afterEach, describe, expect, test, vi } from "vitest";

import { createConversationState, createGoal, type ConversationState, type Gate, type Stage } from "../conversation-state";
import { validateEngineResult, validatePatchFields } from "../engine-contract";
import { STAGE_LIBRARY } from "../stage-library";
import {
  runPositionEvaluationEngine,
  validatePositionPatch,
  type EvidenceRecord,
  type PositionEvaluationResult,
} from ".";

const POSITION_PATCH_KEYS = ["currentGateId", "currentPosition", "currentStageId"] as const;

const FORBIDDEN_RESULT_FIELDS = [
  "currentStep",
  "result",
  "verificationGoal",
  "stages",
  "blueprint",
  "currentAction",
  "version",
  "history",
  "goals",
  "activeGoalId",
] as const;

function stateForRoute(resultCandidateId: string, verificationTemplateId: string, rawInput = "我想完成目标"): ConversationState {
  const state = createGoal(createConversationState(), rawInput);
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
        resultCandidateId,
        verificationTemplateId,
      },
    },
  };
}

function stagesForRoute(resultCandidateId: string, verificationTemplateId: string): Stage[] {
  const route = STAGE_LIBRARY.find(
    (item) => item.resultCandidateId === resultCandidateId && item.verificationTemplateId === verificationTemplateId,
  );

  if (!route) {
    throw new Error(`Missing stage route for ${resultCandidateId}`);
  }

  return route.stages.map(
    (stage, index): Stage => ({
      stageId: stage.stageId,
      name: stage.name,
      evidenceGoal: stage.evidenceGoal,
      status: index === 0 ? "current" : "locked",
      gates: stage.gates.map(
        (gate, gateIndex): Gate => ({
          gateId: gate.gateId,
          name: gate.name,
          evidence: gate.evidence,
          status: index === 0 && gateIndex === 0 ? "current" : "locked",
        }),
      ),
    }),
  );
}

function runCase(resultCandidateId: string, verificationTemplateId: string, evidence: EvidenceRecord[]) {
  const stages = stagesForRoute(resultCandidateId, verificationTemplateId);
  const result = runPositionEvaluationEngine({
    state: stateForRoute(resultCandidateId, verificationTemplateId),
    stages,
    evidence,
  });

  return { result, stages };
}

function expectSuccessfulPositionResult(result: PositionEvaluationResult, stages: Stage[]) {
  expect(result.ok).toBe(true);
  expect(result.engine).toBe("position_evaluation");
  expect(result.patch).toBeDefined();
  expect(Object.keys(result.patch ?? {}).sort()).toEqual([...POSITION_PATCH_KEYS].sort());
  expect(result.patch?.currentStageId).toEqual(expect.any(String));
  expect(result.patch?.currentGateId).toEqual(expect.any(String));
  expect(result.patch?.currentPosition).toBeDefined();
  expect(result.patch?.currentPosition.confidence).toBeGreaterThanOrEqual(0);
  expect(result.patch?.currentPosition.confidence).toBeLessThanOrEqual(1);
  expect(result.patch?.currentPosition.reason.trim().length).toBeGreaterThan(0);
  expect(Array.isArray(result.patch?.currentPosition.missingEvidence)).toBe(true);
  expect(validatePositionPatch(result.patch, stages)).toBe(true);
  expect(validatePatchFields("position_evaluation", result.patch)).toBe(true);
  expect(validateEngineResult(result)).toBe(true);
}

function expectNoForbiddenFields(result: PositionEvaluationResult) {
  for (const field of FORBIDDEN_RESULT_FIELDS) {
    expect(result).not.toHaveProperty(field);
    expect(result.patch).not.toHaveProperty(field);
  }
}

afterEach(() => {
  vi.restoreAllMocks();
  vi.doUnmock("../position-contract/validate-position-patch");
});

describe("runPositionEvaluationEngine Position Contract", () => {
  test("获得副业收入：路径验证阶段 returns a legal PositionPatch", () => {
    const { result, stages } = runCase("wealth_001", "vt_income", [
      { evidenceId: "user_interview_count", value: 3 },
      { evidenceId: "need_feedback_count", value: 1 },
    ]);

    expectSuccessfulPositionResult(result, stages);
    expect(result.patch?.currentStageId).toBe("wealth_001_stage_2");
    expect(result.patch?.currentGateId).toBe("wealth_001_stage_2_gate_1");
    expect(result.patch?.currentPosition.currentStageId).toBe("wealth_001_stage_2");
    expect(result.patch?.currentPosition.currentGateId).toBe("wealth_001_stage_2_gate_1");
  });

  test("获得 Offer 路线 returns only a legal PositionPatch", () => {
    const { result, stages } = runCase("career_002", "vt_career_opportunity", [
      { evidenceId: "offer_count", value: 1 },
      { evidenceId: "offer_proof_text", value: "已记录正式 offer 邮件" },
    ]);

    expectSuccessfulPositionResult(result, stages);
    expect(result.patch?.currentStageId).toBe("career_002_stage_4");
    expect(result.patch?.currentGateId).toBe("career_002_stage_4_gate_1");
    expect(result.patch).not.toHaveProperty("blueprint");
    expect(result.patch).not.toHaveProperty("currentAction");
    expect(result.patch).not.toHaveProperty("currentStep");
  });

  test("获得证书路线 returns a legal PositionPatch with bounded confidence", () => {
    const { result, stages } = runCase("exam_002", "vt_credential", [
      { evidenceId: "certificate_obtained", value: true },
      { evidenceId: "certificate_proof_text", value: "已上传证书截图" },
    ]);

    expectSuccessfulPositionResult(result, stages);
    expect(result.patch?.currentStageId).toBe("exam_002_stage_4");
    expect(result.patch?.currentGateId).toBe("exam_002_stage_4_gate_1");
  });

  test("减重 5kg 路线 returns a legal PositionPatch", () => {
    const { result, stages } = runCase("health_001", "vt_body_management", [
      { evidenceId: "weight_loss_kg", value: 5 },
      { evidenceId: "baseline_weight_kg", value: 72 },
    ]);

    expectSuccessfulPositionResult(result, stages);
    expect(result.patch?.currentStageId).toBe("health_001_stage_4");
    expect(result.patch?.currentGateId).toBe("health_001_stage_4_gate_1");
  });

  test("改善家庭沟通路线 returns a legal PositionPatch", () => {
    const { result, stages } = runCase("family_001", "vt_family_relationship", [
      { evidenceId: "low_conflict_attempt_count", value: 1 },
      { evidenceId: "positive_feedback_count", value: 0 },
    ]);

    expectSuccessfulPositionResult(result, stages);
    expect(result.patch?.currentStageId).toBe("family_001_stage_2");
    expect(result.patch?.currentGateId).toBe("family_001_stage_2_gate_1");
  });

  test("activeGoal 不存在 returns NO_ACTIVE_GOAL", () => {
    const result = runPositionEvaluationEngine({
      state: createConversationState(),
      stages: stagesForRoute("wealth_001", "vt_income"),
      evidence: [{ evidenceId: "user_interview_count", value: 3 }],
    });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("NO_ACTIVE_GOAL");
  });

  test("stages 为空 returns NO_STAGE", () => {
    const result = runPositionEvaluationEngine({
      state: stateForRoute("wealth_001", "vt_income"),
      stages: [],
      evidence: [{ evidenceId: "user_interview_count", value: 3 }],
    });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("NO_STAGE");
  });

  test("evidence 为空 returns NO_EVIDENCE", () => {
    const result = runPositionEvaluationEngine({
      state: stateForRoute("wealth_001", "vt_income"),
      stages: stagesForRoute("wealth_001", "vt_income"),
      evidence: [],
    });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("NO_EVIDENCE");
  });

  test("找不到规则 returns POSITION_RULE_NOT_FOUND", () => {
    const result = runPositionEvaluationEngine({
      state: stateForRoute("wealth_001", "vt_income"),
      stages: stagesForRoute("wealth_001", "vt_income"),
      evidence: [{ evidenceId: "unknown_evidence", value: true }],
    });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("POSITION_RULE_NOT_FOUND");
  });

  test("非法 PositionPatch returns INVALID_POSITION_PATCH", async () => {
    vi.resetModules();
    vi.doMock("../position-contract/validate-position-patch", () => ({
      validatePositionPatch: () => false,
    }));

    const { runPositionEvaluationEngine: runWithInvalidPatchValidator } = await import("./position-evaluation-engine");
    const result = runWithInvalidPatchValidator({
      state: stateForRoute("wealth_001", "vt_income"),
      stages: stagesForRoute("wealth_001", "vt_income"),
      evidence: [{ evidenceId: "user_interview_count", value: 3 }],
    });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("INVALID_POSITION_PATCH");
    vi.resetModules();
  });

  test("patch 只能包含 currentStageId currentGateId currentPosition", () => {
    const { result } = runCase("wealth_001", "vt_income", [{ evidenceId: "user_interview_count", value: 3 }]);

    expect(result.ok).toBe(true);
    expect(Object.keys(result.patch ?? {}).sort()).toEqual([...POSITION_PATCH_KEYS].sort());
  });

  test("Patch 权限合法", () => {
    const { result } = runCase("wealth_001", "vt_income", [{ evidenceId: "user_interview_count", value: 3 }]);

    expect(result.ok).toBe(true);
    expect(validatePatchFields("position_evaluation", result.patch)).toBe(true);
  });

  test("PositionPatch 合法", () => {
    const { result, stages } = runCase("wealth_001", "vt_income", [{ evidenceId: "user_interview_count", value: 3 }]);

    expect(result.ok).toBe(true);
    expect(validatePositionPatch(result.patch, stages)).toBe(true);
  });

  test("EngineResult 合法", () => {
    const { result } = runCase("wealth_001", "vt_income", [{ evidenceId: "user_interview_count", value: 3 }]);

    expect(result.ok).toBe(true);
    expect(validateEngineResult(result)).toBe(true);
  });

  test("不修改传入 ConversationState", () => {
    const state = stateForRoute("wealth_001", "vt_income");
    const originalState = structuredClone(state);

    runPositionEvaluationEngine({
      state,
      stages: stagesForRoute("wealth_001", "vt_income"),
      evidence: [{ evidenceId: "user_interview_count", value: 3 }],
    });

    expect(state).toEqual(originalState);
  });

  test("不返回越权字段", () => {
    const { result } = runCase("wealth_001", "vt_income", [{ evidenceId: "user_interview_count", value: 3 }]);

    expect(result.ok).toBe(true);
    expectNoForbiddenFields(result);
  });

  test("不调用 LLM or network fetch", () => {
    const fetchSpy = vi.spyOn(globalThis, "fetch");

    runCase("wealth_001", "vt_income", [{ evidenceId: "user_interview_count", value: 3 }]);

    expect(fetchSpy).not.toHaveBeenCalled();
  });
});
