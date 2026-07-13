import { describe, expect, test, vi } from "vitest";

import { createConversationState, createGoal, type ConversationState, type Goal } from "../conversation-state";
import {
  cancelActionSession,
  completeActionSession,
  createActionSession,
  failActionSession,
  pauseActionSession,
  startActionSession,
  type ActionSession,
} from ".";

const CURRENT_ACTION = {
  actionId: "action_research_001",
  title: "Research one proof point",
  description: "Research one useful proof point.",
  durationMinutes: 25,
  successCriteria: "One useful proof point is found.",
  expectedEvidence: "Paste the proof point URL and note.",
  fallbackStrategy: "Write down the best available clue.",
  nextActionHint: "Review the proof point.",
};

function stateWithCurrentAction(): ConversationState {
  const state = createGoal(createConversationState(), "完成一个行动");
  const activeGoalId = state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  const currentAction = CURRENT_ACTION as Goal["currentAction"] & { expectedEvidence: string };

  return {
    ...state,
    goals: {
      ...state.goals,
      [activeGoalId]: {
        ...state.goals[activeGoalId],
        currentAction,
      },
    },
  };
}

function readySession(overrides: Partial<ActionSession> = {}): ActionSession {
  return {
    sessionId: "action_session_1",
    actionId: CURRENT_ACTION.actionId,
    goalId: "goal_1",
    status: "ready",
    durationMinutes: CURRENT_ACTION.durationMinutes,
    successCriteria: CURRENT_ACTION.successCriteria,
    expectedEvidence: CURRENT_ACTION.expectedEvidence,
    createdAt: 1000,
    updatedAt: 1000,
    ...overrides,
  };
}

function expectErrorCode(result: { ok: boolean; error?: { code: string } }, code: string) {
  expect(result.ok).toBe(false);
  expect(result.error?.code).toBe(code);
}

describe("Action Loop", () => {
  test("createActionSession successfully creates a ready session", () => {
    vi.setSystemTime(1000);

    const state = stateWithCurrentAction();
    const activeGoalId = state.activeGoalId;
    const result = createActionSession(state);

    expect(result.ok).toBe(true);
    expect(result.data).toMatchObject({
      actionId: CURRENT_ACTION.actionId,
      goalId: activeGoalId,
      status: "ready",
      durationMinutes: CURRENT_ACTION.durationMinutes,
      successCriteria: CURRENT_ACTION.successCriteria,
      expectedEvidence: CURRENT_ACTION.expectedEvidence,
      createdAt: 1000,
      updatedAt: 1000,
    });
    expect(result.data?.sessionId).toMatch(/^action_session_/);
  });

  test("createActionSession does not mutate ConversationState", () => {
    const state = stateWithCurrentAction();
    const before = structuredClone(state);

    createActionSession(state);

    expect(state).toEqual(before);
  });

  test("createActionSession without activeGoal returns NO_ACTIVE_GOAL", () => {
    const result = createActionSession(createConversationState());

    expectErrorCode(result, "NO_ACTIVE_GOAL");
  });

  test("createActionSession without currentAction returns NO_CURRENT_ACTION", () => {
    const result = createActionSession(createGoal(createConversationState(), "完成一个行动"));

    expectErrorCode(result, "NO_CURRENT_ACTION");
  });

  test("startActionSession transitions ready to running", () => {
    vi.setSystemTime(2000);

    const result = startActionSession(readySession());

    expect(result.ok).toBe(true);
    expect(result.data).toMatchObject({
      status: "running",
      startedAt: 2000,
      updatedAt: 2000,
    });
  });

  test("startActionSession fails from non-ready status", () => {
    const result = startActionSession(readySession({ status: "paused" }));

    expectErrorCode(result, "INVALID_ACTION_LOOP_TRANSITION");
  });

  test("completed session cannot be started again", () => {
    const result = startActionSession(readySession({ status: "completed" }));

    expectErrorCode(result, "INVALID_ACTION_LOOP_TRANSITION");
  });

  test("pauseActionSession transitions running to paused", () => {
    vi.setSystemTime(3000);

    const result = pauseActionSession(readySession({ status: "running", startedAt: 2000 }));

    expect(result.ok).toBe(true);
    expect(result.data).toMatchObject({
      status: "paused",
      updatedAt: 3000,
    });
  });

  test("pauseActionSession fails from non-running status", () => {
    const result = pauseActionSession(readySession({ status: "ready" }));

    expectErrorCode(result, "INVALID_ACTION_LOOP_TRANSITION");
  });

  test("completeActionSession transitions running to completed", () => {
    vi.setSystemTime(4000);

    const result = completeActionSession(readySession({ status: "running", startedAt: 2000 }), "proof URL");

    expect(result.ok).toBe(true);
    expect(result.data).toMatchObject({
      status: "completed",
      endedAt: 4000,
      evidenceText: "proof URL",
      result: "success",
      updatedAt: 4000,
    });
  });

  test("completeActionSession transitions paused to completed", () => {
    const result = completeActionSession(readySession({ status: "paused", startedAt: 2000 }), "proof URL");

    expect(result.ok).toBe(true);
    expect(result.data?.status).toBe("completed");
  });

  test.each(["", "   "])("completeActionSession with empty evidence %s returns ACTION_EVIDENCE_REQUIRED", (evidenceText) => {
    const result = completeActionSession(readySession({ status: "running" }), evidenceText);

    expectErrorCode(result, "ACTION_EVIDENCE_REQUIRED");
  });

  test.each(["failed", "cancelled"] as const)("%s session cannot be completed", (status) => {
    const result = completeActionSession(readySession({ status }), "proof URL");

    expectErrorCode(result, "INVALID_ACTION_LOOP_TRANSITION");
  });

  test("failed session cannot be completed", () => {
    const result = completeActionSession(readySession({ status: "failed" }), "proof URL");

    expectErrorCode(result, "INVALID_ACTION_LOOP_TRANSITION");
  });

  test("failActionSession transitions running to failed", () => {
    vi.setSystemTime(5000);

    const result = failActionSession(readySession({ status: "running" }), "blocked");

    expect(result.ok).toBe(true);
    expect(result.data).toMatchObject({
      status: "failed",
      endedAt: 5000,
      failReason: "blocked",
      result: "failed",
      updatedAt: 5000,
    });
  });

  test("failActionSession transitions paused to failed", () => {
    const result = failActionSession(readySession({ status: "paused" }), "blocked");

    expect(result.ok).toBe(true);
    expect(result.data?.status).toBe("failed");
  });

  test("completed session cannot fail", () => {
    const result = failActionSession(readySession({ status: "completed" }), "blocked");

    expectErrorCode(result, "INVALID_ACTION_LOOP_TRANSITION");
  });

  test("cancelActionSession transitions ready to cancelled", () => {
    vi.setSystemTime(6000);

    const result = cancelActionSession(readySession(), "changed plan");

    expect(result.ok).toBe(true);
    expect(result.data).toMatchObject({
      status: "cancelled",
      endedAt: 6000,
      cancelReason: "changed plan",
      result: "cancelled",
      updatedAt: 6000,
    });
  });

  test("cancelActionSession transitions running to cancelled", () => {
    const result = cancelActionSession(readySession({ status: "running" }), "changed plan");

    expect(result.ok).toBe(true);
    expect(result.data?.status).toBe("cancelled");
  });

  test("cancelActionSession transitions paused to cancelled", () => {
    const result = cancelActionSession(readySession({ status: "paused" }), "changed plan");

    expect(result.ok).toBe(true);
    expect(result.data?.status).toBe("cancelled");
  });

  test("completed session cannot be cancelled", () => {
    const result = cancelActionSession(readySession({ status: "completed" }), "changed plan");

    expectErrorCode(result, "INVALID_ACTION_LOOP_TRANSITION");
  });

  test("cancelled session cannot be paused", () => {
    const result = pauseActionSession(readySession({ status: "cancelled" }));

    expectErrorCode(result, "INVALID_ACTION_LOOP_TRANSITION");
  });

  test("every legal transition updates updatedAt", () => {
    vi.setSystemTime(7000);
    expect(startActionSession(readySession()).data?.updatedAt).toBe(7000);

    vi.setSystemTime(8000);
    expect(pauseActionSession(readySession({ status: "running" })).data?.updatedAt).toBe(8000);

    vi.setSystemTime(9000);
    expect(completeActionSession(readySession({ status: "running" }), "proof URL").data?.updatedAt).toBe(9000);

    vi.setSystemTime(10000);
    expect(failActionSession(readySession({ status: "running" }), "blocked").data?.updatedAt).toBe(10000);

    vi.setSystemTime(11000);
    expect(cancelActionSession(readySession({ status: "running" }), "changed plan").data?.updatedAt).toBe(11000);
  });

  test("updatedAt never moves backward during legal session transitions", () => {
    vi.setSystemTime(15000);
    const started = startActionSession(readySession());
    expect(started.ok).toBe(true);

    vi.setSystemTime(16000);
    const paused = pauseActionSession(started.data as ActionSession);
    expect(paused.ok).toBe(true);
    expect(paused.data?.updatedAt).toBeGreaterThanOrEqual(started.data?.updatedAt ?? 0);

    vi.setSystemTime(17000);
    const completed = completeActionSession(paused.data as ActionSession, "proof URL");
    expect(completed.ok).toBe(true);
    expect(completed.data?.updatedAt).toBeGreaterThanOrEqual(paused.data?.updatedAt ?? 0);
  });

  test("terminal transitions write endedAt, reasons, and result fields", () => {
    vi.setSystemTime(12000);
    expect(completeActionSession(readySession({ status: "running" }), "proof URL").data).toMatchObject({
      endedAt: 12000,
      result: "success",
    });

    vi.setSystemTime(13000);
    expect(failActionSession(readySession({ status: "running" }), "blocked").data).toMatchObject({
      endedAt: 13000,
      failReason: "blocked",
      result: "failed",
    });

    vi.setSystemTime(14000);
    expect(cancelActionSession(readySession({ status: "running" }), "changed plan").data).toMatchObject({
      endedAt: 14000,
      cancelReason: "changed plan",
      result: "cancelled",
    });
  });
});
