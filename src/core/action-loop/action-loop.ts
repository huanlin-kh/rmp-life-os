import type { ConversationState } from "../conversation-state";
import type { ActionLoopErrorCode, ActionLoopResult, ActionSession, ActionLoopStatus } from "./types";

interface CurrentActionForLoop {
  actionId: string;
  durationMinutes: number;
  successCriteria: string;
  expectedEvidence: string;
}

let sessionCounter = 0;

export function createActionSession(state: ConversationState): ActionLoopResult<ActionSession> {
  const activeGoal = state.activeGoalId ? state.goals[state.activeGoalId] : undefined;

  if (!activeGoal) {
    return failure("NO_ACTIVE_GOAL", "No active goal exists for action loop.");
  }

  if (!activeGoal.currentAction) {
    return failure("NO_CURRENT_ACTION", "No current action exists on the active goal.");
  }

  const currentAction = activeGoal.currentAction as unknown as CurrentActionForLoop;
  const now = Date.now();

  return success({
    sessionId: createSessionId(),
    actionId: currentAction.actionId,
    goalId: activeGoal.goalId,
    status: "ready",
    durationMinutes: currentAction.durationMinutes,
    successCriteria: currentAction.successCriteria,
    expectedEvidence: currentAction.expectedEvidence,
    createdAt: now,
    updatedAt: now,
  });
}

export function startActionSession(session: ActionSession): ActionLoopResult<ActionSession> {
  if (!isStatus(session, "ready")) {
    return invalidTransition("Only ready sessions can be started.");
  }

  const now = Date.now();

  return success({
    ...session,
    status: "running",
    startedAt: now,
    updatedAt: now,
  });
}

export function pauseActionSession(session: ActionSession): ActionLoopResult<ActionSession> {
  if (!isStatus(session, "running")) {
    return invalidTransition("Only running sessions can be paused.");
  }

  return success({
    ...session,
    status: "paused",
    updatedAt: Date.now(),
  });
}

export function completeActionSession(
  session: ActionSession,
  evidenceText: string,
): ActionLoopResult<ActionSession> {
  if (!isStatus(session, "running", "paused")) {
    return invalidTransition("Only running or paused sessions can be completed.");
  }

  if (evidenceText.trim().length === 0) {
    return failure("ACTION_EVIDENCE_REQUIRED", "Evidence text is required to complete an action session.");
  }

  const now = Date.now();

  return success({
    ...session,
    status: "completed",
    endedAt: now,
    evidenceText,
    result: "success",
    updatedAt: now,
  });
}

export function failActionSession(session: ActionSession, reason: string): ActionLoopResult<ActionSession> {
  if (!isStatus(session, "running", "paused")) {
    return invalidTransition("Only running or paused sessions can fail.");
  }

  const now = Date.now();

  return success({
    ...session,
    status: "failed",
    endedAt: now,
    failReason: reason,
    result: "failed",
    updatedAt: now,
  });
}

export function cancelActionSession(session: ActionSession, reason: string): ActionLoopResult<ActionSession> {
  if (!isStatus(session, "ready", "running", "paused")) {
    return invalidTransition("Only ready, running, or paused sessions can be cancelled.");
  }

  const now = Date.now();

  return success({
    ...session,
    status: "cancelled",
    endedAt: now,
    cancelReason: reason,
    result: "cancelled",
    updatedAt: now,
  });
}

function isStatus(session: ActionSession, ...statuses: ActionLoopStatus[]): boolean {
  return statuses.includes(session.status);
}

function invalidTransition(message: string): ActionLoopResult<ActionSession> {
  return failure("INVALID_ACTION_LOOP_TRANSITION", message);
}

function success<T>(data: T): ActionLoopResult<T> {
  return {
    ok: true,
    data,
  };
}

function failure<T>(code: ActionLoopErrorCode, message: string): ActionLoopResult<T> {
  return {
    ok: false,
    error: {
      code,
      message,
    },
  };
}

function createSessionId(): string {
  sessionCounter += 1;
  return `action_session_${Date.now()}_${sessionCounter}`;
}
