import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

import {
  SWIFTUI_INTENT_OPERATIONS,
  SWIFTUI_INTENT_TARGETS,
} from "../../src/core/swiftui-intent-contract/types";
import { validateSwiftUIIntent } from "../../src/core/swiftui-intent-contract/validate";

const read = (path: string) => readFileSync(path, "utf8");

describe("MVP-T14 production-flow Intent authority", () => {
  test("keeps the seven operations and adds only the three required flow targets", () => {
    expect(SWIFTUI_INTENT_OPERATIONS).toEqual([
      "start", "submit", "confirm", "retry", "cancel", "resume", "delete",
    ]);
    expect(SWIFTUI_INTENT_TARGETS).toEqual([
      "planning", "goal_research", "diagnosis", "position", "result_clarification",
      "sop", "expedition", "action", "evidence", "problem_archive",
      "membership", "ui_recovery", "base", "honor", "companion",
    ]);
  });

  test.each(["base", "honor", "companion"] as const)(
    "validates the %s target through the existing strict contract",
    (target) => {
      expect(validateSwiftUIIntent({
        schemaVersion: "1.0.0",
        requestId: `request-${target}`,
        operation: "submit",
        target,
        actorReference: "current-human",
        correlationId: `correlation-${target}`,
        subjectId: null,
        expectedVersion: null,
        humanConfirmed: false,
        payload: { action: "submit", source: "mvp-t14-production-flow" },
      })).toMatchObject({ ok: true });
    },
  );

  test("keeps unknown-field rejection and Swift mirror parity", () => {
    const invalid = validateSwiftUIIntent({
      schemaVersion: "1.0.0", requestId: "request-invalid", operation: "submit",
      target: "base", actorReference: "current-human", correlationId: "correlation-invalid",
      subjectId: null, expectedVersion: null, humanConfirmed: false,
      payload: { action: "submit" }, leakedAuthority: true,
    });
    expect(invalid).toMatchObject({ ok: false });
    const schema = JSON.parse(read("src/core/swiftui-intent-contract/schema.json"));
    expect(schema.properties.target.enum).toEqual(SWIFTUI_INTENT_TARGETS);
    const swift = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentContract.swift");
    for (const target of ["base", "honor", "companion"]) {
      expect(swift).toMatch(new RegExp(`case[^\\n]*\\b${target}\\b`));
    }
  });
});
