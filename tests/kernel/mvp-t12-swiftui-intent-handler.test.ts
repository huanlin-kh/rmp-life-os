import { describe, expect, it } from "vitest";
import { ApplicationIntentHandler } from "../../src/core/swiftui-intent-boundary/handler";
import type { SwiftUIIntent } from "../../src/core/swiftui-intent-contract/types";
import { validateApplicationViewState } from "../../src/core/application-view-state-contract/validate";

function intent(overrides: Partial<SwiftUIIntent> = {}): SwiftUIIntent {
  return {
    schemaVersion: "1.0.0",
    requestId: "req-1",
    operation: "submit",
    target: "planning",
    actorReference: "human-1",
    correlationId: "corr-1",
    subjectId: "goal-1",
    expectedVersion: 1,
    humanConfirmed: false,
    payload: { action: "submit" },
    ...overrides,
  };
}

describe("ApplicationIntentHandler", () => {
  it("validates then delegates through one application-owned handler", async () => {
    const calls: string[] = [];
    const handler = new ApplicationIntentHandler({
      execute: async (value) => { calls.push(value.requestId); return { outputVersion: 2 }; },
    });
    const result = await handler.handle(intent());
    expect(result).toEqual({ status: "succeeded", requestId: "req-1", outputVersion: 2 });
    expect(calls).toEqual(["req-1"]);
  });

  it("fails closed before delegation for invalid or unconfirmed protected intent", async () => {
    let calls = 0;
    const handler = new ApplicationIntentHandler({ execute: async () => { calls += 1; return {}; } });
    expect((await handler.handle(intent({ operation: "delete" }))).status).toBe("rejected");
    expect((await handler.handle({ ...intent(), unknown: true } as SwiftUIIntent)).status).toBe("rejected");
    expect(calls).toBe(0);
  });
});

describe("MVP-T13 handler result boundary", () => {
  it("rejects raw technical fields before presentation", () => {
    const result = validateApplicationViewState({
      schemaVersion: "1.0.0", status: "blockingFailure", requestId: "req-1",
      correlationId: "corr-1", outputReference: null,
      error: { code: "unknown", messageKey: "application.error.unavailable", recoveryActions: ["resume"], supportReference: null, rawError: "secret" },
    });
    expect(result.ok).toBe(false);
  });
});
