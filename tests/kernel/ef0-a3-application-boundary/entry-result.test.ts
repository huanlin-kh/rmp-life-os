import { describe, expect, test } from "vitest";

import {
  PLANNING_ENTRY_BOUNDARY_VERSION,
  validatePlanningEntryAuthorizationResult,
} from "../../../src/core/planning-application-boundary";

describe("EF0-A3 Planning Entry Authorization Result", () => {
  test("accepts the exact authorized startPlanning result", () => {
    const value = {
      boundaryVersion: "1.0.0",
      status: "authorized",
      requestId: "req-start",
      intentKind: "startPlanning",
      reason: "start_planning_entry_authorized",
    };

    expect(PLANNING_ENTRY_BOUNDARY_VERSION).toBe("1.0.0");
    expect(validatePlanningEntryAuthorizationResult(value)).toEqual({ ok: true, value });
  });

  test.each(["submitGoal", "resumePlanning"] as const)(
    "accepts planning_unavailable for %s",
    (intentKind) => {
      const value = {
        boundaryVersion: "1.0.0",
        status: "unavailable",
        requestId: `req-${intentKind}`,
        intentKind,
        reason: "planning_unavailable",
      };

      expect(validatePlanningEntryAuthorizationResult(value)).toEqual({ ok: true, value });
    },
  );

  test.each(["invalid_contract", "duplicate_request"] as const)(
    "accepts the exact rejected reason %s",
    (reason) => {
      const value = {
        boundaryVersion: "1.0.0",
        status: "rejected",
        requestId: "req-rejected",
        reason,
      };

      expect(validatePlanningEntryAuthorizationResult(value)).toEqual({ ok: true, value });
    },
  );

  test("rejects unknown fields", () => {
    expect(
      validatePlanningEntryAuthorizationResult({
        boundaryVersion: "1.0.0",
        status: "unavailable",
        requestId: "req-unknown",
        intentKind: "submitGoal",
        reason: "planning_unavailable",
        repository: {},
      }),
    ).toEqual({ ok: false, error: "entry result contains forbidden or unknown fields" });
  });

  test.each([
    {},
    { boundaryVersion: "2.0.0", status: "rejected", requestId: "req", reason: "invalid_contract" },
    { boundaryVersion: "1.0.0", status: "invented", requestId: "req", reason: "invalid_contract" },
    { boundaryVersion: "1.0.0", status: "rejected", requestId: " ", reason: "invalid_contract" },
    {
      boundaryVersion: "1.0.0",
      status: "authorized",
      requestId: "req",
      intentKind: "submitGoal",
      reason: "start_planning_entry_authorized",
    },
    {
      boundaryVersion: "1.0.0",
      status: "unavailable",
      requestId: "req",
      intentKind: "startPlanning",
      reason: "planning_unavailable",
    },
    { boundaryVersion: "1.0.0", status: "rejected", requestId: "req", reason: "arbitrary" },
  ])("rejects invalid or incomplete result %#", (value) => {
    expect(validatePlanningEntryAuthorizationResult(value)).toEqual({
      ok: false,
      error: "entry result contains forbidden or unknown fields",
    });
  });
});
