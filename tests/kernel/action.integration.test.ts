import { describe, expect, test, vi } from "vitest";

import { validateActionPatch } from "../../src/core/action-contract";
import {
  completeActionSession,
  createActionSession,
  startActionSession,
} from "../../src/core/action-loop";
import { runActionRetrievalEngine } from "../../src/core/action-retrieval-engine";
import { validateBlueprintPatch, type BlueprintResult } from "../../src/core/blueprint-contract";
import { runBlueprintRetrievalEngine } from "../../src/core/blueprint-retrieval-engine";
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

  if (result.engine === "action_retrieval") {
    expect(validateActionPatch(result.patch)).toBe(true);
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

function expectActionLoopFailure(result: { ok: boolean; error?: { code: string } }, code: string) {
  expect(result.ok).toBe(false);
  expect(result.error?.code).toBe(code);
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

function runPipelineToBlueprint() {
  const pipeline = runPipelineToPositionedGoal();
  let state = pipeline.state;
  const changes = pipeline.changes;

  state = moveStep(state, "blueprint", "position_ready", changes);
  state = mergeEngineResult(
    state,
    runBlueprintRetrievalEngine({
      state,
      currentStageId: activeGoal(state).currentStageId ?? "",
      currentGateId: activeGoal(state).currentGateId ?? "",
      currentPositionId: resolveCurrentPositionId(state),
    }),
    changes,
  );
  state = moveStep(state, "action", "blueprint_ready", changes);

  return { state, changes };
}

function resolveCurrentPositionId(state: ConversationState): string {
  const goal = activeGoal(state);
  const selectedCandidate = goal.resultCandidates?.find((candidate) => candidate.title === goal.result);
  const matched = POSITION_KNOWLEDGE_LIBRARY.find(
    (knowledge) =>
      knowledge.resultCandidateId === selectedCandidate?.id &&
      knowledge.verificationTemplateId === selectedCandidate?.verificationTemplateId &&
      knowledge.output.currentStageId === goal.currentStageId &&
      knowledge.output.currentGateId === goal.currentGateId &&
      knowledge.output.confidence === goal.currentPosition?.confidence,
  );

  if (!matched) {
    throw new Error("Expected matching position knowledge id");
  }

  return matched.id;
}

function cloneState(state: ConversationState): ConversationState {
  return structuredClone(state);
}

describe("Action Integration", () => {
  test("CSE -> Intent -> Result Retrieval -> Result Confirm -> Verification -> Stage Retrieval -> Position Evaluation -> Blueprint Retrieval -> Action Retrieval -> CSE -> Action Loop", () => {
    const fetchSpy = vi.spyOn(globalThis, "fetch");

    try {
      const pipeline = runPipelineToBlueprint();
      let state = pipeline.state;
      const changes = pipeline.changes;
      const blueprint = activeBlueprint(state);
      const currentStepId = blueprint.keySteps[0]?.stepId;

      expect(currentStepId).toBeTruthy();

      state = mergeEngineResult(
        state,
        runActionRetrievalEngine({
          state,
          blueprint,
          currentStepId,
        }),
        changes,
      );

      const goal = activeGoal(state);

      expect(goal.domain).toBe("wealth_income");
      expect(goal.result).toBe("获得副业收入");
      expect(goal.verificationGoal).toBeTruthy();
      expect(goal.stages).toHaveLength(4);
      expect(goal.currentPosition).toBeTruthy();
      expect(goal.blueprint).toBeTruthy();
      expect(goal.blueprint?.keySteps.length).toBeGreaterThanOrEqual(3);
      expect(goal.currentAction).toBeTruthy();
      expect(goal.currentAction?.durationMinutes).toBe(15);
      expect(goal.currentAction?.successCriteria.trim().length).toBeGreaterThan(0);
      expect(
        (goal.currentAction as { expectedEvidence?: string } | undefined)?.expectedEvidence?.trim().length,
      ).toBeGreaterThan(0);
      expect(state.currentStep).toBe("action");
      expect(Object.keys(state.goals)).toEqual([goal.goalId]);
      expect(state.activeGoalId).toBe(goal.goalId);
      expect(goal.rawInput).toBe("我想赚钱");
      expect(changes.map((change) => change.engine).filter(Boolean)).toEqual([
        "intent",
        "result_retrieval",
        "result_confirm",
        "verification",
        "stage_retrieval",
        "position_evaluation",
        "blueprint_retrieval",
        "action_retrieval",
      ]);

      const beforeActionLoop = cloneState(state);
      const ready = createActionSession(state);

      expect(ready.ok).toBe(true);
      expect(ready.data?.status).toBe("ready");
      expect(state).toEqual(beforeActionLoop);

      const running = startActionSession(ready.data!);

      expect(running.ok).toBe(true);
      expect(running.data?.status).toBe("running");
      expect(state).toEqual(beforeActionLoop);

      const completed = completeActionSession(running.data!, "已写出服务对象、交付内容和价格。");

      expect(completed.ok).toBe(true);
      expect(completed.data?.status).toBe("completed");
      expect(completed.data?.result).toBe("success");
      expect(completed.data?.evidenceText).toBeTruthy();
      expect(state).toEqual(beforeActionLoop);

      expect(fetchSpy).not.toHaveBeenCalled();
      expectStateChangeSafety(changes);
    } finally {
      fetchSpy.mockRestore();
    }
  });

  test("Action Retrieval returns NO_BLUEPRINT when active goal has no blueprint", () => {
    const { state } = runPipelineToPositionedGoal();

    const result = runActionRetrievalEngine({
      state,
      blueprint: {} as BlueprintResult,
      currentStepId: "any_step",
    });

    expectEngineFailure(result, "NO_BLUEPRINT");
  });

  test("Action Retrieval returns NO_STEP when currentStepId is missing", () => {
    const { state } = runPipelineToBlueprint();
    const result = runActionRetrievalEngine({
      state,
      blueprint: activeBlueprint(state),
      currentStepId: "",
    });

    expectEngineFailure(result, "NO_STEP");
  });

  test("Action Retrieval returns STEP_NOT_FOUND when keyStep does not exist", () => {
    const { state } = runPipelineToBlueprint();
    const result = runActionRetrievalEngine({
      state,
      blueprint: activeBlueprint(state),
      currentStepId: "missing_step",
    });

    expectEngineFailure(result, "STEP_NOT_FOUND");
  });

  test("Action Retrieval returns ACTION_NOT_FOUND when no Action Template matches keyStep", () => {
    const { state } = runPipelineToBlueprint();
    const blueprint = {
      ...activeBlueprint(state),
      keySteps: [
        {
          ...activeBlueprint(state).keySteps[0],
          suggestedActionType: "unknown_action_type",
        },
        ...activeBlueprint(state).keySteps.slice(1),
      ],
    } as BlueprintResult;

    const result = runActionRetrievalEngine({
      state,
      blueprint,
      currentStepId: blueprint.keySteps[0].stepId,
    });

    expectEngineFailure(result, "ACTION_NOT_FOUND");
  });

  test("CSE rejects an illegal action patch and does not merge it", () => {
    const { state: before } = runPipelineToBlueprint();
    const illegalPatch = {
      currentAction: {
        actionId: "",
        title: "",
        description: "",
        durationMinutes: 0,
        successCriteria: "",
        expectedEvidence: "",
        fallbackStrategy: "",
        nextActionHint: "",
      },
      currentStep: "feedback",
    };

    expect(
      validatePatchFields("action_retrieval", illegalPatch) === false ||
        validateActionPatch(illegalPatch) === false,
    ).toBe(true);

    const after = applyEnginePatch(before, "action_retrieval", illegalPatch, "illegal_action_patch");

    expect(after.history.length).toBe(before.history.length + 1);
    expect(after.version).toBe(before.version + 1);
    expect(activeGoal(after).currentAction).toBeUndefined();
    expect(after.currentStep).toBe(before.currentStep);
    expect(after.lastError?.code).toBe("INVALID_ENGINE_PATCH");
  });

  test("Action Loop returns NO_CURRENT_ACTION when currentAction is missing", () => {
    const { state } = runPipelineToBlueprint();

    const result = createActionSession(state);

    expectActionLoopFailure(result, "NO_CURRENT_ACTION");
  });

  test("Action Loop complete requires evidenceText", () => {
    const sessionState = createConversationState();
    const initialGoalState = handleUserInputForGoalSwitch(sessionState, "我想赚钱");
    const activeGoalId = initialGoalState.activeGoalId;

    if (!activeGoalId) {
      throw new Error("Expected active goal");
    }

    const stateWithAction: ConversationState = {
      ...initialGoalState,
      goals: {
        ...initialGoalState.goals,
        [activeGoalId]: {
          ...initialGoalState.goals[activeGoalId],
          currentAction: {
            actionId: "action_create_minimum_service_offer_15m",
            title: "写出一个最小服务方案",
            description: "明确服务对象、交付内容与价格。",
            durationMinutes: 15,
            successCriteria: "写出完整服务对象 + 交付内容 + 价格。",
            expectedEvidence: "一份可检查的服务方案文本。",
            fallbackStrategy: "先只写服务对象和核心交付内容。",
            nextActionHint: "提交方案作为完成证据。",
          },
        },
      },
    };

    const ready = createActionSession(stateWithAction);
    expect(ready.ok).toBe(true);

    const running = startActionSession(ready.data!);
    expect(running.ok).toBe(true);

    const completed = completeActionSession(running.data!, "   ");

    expectActionLoopFailure(completed, "ACTION_EVIDENCE_REQUIRED");
  });
});
