import { describe, expect, test, vi } from "vitest";

import { validateBlueprintPatch, type BlueprintResult } from "../../src/core/blueprint-contract";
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
import { POSITION_KNOWLEDGE_LIBRARY } from "../../src/core/position-knowledge-library";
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
import { runBlueprintRetrievalEngine } from "../../src/core/blueprint-retrieval-engine";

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

function activeBlueprint(state: ConversationState): BlueprintResult {
  const blueprint = activeGoal(state).blueprint;

  if (!blueprint) {
    throw new Error("Expected blueprint");
  }

  return blueprint as BlueprintResult;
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

  if (result.engine === "blueprint_retrieval") {
    expect(validateBlueprintPatch(result.patch)).toBe(true);
  }

  const next = applyEnginePatch(state, result.engine, result.patch, `${result.engine}_patch`);
  changes.push({ kind: "merge", before: state, after: next, engine: result.engine, result });

  expect(next.currentStep).toBe(state.currentStep);
  expect(next.lastError).toBeUndefined();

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
  expect(next.lastError).toBeUndefined();

  return next;
}

function confirmResult(state: ConversationState, changes: TrackedChange[]): ConversationState {
  const next = confirmActiveResult(state);
  changes.push({ kind: "confirm", before: state, after: next });
  expect(next.lastError).toBeUndefined();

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
  expect(activeGoal(state).result).toBe("获得副业收入");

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

function runPipelineToPositionedGoal() {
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

  return { state, changes };
}

function resolveCurrentPositionId(state: ConversationState): string {
  const goal = activeGoal(state);
  const matched = POSITION_KNOWLEDGE_LIBRARY.find(
    (knowledge) =>
      knowledge.resultCandidateId === goal.resultCandidates?.find((candidate) => candidate.title === goal.result)?.id &&
      knowledge.verificationTemplateId ===
        goal.resultCandidates?.find((candidate) => candidate.title === goal.result)?.verificationTemplateId &&
      knowledge.output.currentStageId === goal.currentStageId &&
      knowledge.output.currentGateId === goal.currentGateId &&
      knowledge.output.confidence === goal.currentPosition?.confidence,
  );

  if (!matched) {
    throw new Error("Expected matching position knowledge id");
  }

  return matched.id;
}

describe("Blueprint Integration", () => {
  test("CSE -> Intent -> Result Retrieval -> Result Confirm -> Verification -> Stage Retrieval -> Position Evaluation -> Blueprint Retrieval -> action", () => {
    const fetchSpy = vi.spyOn(globalThis, "fetch");

    try {
      const pipeline = runPipelineToPositionedGoal();
      let state = pipeline.state;
      const changes = pipeline.changes;
      const currentPositionId = resolveCurrentPositionId(state);

      state = moveStep(state, "blueprint", "position_ready", changes);
      state = mergeEngineResult(
        state,
        runBlueprintRetrievalEngine({
          state,
          currentStageId: activeGoal(state).currentStageId ?? "",
          currentGateId: activeGoal(state).currentGateId ?? "",
          currentPositionId,
        }),
        changes,
      );
      state = moveStep(state, "action", "blueprint_ready", changes);

      const goal = activeGoal(state);
      const blueprint = activeBlueprint(state);

      expect(goal.domain).toBe("wealth_income");
      expect(goal.result).toBe("获得副业收入");
      expect(goal.verificationGoal).toBeTruthy();
      expect(goal.stages).toHaveLength(4);
      expect(goal.currentStageId).toBeTruthy();
      expect(goal.currentPosition).toBeTruthy();
      expect(goal.blueprint).toBeTruthy();
      expect(blueprint.keySteps.length).toBeGreaterThanOrEqual(3);
      expect(blueprint.currentStageId).toBe(goal.currentStageId);
      expect(blueprint.currentGateId).toBe(goal.currentPosition?.currentGateId);
      expect(blueprint.currentPositionId).toBeTruthy();

      for (const keyStep of blueprint.keySteps) {
        expect(keyStep.stepId).toBeTruthy();
        expect(keyStep.title).toBeTruthy();
        expect(keyStep.successCriteria).toBeTruthy();
        expect(keyStep.expectedEvidence).toBeTruthy();
        expect(keyStep.suggestedActionType).toBeTruthy();
      }

      expect(state.currentStep).toBe("action");
      expect(Object.keys(state.goals)).toEqual([goal.goalId]);
      expect(state.activeGoalId).toBe(goal.goalId);
      expect(goal.rawInput).toBe("我想赚钱");
      expect(goal.currentAction).toBeUndefined();
      expect(changes.map((change) => change.engine).filter(Boolean)).toEqual([
        "intent",
        "result_retrieval",
        "result_confirm",
        "verification",
        "stage_retrieval",
        "position_evaluation",
        "blueprint_retrieval",
      ]);
      expect(fetchSpy).not.toHaveBeenCalled();
      expectStateChangeSafety(changes);
    } finally {
      fetchSpy.mockRestore();
    }
  });

  test("Blueprint Retrieval returns NO_POSITION when currentPosition is missing", () => {
    const { state } = runPipelineToPosition();

    const result = runBlueprintRetrievalEngine({
      state,
      currentStageId: "wealth_001_stage_2",
      currentGateId: "wealth_001_stage_2_gate_1",
      currentPositionId: "wealth_001_path_validation_reached_stage_2",
    });

    expectEngineFailure(result, "NO_POSITION");
  });

  test("Blueprint Retrieval returns CURRENT_STAGE_ID_MISSING when currentStageId is missing", () => {
    const { state } = runPipelineToPositionedGoal();

    const result = runBlueprintRetrievalEngine({
      state,
      currentStageId: "",
      currentGateId: activeGoal(state).currentGateId ?? "",
      currentPositionId: resolveCurrentPositionId(state),
    });

    expectEngineFailure(result, "CURRENT_STAGE_ID_MISSING");
  });

  test("Blueprint Retrieval returns CURRENT_GATE_ID_MISSING when currentGateId is missing", () => {
    const { state } = runPipelineToPositionedGoal();

    const result = runBlueprintRetrievalEngine({
      state,
      currentStageId: activeGoal(state).currentStageId ?? "",
      currentGateId: "",
      currentPositionId: resolveCurrentPositionId(state),
    });

    expectEngineFailure(result, "CURRENT_GATE_ID_MISSING");
  });

  test("Blueprint Retrieval returns CURRENT_POSITION_ID_MISSING when currentPositionId is missing", () => {
    const { state } = runPipelineToPositionedGoal();

    const result = runBlueprintRetrievalEngine({
      state,
      currentStageId: activeGoal(state).currentStageId ?? "",
      currentGateId: activeGoal(state).currentGateId ?? "",
      currentPositionId: "",
    });

    expectEngineFailure(result, "CURRENT_POSITION_ID_MISSING");
  });

  test("Blueprint Retrieval returns BLUEPRINT_NOT_FOUND for unknown stage gate and position route", () => {
    const { state } = runPipelineToPositionedGoal();

    const result = runBlueprintRetrievalEngine({
      state,
      currentStageId: "missing_stage",
      currentGateId: "missing_gate",
      currentPositionId: "missing_position",
    });

    expectEngineFailure(result, "BLUEPRINT_NOT_FOUND");
  });

  test("CSE rejects an illegal blueprint patch and does not merge it", () => {
    const { state: before } = runPipelineToPositionedGoal();
    const illegalPatch = {
      blueprint: {
        currentStageId: "stage_1",
        currentGateId: "gate_1",
        currentPositionId: "position_1",
        keySteps: [],
      },
      currentStep: "action",
    };

    expect(
      validatePatchFields("blueprint_retrieval", illegalPatch) === false ||
        validateBlueprintPatch(illegalPatch) === false,
    ).toBe(true);

    const after = applyEnginePatch(before, "blueprint_retrieval", illegalPatch, "illegal_blueprint_patch");

    expect(after.history.length).toBe(before.history.length + 1);
    expect(after.version).toBe(before.version + 1);
    expect(activeGoal(after).blueprint).toBeUndefined();
    expect(after.currentStep).toBe(before.currentStep);
    expect(activeGoal(after).currentAction).toBeUndefined();
    expect(after.lastError?.code).toBe("INVALID_ENGINE_PATCH");
  });
});
