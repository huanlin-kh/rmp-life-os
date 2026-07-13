import { describe, expect, test, vi } from "vitest";

import {
  applyEnginePatch,
  confirmActiveResult,
  createConversationState,
  getActiveGoal,
  handleUserInputForGoalSwitch,
  transitionStep,
  type ConversationState,
  type Stage,
} from "../../src/core/conversation-state";
import {
  validateEngineResult,
  validatePatchFields,
  type EngineName,
  type EngineResult,
} from "../../src/core/engine-contract";
import { runIntentEngine } from "../../src/core/intent-engine";
import {
  runPositionEvaluationEngine,
  validatePositionPatch,
  type EvidenceRecord,
} from "../../src/core/position-evaluation-engine";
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

const POSITION_EVIDENCE: EvidenceRecord[] = [
  { evidenceId: "user_interview_count", value: 3 },
  { evidenceId: "need_feedback_count", value: 1 },
];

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

  if (result.engine === "position_evaluation") {
    expect(validatePositionPatch(result.patch, activeGoal(state).stages ?? [])).toBe(true);
  }

  const next = applyEnginePatch(state, result.engine, result.patch, `${result.engine}_patch`);
  changes.push({ kind: "merge", before: state, after: next, engine: result.engine, result });

  expect(next.currentStep).toBe(state.currentStep);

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

function runPipelineToPosition() {
  const changes: TrackedChange[] = [];
  const initialState = createConversationState();
  let state = handleUserInputForGoalSwitch(initialState, "我想赚钱");
  changes.push({ kind: "transition", before: initialState, after: state });

  state = mergeEngineResult(state, runIntentEngine({ state, userInput: "我想赚钱" }), changes);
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

  return { state, changes };
}

describe("Position Integration", () => {
  test("CSE -> Intent -> Result Retrieval -> Result Confirm -> Verification -> Stage Retrieval -> Position Evaluation -> blueprint", () => {
    const fetchSpy = vi.spyOn(globalThis, "fetch");

    try {
      const pipeline = runPipelineToPosition();
      let state = pipeline.state;
      const changes = pipeline.changes;
      const stages = activeGoal(state).stages;

      expect(stages).toBeDefined();

      state = mergeEngineResult(
        state,
        runPositionEvaluationEngine({
          state,
          stages: stages as Stage[],
          evidence: POSITION_EVIDENCE,
        }),
        changes,
      );
      state = moveStep(state, "blueprint", "position_ready", changes);

      const goal = activeGoal(state);

      expect(goal.domain).toBe("wealth_income");
      expect(goal.result).toBe("获得副业收入");
      expect(goal.verificationGoal).toBeTruthy();
      expect(goal.stages).toHaveLength(4);
      expect(goal.currentStageId).toBeTruthy();
      expect(goal.currentPosition).toBeTruthy();
      expect(goal.currentPosition?.currentStageId).toBe(goal.currentStageId);
      expect(goal.currentPosition?.confidence).toBeGreaterThanOrEqual(0);
      expect(goal.currentPosition?.confidence).toBeLessThanOrEqual(1);
      expect(goal.currentPosition?.reason.trim().length).toBeGreaterThan(0);
      expect(Array.isArray(goal.currentPosition?.missingEvidence)).toBe(true);
      expect(state.currentStep).toBe("blueprint");

      expect(Object.keys(state.goals)).toEqual([goal.goalId]);
      expect(state.activeGoalId).toBe(goal.goalId);
      expect(goal.rawInput).toBe("我想赚钱");
      expect(goal.blueprint).toBeUndefined();
      expect(goal.currentAction).toBeUndefined();
      expect(changes.map((change) => change.engine).filter(Boolean)).toEqual([
        "intent",
        "result_retrieval",
        "result_confirm",
        "verification",
        "stage_retrieval",
        "position_evaluation",
      ]);
      expect(fetchSpy).not.toHaveBeenCalled();
      expectStateChangeSafety(changes);
    } finally {
      fetchSpy.mockRestore();
    }
  });

  test("Position Evaluation returns NO_STAGE when stages are missing", () => {
    const { state } = runPipelineToPosition();

    const result = runPositionEvaluationEngine({
      state,
      stages: [],
      evidence: POSITION_EVIDENCE,
    });

    expectEngineFailure(result, "NO_STAGE");
  });

  test("Position Evaluation returns NO_EVIDENCE when evidence is missing", () => {
    const { state } = runPipelineToPosition();

    const result = runPositionEvaluationEngine({
      state,
      stages: activeGoal(state).stages ?? [],
      evidence: [],
    });

    expectEngineFailure(result, "NO_EVIDENCE");
  });

  test("Position Evaluation returns POSITION_RULE_NOT_FOUND when evidence cannot match a rule", () => {
    const { state } = runPipelineToPosition();

    const result = runPositionEvaluationEngine({
      state,
      stages: activeGoal(state).stages ?? [],
      evidence: [{ evidenceId: "unknown_position_evidence", value: true }],
    });

    expectEngineFailure(result, "POSITION_RULE_NOT_FOUND");
  });

  test("CSE rejects an illegal position patch and does not merge it", () => {
    const { state: before } = runPipelineToPosition();
    const illegalPatch = {
      currentStageId: "stage_1",
      currentGateId: "gate_1",
      currentPosition: {
        currentStageId: "stage_1",
        currentGateId: "gate_1",
        confidence: 2,
        reason: "",
        missingEvidence: [],
      },
      currentStep: "blueprint",
    };

    expect(
      validatePatchFields("position_evaluation", illegalPatch) === false ||
        validatePositionPatch(illegalPatch, activeGoal(before).stages ?? []) === false,
    ).toBe(true);

    const after = applyEnginePatch(before, "position_evaluation", illegalPatch, "illegal_position_patch");

    expect(after.history.length).toBe(before.history.length + 1);
    expect(after.version).toBe(before.version + 1);
    expect(activeGoal(after).currentPosition).toBeUndefined();
    expect(after.currentStep).toBe(before.currentStep);
    expect(activeGoal(after).blueprint).toBeUndefined();
    expect(activeGoal(after).currentAction).toBeUndefined();
    expect(after.lastError?.code).toBe("INVALID_ENGINE_PATCH");
  });
});
