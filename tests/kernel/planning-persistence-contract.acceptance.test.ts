import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

import { validatePersistenceFixture } from "../../src/core/planning-persistence-contract";

const root = "tests/fixtures/planning-persistence";
const validFiles = [
  "first-commit.json",
  "recovered-load.json",
  "sequential-commit.json",
  "two-goal-sorted-index.json",
  "version-conflict-error.json",
];
const invalidFiles = [
  "absolute-public-path.json",
  "duplicate-index-goal.json",
  "event-gap.json",
  "goal-mismatch.json",
  "malformed-hash.json",
  "silent-reset-recovery.json",
  "unsafe-path.json",
  "unsorted-index.json",
  "unsupported-format.json",
  "version-gap.json",
];

describe("Planning Persistence Contract shared fixtures", () => {
  test("classifies exactly five valid and ten invalid fixtures", () => {
    expect(files("valid")).toEqual(validFiles);
    expect(files("invalid")).toEqual(invalidFiles);
  });

  test.each(validFiles)("accepts %s", (file) => {
    const fixture = read("valid", file);
    expect(fixture.expected).toEqual({ valid: true });
    expect(validatePersistenceFixture(fixture)).toEqual({ ok: true, codes: [] });
  });

  test.each(invalidFiles)("rejects %s with only its declared code", (file) => {
    const fixture = read("invalid", file);
    const expectedCode = fixture.expected.code;
    expect(fixture.expected.valid).toBe(false);
    expect(expectedCode).toBeTypeOf("string");
    expect(validatePersistenceFixture(fixture)).toEqual({ ok: false, codes: [expectedCode] });
  });

  test("sorts index timestamps by their parsed instant", () => {
    const fixture = read("valid", "two-goal-sorted-index.json");
    fixture.documents.index.entries[0].updatedAt = "2026-07-13T03:00:00Z";
    fixture.documents.index.entries[1].updatedAt = "2026-07-13T03:00:00.100Z";

    expect(validatePersistenceFixture(fixture)).toEqual({ ok: false, codes: ["AGGREGATE_INVALID"] });
  });

  test.each([
    ["receipt storedVersion bound", "sequential-commit.json", (f: any) => { f.documents.receipt.storedVersion = 0; }, "AGGREGATE_INVALID"],
    ["offset committedAt", "sequential-commit.json", (f: any) => { f.documents.receipt.committedAt = "2026-07-13T10:00:00+08:00"; }, "AGGREGATE_INVALID"],
    ["invalid calendar date", "sequential-commit.json", (f: any) => { f.documents.receipt.committedAt = "2026-02-30T00:00:00Z"; }, "AGGREGATE_INVALID"],
    ["present document null", "first-commit.json", (f: any) => { f.documents.head = null; }, "AGGREGATE_INVALID"],
    ["empty goalId", "first-commit.json", (f: any) => { f.documents.head.goalId = ""; }, "AGGREGATE_INVALID"],
    ["empty normalizedText", "first-commit.json", (f: any) => { f.documents.metadata.normalizedText = ""; }, "AGGREGATE_INVALID"],
    ["extra production key", "first-commit.json", (f: any) => { f.documents.head.extra = true; }, "AGGREGATE_INVALID"],
    ["plan summary normalizedText", "first-commit.json", (f: any) => { f.documents.commitPlan.indexEntry.normalizedText = "Other"; }, "AGGREGATE_INVALID"],
    ["plan summary goalStatus", "first-commit.json", (f: any) => { f.documents.commitPlan.indexEntry.goalStatus = "paused"; }, "AGGREGATE_INVALID"],
    ["plan summary updatedAt", "first-commit.json", (f: any) => { f.documents.commitPlan.indexEntry.updatedAt = "2026-07-13T01:00:00.100Z"; }, "AGGREGATE_INVALID"],
    ["empty event evidence", "first-commit.json", (f: any) => { f.evidence.eventVersions = []; }, "EVENT_SEQUENCE_INVALID"],
    ["event range inverted", "first-commit.json", (f: any) => { f.documents.metadata.eventVersionStart = 2; }, "EVENT_SEQUENCE_INVALID"],
    ["event end not aggregate", "first-commit.json", (f: any) => { f.documents.metadata.eventVersionEnd = 2; }, "EVENT_SEQUENCE_INVALID"],
  ] as const)("rejects semantic mutation: %s", (_name, file, mutate, code) => {
    const fixture = read("valid", file);
    mutate(fixture);
    expect(validatePersistenceFixture(fixture)).toEqual({ ok: false, codes: [code] });
  });

  test.each(["quarantine/%2e%2e/private", "quarantine/%2F", "quarantine/%aa"])("rejects percent artifact %s", (artifactId) => {
    const fixture = read("valid", "recovered-load.json");
    fixture.documents.recoveryResult = { goalId: "goal-a", restoredVersion: 2, quarantinedArtifactIds: [artifactId], indexRebuilt: false, warnings: [] };
    expect(validatePersistenceFixture(fixture)).toEqual({ ok: false, codes: ["ENCODING_FAILED"] });
  });

  test("validates top-level and CommitPlan metadata independently", () => {
    const fixture = read("valid", "first-commit.json");
    fixture.documents.commitPlan.metadata.eventVersionStart = 2;
    fixture.documents.commitPlan.metadata.eventVersionEnd = 2;
    fixture.documents.commitPlan.eventVersionStart = 2;
    fixture.documents.commitPlan.eventVersionEnd = 2;

    expect(validatePersistenceFixture(fixture)).toEqual({ ok: false, codes: ["EVENT_SEQUENCE_INVALID"] });
  });

  test.each([["1"], [true], [null], [2]])("classifies storageFormatVersion scalar %j as unsupported", (storageFormatVersion) => {
    const fixture = read("valid", "first-commit.json");
    fixture.documents.head.storageFormatVersion = storageFormatVersion;
    expect(validatePersistenceFixture(fixture)).toEqual({ ok: false, codes: ["UNSUPPORTED_SCHEMA_VERSION"] });
  });
});

function files(group: "valid" | "invalid"): string[] {
  return readdirSync(join(root, group)).filter((file) => file.endsWith(".json")).sort();
}

function read(group: "valid" | "invalid", file: string): any {
  return JSON.parse(readFileSync(join(root, group, file), "utf8"));
}
