import { describe, expect, test, vi } from "vitest";

import {
  archiveSession,
  closeSession,
  completeSession,
  createSession,
  getActiveSession,
  validateRunningSession,
  type ConversationLifecycleResult,
  type ConversationSession,
} from ".";

function runningSession(overrides: Partial<ConversationSession> = {}): ConversationSession {
  return {
    sessionId: "session-1",
    goalId: "goal-1",
    status: "running",
    createdAt: 1000,
    updatedAt: 1000,
    ...overrides,
  };
}

function expectErrorCode(result: { ok: boolean; error?: { code: string } }, code: string) {
  expect(result.ok).toBe(false);
  expect(result.error?.code).toBe(code);
}

function unwrap<T>(result: ConversationLifecycleResult<T>): T {
  expect(result.ok).toBe(true);

  if (!result.ok) {
    throw new Error(result.error.message);
  }

  return result.data;
}

describe("Conversation Lifecycle Manager", () => {
  test("createSession creates a running session", () => {
    vi.setSystemTime(1000);

    const result = createSession([], { sessionId: "session-a", goalId: "goal-a" });
    const data = unwrap(result);

    expect(data.session).toEqual({
      sessionId: "session-a",
      goalId: "goal-a",
      status: "running",
      createdAt: 1000,
      updatedAt: 1000,
    });
  });

  test("createSession stores the created session in the returned session list", () => {
    const data = unwrap(createSession([], { sessionId: "session-a", goalId: "goal-a" }));

    expect(data.sessions).toHaveLength(1);
    expect(data.sessions[0].sessionId).toBe("session-a");
  });

  test("createSession does not mutate the original session list", () => {
    const sessions = [runningSession({ status: "closed", closedAt: 1500 })];
    const before = structuredClone(sessions);

    createSession(sessions, { sessionId: "session-a", goalId: "goal-a" });

    expect(sessions).toEqual(before);
  });

  test("createSession closes an existing running session during goal switch", () => {
    vi.setSystemTime(2000);

    const result = createSession([runningSession({ sessionId: "money", goalId: "earn-money" })], {
      sessionId: "beauty",
      goalId: "be-beautiful",
    });
    const data = unwrap(result);

    expect(data.sessions).toMatchObject([
      {
        sessionId: "money",
        goalId: "earn-money",
        status: "closed",
        closedAt: 2000,
        updatedAt: 2000,
      },
      {
        sessionId: "beauty",
        goalId: "be-beautiful",
        status: "running",
      },
    ]);
  });

  test("createSession keeps closed sessions closed during goal switch", () => {
    const closed = runningSession({ sessionId: "old", status: "closed", closedAt: 1500 });
    const data = unwrap(createSession([closed], { sessionId: "new", goalId: "goal-2" }));

    expect(data.sessions[0]).toEqual(closed);
    expect(data.sessions[1].status).toBe("running");
  });

  test("createSession rejects duplicate session id", () => {
    const result = createSession([runningSession({ sessionId: "same", status: "closed" })], {
      sessionId: "same",
      goalId: "goal-2",
    });

    expectErrorCode(result, "INVALID_SESSION_STATE");
  });

  test("createSession rejects an empty session id", () => {
    const result = createSession([], { sessionId: " ", goalId: "goal-1" });

    expectErrorCode(result, "INVALID_SESSION_STATE");
  });

  test("createSession rejects an empty goal id", () => {
    const result = createSession([], { sessionId: "session-1", goalId: "" });

    expectErrorCode(result, "INVALID_SESSION_STATE");
  });

  test("createSession rejects corrupted state with multiple running sessions", () => {
    const result = createSession(
      [
        runningSession({ sessionId: "session-1" }),
        runningSession({ sessionId: "session-2", goalId: "goal-2" }),
      ],
      { sessionId: "session-3", goalId: "goal-3" },
    );

    expectErrorCode(result, "MULTIPLE_RUNNING_SESSION");
  });

  test("completeSession transitions running to completed", () => {
    vi.setSystemTime(3000);

    const result = completeSession([runningSession()], "session-1");
    const data = unwrap(result);

    expect(data.session).toMatchObject({
      sessionId: "session-1",
      status: "completed",
      completedAt: 3000,
      updatedAt: 3000,
    });
  });

  test("completeSession updates the returned session list", () => {
    const data = unwrap(completeSession([runningSession()], "session-1"));

    expect(data.sessions[0].status).toBe("completed");
  });

  test("completeSession does not mutate the original session", () => {
    const sessions = [runningSession()];
    const before = structuredClone(sessions);

    completeSession(sessions, "session-1");

    expect(sessions).toEqual(before);
  });

  test("completeSession returns SESSION_NOT_FOUND for unknown session", () => {
    const result = completeSession([runningSession()], "missing");

    expectErrorCode(result, "SESSION_NOT_FOUND");
  });

  test("completeSession rejects already completed session", () => {
    const result = completeSession([runningSession({ status: "completed", completedAt: 2000 })], "session-1");

    expectErrorCode(result, "INVALID_SESSION_STATE");
  });

  test("completeSession rejects closed session", () => {
    const result = completeSession([runningSession({ status: "closed", closedAt: 2000 })], "session-1");

    expectErrorCode(result, "SESSION_ALREADY_CLOSED");
  });

  test("completeSession rejects archived session", () => {
    const result = completeSession([runningSession({ status: "archived", archivedAt: 2000 })], "session-1");

    expectErrorCode(result, "SESSION_ALREADY_CLOSED");
  });

  test("closeSession transitions completed to closed when verification starts", () => {
    vi.setSystemTime(4000);

    const result = closeSession(
      [runningSession({ status: "completed", completedAt: 3000 })],
      "session-1",
    );
    const data = unwrap(result);

    expect(data.session).toMatchObject({
      status: "closed",
      completedAt: 3000,
      closedAt: 4000,
      updatedAt: 4000,
    });
  });

  test("closeSession can close a running session during explicit goal switch", () => {
    const data = unwrap(closeSession([runningSession()], "session-1"));

    expect(data.session.status).toBe("closed");
  });

  test("closeSession returns SESSION_NOT_FOUND for missing session", () => {
    const result = closeSession([], "missing");

    expectErrorCode(result, "SESSION_NOT_FOUND");
  });

  test("closeSession rejects already closed session", () => {
    const result = closeSession([runningSession({ status: "closed", closedAt: 2000 })], "session-1");

    expectErrorCode(result, "SESSION_ALREADY_CLOSED");
  });

  test("closeSession rejects archived session", () => {
    const result = closeSession([runningSession({ status: "archived", archivedAt: 2000 })], "session-1");

    expectErrorCode(result, "SESSION_ALREADY_CLOSED");
  });

  test("archiveSession transitions closed to archived", () => {
    vi.setSystemTime(5000);

    const result = archiveSession([runningSession({ status: "closed", closedAt: 4000 })], "session-1");
    const data = unwrap(result);

    expect(data.session).toMatchObject({
      status: "archived",
      closedAt: 4000,
      archivedAt: 5000,
      updatedAt: 5000,
    });
  });

  test("archiveSession returns SESSION_NOT_FOUND for missing session", () => {
    const result = archiveSession([], "missing");

    expectErrorCode(result, "SESSION_NOT_FOUND");
  });

  test("archiveSession rejects running session", () => {
    const result = archiveSession([runningSession()], "session-1");

    expectErrorCode(result, "INVALID_SESSION_STATE");
  });

  test("archiveSession rejects completed session before close", () => {
    const result = archiveSession([runningSession({ status: "completed", completedAt: 3000 })], "session-1");

    expectErrorCode(result, "INVALID_SESSION_STATE");
  });

  test("archiveSession rejects already archived session", () => {
    const result = archiveSession([runningSession({ status: "archived", archivedAt: 5000 })], "session-1");

    expectErrorCode(result, "SESSION_ALREADY_CLOSED");
  });

  test("getActiveSession returns the running session", () => {
    const active = runningSession({ sessionId: "active" });
    const result = getActiveSession([
      runningSession({ sessionId: "closed", status: "closed", closedAt: 1000 }),
      active,
    ]);
    const data = unwrap(result);

    expect(data).toEqual(active);
  });

  test("getActiveSession ignores completed sessions", () => {
    const result = getActiveSession([runningSession({ status: "completed", completedAt: 2000 })]);

    expectErrorCode(result, "SESSION_NOT_FOUND");
  });

  test("getActiveSession ignores closed sessions", () => {
    const result = getActiveSession([runningSession({ status: "closed", closedAt: 2000 })]);

    expectErrorCode(result, "SESSION_NOT_FOUND");
  });

  test("getActiveSession ignores archived sessions", () => {
    const result = getActiveSession([runningSession({ status: "archived", archivedAt: 2000 })]);

    expectErrorCode(result, "SESSION_NOT_FOUND");
  });

  test("getActiveSession rejects multiple running sessions", () => {
    const result = getActiveSession([
      runningSession({ sessionId: "session-1" }),
      runningSession({ sessionId: "session-2" }),
    ]);

    expectErrorCode(result, "MULTIPLE_RUNNING_SESSION");
  });

  test("validateRunningSession accepts exactly one running session", () => {
    const data = unwrap(validateRunningSession([runningSession()]));

    expect(data.runningCount).toBe(1);
  });

  test("validateRunningSession accepts no running session after close", () => {
    const data = unwrap(validateRunningSession([runningSession({ status: "closed", closedAt: 2000 })]));

    expect(data.runningCount).toBe(0);
  });

  test("validateRunningSession rejects multiple running sessions", () => {
    const result = validateRunningSession([
      runningSession({ sessionId: "session-1" }),
      runningSession({ sessionId: "session-2" }),
    ]);

    expectErrorCode(result, "MULTIPLE_RUNNING_SESSION");
  });

  test("session lifecycle follows created running completed closed archived shape", () => {
    vi.setSystemTime(1000);
    const created = unwrap(createSession([], { sessionId: "session-1", goalId: "goal-1" }));

    vi.setSystemTime(2000);
    const completed = unwrap(completeSession(created.sessions, "session-1"));

    vi.setSystemTime(3000);
    const closed = unwrap(closeSession(completed.sessions, "session-1"));

    vi.setSystemTime(4000);
    const archived = unwrap(archiveSession(closed.sessions, "session-1"));

    expect(archived.session).toEqual({
      sessionId: "session-1",
      goalId: "goal-1",
      status: "archived",
      createdAt: 1000,
      updatedAt: 4000,
      completedAt: 2000,
      closedAt: 3000,
      archivedAt: 4000,
    });
  });

  test("closed session cannot pollute the active conversation after goal switch", () => {
    const result = createSession([runningSession({ sessionId: "money", goalId: "earn-money" })], {
      sessionId: "beauty",
      goalId: "be-beautiful",
    });
    const data = unwrap(result);

    const active = unwrap(getActiveSession(data.sessions));

    expect(active.sessionId).toBe("beauty");
    expect(active.goalId).toBe("be-beautiful");
  });
});
