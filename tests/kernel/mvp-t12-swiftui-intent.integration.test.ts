import { describe, expect, it } from "vitest";
import { ApplicationIntentHandler } from "../../src/core/swiftui-intent-boundary/handler";
import { ApplicationIntentSession } from "../../src/core/swiftui-intent-boundary/session";
import type { SwiftUIIntentOperation } from "../../src/core/swiftui-intent-contract/types";
import { canTransitionApplicationViewState } from "../../src/core/application-view-state-contract/state-machine";

const base = (operation: SwiftUIIntentOperation, requestId: string, humanConfirmed = false) => ({
  schemaVersion: "1.0.0" as const,
  requestId,
  operation,
  target: "planning" as const,
  actorReference: "human-1",
  correlationId: "corr-1",
  subjectId: "goal-1",
  expectedVersion: 1,
  humanConfirmed,
  payload: { action: operation },
});

describe("MVP-T13 recovery remains on the T12 Intent vocabulary", () => {
  it("permits explicit retry/cancel/resume edges but blocks direct failure-to-success", () => {
    expect(canTransitionApplicationViewState("recoverableFailure", "retrying")).toBe(true);
    expect(canTransitionApplicationViewState("recoverableFailure", "cancelled")).toBe(true);
    expect(canTransitionApplicationViewState("blockingFailure", "loading")).toBe(true);
    expect(canTransitionApplicationViewState("recoverableFailure", "success")).toBe(false);
  });
});

describe("MVP-T12 unified intent lifecycle", () => {
  it("routes all seven operations and keeps retry idempotent", async () => {
    const executed: string[] = [];
    const session = new ApplicationIntentSession(new ApplicationIntentHandler({
      execute: async (value) => { executed.push(value.requestId); return {}; },
    }));
    for (const operation of ["start", "submit", "confirm", "retry", "cancel", "resume", "delete"] as const) {
      const request = base(operation, `req-${operation}`, operation === "delete" || operation === "confirm");
      await session.dispatch(request);
      await session.dispatch(request);
    }
    expect(executed.sort()).toEqual([
      "req-confirm", "req-delete", "req-resume", "req-retry", "req-start", "req-submit",
    ]);
  });

  it("suppresses a late result after cancel", async () => {
    let release!: () => void;
    const wait = new Promise<void>((resolve) => { release = resolve; });
    const session = new ApplicationIntentSession(new ApplicationIntentHandler({
      execute: async () => { await wait; return { outputVersion: 2 }; },
    }));
    const pending = session.dispatch(base("submit", "req-submit"));
    await session.dispatch(base("cancel", "req-cancel"));
    release();
    expect((await pending).status).toBe("cancelled");
  });
});
