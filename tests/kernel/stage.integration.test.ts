import { describe, expect, test, vi } from "vitest";

import {
  applyEnginePatch,
  confirmActiveResult,
  createConversationState,
  getActiveGoal,
  handleUserInputForGoalSwitch,
  transitionStep,
  type ConversationState,
} from "../../src/core/conversation-state";
import {
  validateEngineResult,
  validatePatchFields,
  type EngineName,
  type EngineResult,
} from "../../src/core/engine-contract";
import { runIntentEngine } from "../../src/core/intent-engine";
import { runResultConfirmEngine } from "../../src/core/result-confirm-engine";
import { runResultRetrievalEngine } from "../../src/core/result-retrieval-engine";
import { validateStagePatch } from "../../src/core/stage-contract";
import { runStageRetrievalEngine } from "../../src/core/stage-retrieval-engine";
import { runVerificationEngine } from "../../src/core/verification-engine";

type TrackedChange = {
  kind: "merge" | "transition" | "confirm";
  before: ConversationState;
  after: ConversationState;
  engine?: EngineName;
  result?: EngineResult<unknown>;
};

function activeGoal(state: ConversationState) {
  const goal = getActiveGoal(state);

  if (!goal) {
    throw new Error("Expected active goal");
  }

  return goal;
}

function mergeEngineResult(
  state: ConversationState,
  result: EngineResult<unknown>,
  changes: TrackedChange[],
): ConversationState {
  expect(validateEngineResult(result)).toBe(true);
  expect(result.ok).toBe(true);
  expect(result.patch).toBeDefined();
  expect(validatePatchFields(result.engine, result.patch)).toBe(true);
  expect(result.patch).not.toHaveProperty("currentStep");

  if (result.engine === "stage_retrieval") {
    expect(validateStagePatch(result.patch)).toBe(true);
  }

  const next = applyEnginePatch(state, result.engine, result.patch, `${result.engine}_patch`);
  changes.push({ kind: "merge", before: state, after: next, engine: result.engine, result });

  return next;
}

function moveStep(
  state: ConversationState,
  nextStep: Parameters<typeof transitionStep>[1],
  reason: string,
  changes: TrackedChange[],
): ConversationState {
  const next = transitionStep(state, nextStep, reason);
  changes.push({ kind: "transition", before: state, after: next });

  return next;
}

function confirmResult(state: ConversationState, changes: TrackedChange[]): ConversationState {
  const next = confirmActiveResult(state);
  changes.push({ kind: "confirm", before: state, after: next });

  return next;
}

function expectStateChangeSafety(changes: TrackedChange[]) {
  for (const change of changes) {
    expect(change.after.history.length).toBe(change.before.history.length + 1);
    expect(change.after.version).toBe(change.before.version + 1);
  }
}

function expectEngineFailure(result: EngineResult<unknown>, code: string) {
  expect(validateEngineResult(result)).toBe(true);
  expect(result.ok).toBe(false);

  if (result.ok === false) {
    expect(result.error?.code).toBe(code);
  }
}

function applyVerifiedPatch(
  state: ConversationState,
  engine: EngineName,
  patch: unknown,
  reason: string,
): ConversationState {
  expect(validatePatchFields(engine, patch)).toBe(true);
  expect(validateEngineResult({ ok: true, engine, patch })).toBe(true);
  expect(patch).not.toHaveProperty("currentStep");

  const next = applyEnginePatch(state, engine, patch, reason);
  expect(next.history.length).toBe(state.history.length + 1);
  expect(next.version).toBe(state.version + 1);

  return next;
}

describe("Stage Integration", () => {
  test("CSE -> Intent -> Result Retrieval -> Result Confirm -> Verification -> Stage Retrieval -> position", () => {
    const fetchSpy = vi.spyOn(globalThis, "fetch");
    const changes: TrackedChange[] = [];

    try {
      const initialState = createConversationState();
      let state = handleUserInputForGoalSwitch(initialState, "我想赚钱");
      changes.push({ kind: "transition", before: initialState, after: state });

      state = mergeEngineResult(state, runIntentEngine({ state, userInput: "我想赚钱" }), changes);
      expect(activeGoal(state).domain).toBe("wealth_income");

      state = moveStep(state, "result_selecting", "domain_ready", changes);

      state = mergeEngineResult(
        state,
        runResultRetrievalEngine({ state, domain: activeGoal(state).domain ?? "unknown" }),
        changes,
      );

      const selectedCandidate = activeGoal(state).resultCandidates?.[0];
      expect(selectedCandidate).toBeDefined();

      state = mergeEngineResult(state, runResultConfirmEngine({ state, userChoice: "A" }), changes);
      state = moveStep(state, "result_confirming", "result_selected", changes);
      state = confirmResult(state, changes);
      expect(state.status).toBe("confirmed");

      state = moveStep(state, "verification", "user_confirmed", changes);

      state = mergeEngineResult(
        state,
        runVerificationEngine({ state, result: activeGoal(state).result ?? "" }),
        changes,
      );

      state = mergeEngineResult(
        state,
        runStageRetrievalEngine({
          state,
          resultCandidateId: selectedCandidate?.id,
          verificationTemplateId: selectedCandidate?.verificationTemplateId,
        }),
        changes,
      );

      state = moveStep(state, "stage_generation", "stages_ready", changes);
      state = moveStep(state, "position", "stage_generation_done", changes);

      const goal = activeGoal(state);

      expect(goal.domain).toBe("wealth_income");
      expect(goal.resultCandidates).toHaveLength(4);
      expect(goal.result).toBe("获得副业收入");
      expect(goal.verificationGoal).toBeTruthy();
      expect(goal.stages).toHaveLength(4);
      expect(goal.stages?.[0].status).toBe("current");
      expect(goal.stages?.[1].status).toBe("locked");
      expect(goal.stages?.[2].status).toBe("locked");
      expect(goal.stages?.[3].status).toBe("locked");
      expect(state.currentStep).toBe("position");

      expect(Object.keys(state.goals)).toEqual([goal.goalId]);
      expect(state.activeGoalId).toBe(goal.goalId);
      expect(goal.rawInput).toBe("我想赚钱");
      expect(goal.blueprint).toBeUndefined();
      expect(goal.currentAction).toBeUndefined();
      expect(goal.currentPosition).toBeUndefined();
      expect(changes.map((change) => change.engine).filter(Boolean)).toEqual([
        "intent",
        "result_retrieval",
        "result_confirm",
        "verification",
        "stage_retrieval",
      ]);
      expect(fetchSpy).not.toHaveBeenCalled();
      expectStateChangeSafety(changes);
    } finally {
      fetchSpy.mockRestore();
    }
  });

  test("Stage Retrieval returns NO_VERIFICATION_GOAL when verificationGoal is missing", () => {
    const state = handleUserInputForGoalSwitch(createConversationState(), "我想赚钱");

    const result = runStageRetrievalEngine({
      state,
      resultCandidateId: "wealth_001",
      verificationTemplateId: "vt_income",
    });

    expectEngineFailure(result, "NO_VERIFICATION_GOAL");
  });

  test("Stage Retrieval returns STAGE_ROUTE_NOT_FOUND for unknown result/template route", () => {
    const state = applyVerifiedPatch(
      handleUserInputForGoalSwitch(createConversationState(), "我想赚钱"),
      "verification",
      { verificationGoal: "30天内获得第一笔副业收入或累计>=1000元" },
      "seed_verification_goal",
    );

    const result = runStageRetrievalEngine({
      state,
      resultCandidateId: "missing_result_candidate",
      verificationTemplateId: "missing_verification_template",
    });

    expectEngineFailure(result, "STAGE_ROUTE_NOT_FOUND");
  });

  test("CSE rejects an illegal stage patch and does not merge it", () => {
    const before = handleUserInputForGoalSwitch(createConversationState(), "我想赚钱");
    const patch = {
      stages: [],
      currentStep: "position",
    };

    expect(validatePatchFields("stage_retrieval", patch)).toBe(false);
    expect(validateStagePatch(patch)).toBe(false);

    const after = applyEnginePatch(before, "stage_retrieval", patch, "illegal_stage_patch");

    expect(after.history.length).toBe(before.history.length + 1);
    expect(after.version).toBe(before.version + 1);
    expect(activeGoal(after).stages).toBeUndefined();
    expect(after.currentStep).toBe(before.currentStep);
    expect(after.lastError?.code).toBe("INVALID_ENGINE_PATCH");
  });
});
