import { describe, expect, it } from "vitest";

import type { PlanningIntent } from "../../../src/core/planning-application-contract";
import {
  PlanningEntryHandler,
  type PlanningIntentHandling,
} from "../../../src/core/planning-application-boundary";

const intent = (value: PlanningIntent): PlanningIntent => value;

describe("EF0-A3 PlanningEntryHandler", () => {
  it("implements the sole planning intent-handling boundary", async () => {
    const boundary: PlanningIntentHandling = new PlanningEntryHandler();

    await expect(
      boundary.handle(
        intent({ version: "1.0.0", requestId: "start-1", kind: "startPlanning" }),
      ),
    ).resolves.toEqual({
      boundaryVersion: "1.0.0",
      status: "authorized",
      requestId: "start-1",
      intentKind: "startPlanning",
      reason: "start_planning_entry_authorized",
    });
  });

  it.each([
    intent({
      version: "1.0.0",
      requestId: "submit-1",
      kind: "submitGoal",
      goalText: "Become healthier",
    }),
    intent({
      version: "1.0.0",
      requestId: "resume-1",
      kind: "resumePlanning",
      goalId: "goal-1",
    }),
  ])("keeps $kind unavailable until a later construction unit", async (planningIntent) => {
    const handler = new PlanningEntryHandler();

    await expect(handler.handle(planningIntent)).resolves.toEqual({
      boundaryVersion: "1.0.0",
      status: "unavailable",
      requestId: planningIntent.requestId,
      intentKind: planningIntent.kind,
      reason: "planning_unavailable",
    });
  });
});
