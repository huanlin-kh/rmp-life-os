import { describe, expect, test } from "vitest";

import {
  applyEnginePatch,
  confirmActiveResult,
  createConversationState,
  createGoal,
  getActiveGoal,
  transitionStep,
  type ConversationState,
} from "../../src/core/conversation-state";
import { validatePatchFields, type EngineName, type EngineResult } from "../../src/core/engine-contract";
import { runIntentEngine } from "../../src/core/intent-engine";
import { runResultConfirmEngine } from "../../src/core/result-confirm-engine";
import { runResultRetrievalEngine } from "../../src/core/result-retrieval-engine";
import { runVerificationEngine } from "../../src/core/verification-engine";

type TrackedChange = {
  kind: "merge" | "transition" | "confirm";
  before: ConversationState;
  after: ConversationState;
  engine?: EngineName;
  result?: EngineResult<unknown>;
};

function mergeEngineResult(
  state: ConversationState,
  result: EngineResult<unknown>,
  changes: TrackedChange[],
): ConversationState {
  expect(result.ok).toBe(true);
  expect(result.patch).toBeDefined();
  expect(validatePatchFields(result.engine, result.patch)).toBe(true);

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

function activeGoal(state: ConversationState) {
  const goal = getActiveGoal(state);

  if (!goal) {
    throw new Error("Expected active goal");
  }

  return goal;
}

describe("Verification Integration", () => {
  test("CSE -> Intent -> Result Retrieval -> Result Confirm -> Verification stops at verification", () => {
    const changes: TrackedChange[] = [];
    const initialState = createConversationState();
    let state = createGoal(initialState, "我想赚钱");
    changes.push({
      kind: "transition",
      before: initialState,
      after: state,
    });

    state = mergeEngineResult(state, runIntentEngine({ state, userInput: "我想赚钱" }), changes);
    state = moveStep(state, "result_selecting", "domain_ready", changes);
    state = mergeEngineResult(
      state,
      runResultRetrievalEngine({ state, domain: activeGoal(state).domain ?? "unknown" }),
      changes,
    );
    state = mergeEngineResult(state, runResultConfirmEngine({ state, userChoice: "A" }), changes);
    state = moveStep(state, "result_confirming", "result_selected", changes);
    state = confirmResult(state, changes);
    state = moveStep(state, "verification", "user_confirmed", changes);
    state = mergeEngineResult(
      state,
      runVerificationEngine({ state, result: activeGoal(state).result ?? "" }),
      changes,
    );

    const goal = activeGoal(state);

    expect(goal.domain).toBe("wealth_income");
    expect(goal.resultCandidates).toHaveLength(4);
    expect(goal.result).toBe("获得副业收入");
    expect(goal.verificationGoal).toBeTruthy();
    expect(goal.verificationGoal).toContain("副业收入");
    expect(state.currentStep).toBe("verification");
    expect(goal.stages).toBeUndefined();
    expect(goal.blueprint).toBeUndefined();
    expect(goal.currentAction).toBeUndefined();
    expect(changes.map((change) => change.engine).filter(Boolean)).toEqual([
      "intent",
      "result_retrieval",
      "result_confirm",
      "verification",
    ]);

    for (const change of changes) {
      expect(change.after.history.length).toBe(change.before.history.length + 1);
      expect(change.after.version).toBe(change.before.version + 1);
    }
  });
});
