import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import {
  SWIFTUI_INTENT_OPERATIONS,
  SWIFTUI_INTENT_SCHEMA_VERSION,
  SWIFTUI_INTENT_TARGETS,
  type SwiftUIIntent,
} from "../../src/core/swiftui-intent-contract/types";
import { validateSwiftUIIntent } from "../../src/core/swiftui-intent-contract/validate";

const fixture = JSON.parse(readFileSync(
  "src/core/swiftui-intent-contract/fixtures/v1.json",
  "utf8",
)) as SwiftUIIntent;

describe("MVP-T12 SwiftUI Intent contract", () => {
  it("defines the exact seven governed operations", () => {
    expect(SWIFTUI_INTENT_OPERATIONS).toEqual([
      "start", "submit", "confirm", "retry", "cancel", "resume", "delete",
    ]);
  });

  it("closes every authorized application domain without adding an operation", () => {
    expect(SWIFTUI_INTENT_TARGETS).toEqual([
      "planning", "goal_research", "diagnosis", "position", "result_clarification",
      "sop", "expedition", "action", "evidence", "problem_archive", "membership",
      "ui_recovery", "base", "honor", "companion",
    ]);
  });

  it("accepts the canonical fixture and rejects unknown fields", () => {
    expect(validateSwiftUIIntent(fixture)).toEqual({ ok: true, value: fixture });
    expect(validateSwiftUIIntent({ ...fixture, surprise: true })).toEqual({
      ok: false,
      error: "intent contains forbidden or unknown fields",
    });
  });

  it("rejects unsupported schema versions, invalid enums and missing identity", () => {
    expect(validateSwiftUIIntent({ ...fixture, schemaVersion: "2.0.0" }).ok).toBe(false);
    expect(validateSwiftUIIntent({ ...fixture, operation: "commit" }).ok).toBe(false);
    expect(validateSwiftUIIntent({ ...fixture, requestId: "" }).ok).toBe(false);
    expect(fixture.schemaVersion).toBe(SWIFTUI_INTENT_SCHEMA_VERSION);
  });

  it("requires human confirmation for delete and prevents a View from requesting version commit", () => {
    expect(validateSwiftUIIntent({ ...fixture, operation: "delete", humanConfirmed: false }).ok).toBe(false);
    expect(JSON.stringify(fixture)).not.toContain("versionCommit");
  });

  it("rejects unknown operation payload fields", () => {
    expect(validateSwiftUIIntent({
      ...fixture,
      payload: { ...fixture.payload, directStore: "forbidden" },
    }).ok).toBe(false);
    expect(validateSwiftUIIntent({
      ...fixture,
      payload: { action: "delete" },
    }).ok).toBe(false);
  });
});
