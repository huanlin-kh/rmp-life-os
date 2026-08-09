import { describe, expect, it, vi } from "vitest";

import type { PlanningIntent } from "../../../src/core/planning-application-contract";
import {
  PlanningApplicationSession,
  type PlanningEntryAuthorizationResult,
  type PlanningIntentHandling,
} from "../../../src/core/planning-application-boundary";

const startIntent = {
  version: "1.0.0",
  requestId: "request-1",
  kind: "startPlanning",
} as const;

const authorized = (requestId: string): PlanningEntryAuthorizationResult => ({
  boundaryVersion: "1.0.0",
  status: "authorized",
  requestId,
  intentKind: "startPlanning",
  reason: "start_planning_entry_authorized",
});

describe("EF0-A3 PlanningApplicationSession", () => {
  it("rejects an invalid frozen contract before invoking the handler", async () => {
    const handle = vi.fn<PlanningIntentHandling["handle"]>();
    const session = new PlanningApplicationSession({ handle });

    await expect(
      session.submit({ ...startIntent, unexpected: true }),
    ).resolves.toEqual({
      boundaryVersion: "1.0.0",
      status: "rejected",
      requestId: "request-1",
      reason: "invalid_contract",
    });
    expect(handle).not.toHaveBeenCalled();
  });

  it("rejects a duplicate request only while the first request is in flight", async () => {
    let releaseFirst!: () => void;
    const firstPending = new Promise<void>((resolve) => {
      releaseFirst = resolve;
    });
    const handle = vi.fn(async (intent: PlanningIntent) => {
      if (handle.mock.calls.length === 1) {
        await firstPending;
      }
      return authorized(intent.requestId);
    });
    const session = new PlanningApplicationSession({ handle });

    const first = session.submit(startIntent);
    await vi.waitFor(() => expect(handle).toHaveBeenCalledTimes(1));

    await expect(session.submit(startIntent)).resolves.toEqual({
      boundaryVersion: "1.0.0",
      status: "rejected",
      requestId: "request-1",
      reason: "duplicate_request",
    });

    releaseFirst();
    await expect(first).resolves.toEqual(authorized("request-1"));
    await expect(session.submit(startIntent)).resolves.toEqual(authorized("request-1"));
    expect(handle).toHaveBeenCalledTimes(2);
  });

  it("closes the request lifecycle when a handler fails", async () => {
    const handle = vi
      .fn<PlanningIntentHandling["handle"]>()
      .mockRejectedValueOnce(new Error("boundary failure"))
      .mockResolvedValueOnce(authorized("request-1"));
    const session = new PlanningApplicationSession({ handle });

    await expect(session.submit(startIntent)).resolves.toEqual({
      boundaryVersion: "1.0.0",
      status: "rejected",
      requestId: "request-1",
      reason: "invalid_contract",
    });
    await expect(session.submit(startIntent)).resolves.toEqual(authorized("request-1"));
  });
});
