import {
  countRunningSessions,
  findSessionIndex,
  isBlank,
  lifecycleError,
  validateRunningSession,
} from "./validate-session";
import type {
  ConversationLifecycleResult,
  ConversationSession,
  CreateSessionInput,
  SessionMutationResult,
} from "./types";

function now(): number {
  return Date.now();
}

function updateSession(
  sessions: ConversationSession[],
  sessionIndex: number,
  nextSession: ConversationSession,
): SessionMutationResult {
  return {
    session: nextSession,
    sessions: sessions.map((session, index) => (index === sessionIndex ? nextSession : session)),
  };
}

export function createSession(
  sessions: ConversationSession[],
  input: CreateSessionInput,
): ConversationLifecycleResult<SessionMutationResult> {
  if (isBlank(input.sessionId) || isBlank(input.goalId)) {
    return lifecycleError("INVALID_SESSION_STATE");
  }

  if (sessions.some((session) => session.sessionId === input.sessionId)) {
    return lifecycleError("INVALID_SESSION_STATE");
  }

  if (countRunningSessions(sessions) > 1) {
    return lifecycleError("MULTIPLE_RUNNING_SESSION");
  }

  const timestamp = now();
  const nextSession: ConversationSession = {
    sessionId: input.sessionId,
    goalId: input.goalId,
    status: "running",
    createdAt: timestamp,
    updatedAt: timestamp,
  };

  const closedSessions = sessions.map((session) => {
    if (session.status !== "running") {
      return session;
    }

    return {
      ...session,
      status: "closed" as const,
      closedAt: timestamp,
      updatedAt: timestamp,
    };
  });

  return {
    ok: true,
    data: {
      session: nextSession,
      sessions: [...closedSessions, nextSession],
    },
  };
}

export function completeSession(
  sessions: ConversationSession[],
  sessionId: string,
): ConversationLifecycleResult<SessionMutationResult> {
  const sessionIndex = findSessionIndex(sessions, sessionId);

  if (sessionIndex === -1) {
    return lifecycleError("SESSION_NOT_FOUND");
  }

  const session = sessions[sessionIndex];

  if (session.status === "closed" || session.status === "archived") {
    return lifecycleError("SESSION_ALREADY_CLOSED");
  }

  if (session.status !== "running") {
    return lifecycleError("INVALID_SESSION_STATE");
  }

  const timestamp = now();
  const nextSession: ConversationSession = {
    ...session,
    status: "completed",
    completedAt: timestamp,
    updatedAt: timestamp,
  };

  return {
    ok: true,
    data: updateSession(sessions, sessionIndex, nextSession),
  };
}

export function closeSession(
  sessions: ConversationSession[],
  sessionId: string,
): ConversationLifecycleResult<SessionMutationResult> {
  const sessionIndex = findSessionIndex(sessions, sessionId);

  if (sessionIndex === -1) {
    return lifecycleError("SESSION_NOT_FOUND");
  }

  const session = sessions[sessionIndex];

  if (session.status === "closed" || session.status === "archived") {
    return lifecycleError("SESSION_ALREADY_CLOSED");
  }

  if (session.status !== "running" && session.status !== "completed" && session.status !== "created") {
    return lifecycleError("INVALID_SESSION_STATE");
  }

  const timestamp = now();
  const nextSession: ConversationSession = {
    ...session,
    status: "closed",
    closedAt: timestamp,
    updatedAt: timestamp,
  };

  return {
    ok: true,
    data: updateSession(sessions, sessionIndex, nextSession),
  };
}

export function archiveSession(
  sessions: ConversationSession[],
  sessionId: string,
): ConversationLifecycleResult<SessionMutationResult> {
  const sessionIndex = findSessionIndex(sessions, sessionId);

  if (sessionIndex === -1) {
    return lifecycleError("SESSION_NOT_FOUND");
  }

  const session = sessions[sessionIndex];

  if (session.status === "archived") {
    return lifecycleError("SESSION_ALREADY_CLOSED");
  }

  if (session.status !== "closed") {
    return lifecycleError("INVALID_SESSION_STATE");
  }

  const timestamp = now();
  const nextSession: ConversationSession = {
    ...session,
    status: "archived",
    archivedAt: timestamp,
    updatedAt: timestamp,
  };

  return {
    ok: true,
    data: updateSession(sessions, sessionIndex, nextSession),
  };
}

export function getActiveSession(
  sessions: ConversationSession[],
): ConversationLifecycleResult<ConversationSession> {
  const validation = validateRunningSession(sessions);

  if (!validation.ok) {
    return validation;
  }

  const activeSession = sessions.find((session) => session.status === "running");

  if (!activeSession) {
    return lifecycleError("SESSION_NOT_FOUND");
  }

  return {
    ok: true,
    data: activeSession,
  };
}
