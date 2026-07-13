import type {
  ConversationLifecycleError,
  ConversationLifecycleResult,
  ConversationSession,
  RunningSessionValidation,
} from "./types";

export const ConversationLifecycleErrorMessages: Record<ConversationLifecycleError["code"], string> = {
  SESSION_NOT_FOUND: "The requested session was not found.",
  MULTIPLE_RUNNING_SESSION: "Only one conversation session can be running at a time.",
  SESSION_ALREADY_CLOSED: "The requested session is already closed or archived.",
  INVALID_SESSION_STATE: "The requested session state transition is invalid.",
};

export function lifecycleError(code: ConversationLifecycleError["code"]): ConversationLifecycleResult<never> {
  return {
    ok: false,
    error: {
      code,
      message: ConversationLifecycleErrorMessages[code],
    },
  };
}

export function countRunningSessions(sessions: ConversationSession[]): number {
  return sessions.filter((session) => session.status === "running").length;
}

export function validateRunningSession(
  sessions: ConversationSession[],
): ConversationLifecycleResult<RunningSessionValidation> {
  const runningCount = countRunningSessions(sessions);

  if (runningCount > 1) {
    return lifecycleError("MULTIPLE_RUNNING_SESSION");
  }

  return {
    ok: true,
    data: {
      runningCount,
    },
  };
}

export function findSessionIndex(sessions: ConversationSession[], sessionId: string): number {
  return sessions.findIndex((session) => session.sessionId === sessionId);
}

export function isBlank(value: string): boolean {
  return value.trim().length === 0;
}
