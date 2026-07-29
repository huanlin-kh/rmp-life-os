import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

import type { GoalAnalysisCandidate } from "../planning-contract";
import { GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS, type GrowthPathAICutoverCommitEnvelope, validateGrowthPathAICutoverCommit } from "./index";

const fixture = JSON.parse(readFileSync(join(process.cwd(), "tests/fixtures/planning/valid/ai-candidates.json"), "utf8")) as { value: GoalAnalysisCandidate[] };
const candidate = fixture.value[0];
const envelope: GrowthPathAICutoverCommitEnvelope = {
  schemaVersion: "1.0.0", responsibility: "goal_analysis", goalId: "goal-1", expectedAggregateVersion: 1,
  generationId: "generation-1", requestFingerprint: "sha256:goal-1-v1", candidate,
  audit: { knowledgeVersion: "1.0.0", promptVersion: "growth-path-ai.prompt.v1", outputSchemaVersion: "1.0.0", modelIdentifier: "provider/model-version", providerRequestId: "provider-request-1", startedAt: "2026-07-27T03:00:00.000Z", completedAt: "2026-07-27T03:00:01.000Z", latencyMilliseconds: 1000, rawResponse: "raw provider response", validationResult: { ok: true, errors: [] } },
};
const expected = { goalId: envelope.goalId, aggregateVersion: envelope.expectedAggregateVersion, generationId: envelope.generationId, requestFingerprint: envelope.requestFingerprint };

describe("Growth Path AI cutover contract", () => {
  test("accepts one complete candidate + audit atomic envelope", () => {
    expect(validateGrowthPathAICutoverCommit(envelope, expected)).toEqual({ ok: true, issues: [] });
  });
  test("publishes the exact atomic commit field permission", () => {
    expect(GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS).toEqual(["schemaVersion", "responsibility", "goalId", "expectedAggregateVersion", "generationId", "requestFingerprint", "candidate", "audit"]);
  });
  test.each([["goal", { ...expected, goalId: "goal-stale" }, "STALE_GOAL"], ["version", { ...expected, aggregateVersion: 2 }, "STALE_AGGREGATE_VERSION"], ["generation", { ...expected, generationId: "generation-stale" }, "STALE_GENERATION_ID"], ["fingerprint", { ...expected, requestFingerprint: "sha256:stale" }, "STALE_REQUEST_FINGERPRINT"]])("rejects stale %s context", (_name, changedExpected, code) => {
    expect(validateGrowthPathAICutoverCommit(envelope, changedExpected).issues).toContainEqual(expect.objectContaining({ code }));
  });
  test("rejects an incomplete or failed audit", () => {
    const incomplete = structuredClone(envelope) as unknown as Record<string, unknown>;
    incomplete.audit = { ...envelope.audit, rawResponse: "" };
    const failed = { ...envelope, audit: { ...envelope.audit, validationResult: { ok: false, errors: ["schema invalid"] } } };
    expect(validateGrowthPathAICutoverCommit(incomplete, expected).issues).toContainEqual(expect.objectContaining({ code: "AUDIT_INCOMPLETE" }));
    expect(validateGrowthPathAICutoverCommit(failed, expected).issues).toContainEqual(expect.objectContaining({ code: "GENERATION_NOT_VALIDATED" }));
  });
  test("rejects persistence fields and unknown fields in the candidate or envelope", () => {
    const pollutedCandidate = { ...candidate, aggregateVersion: 2 };
    const pollutedEnvelope = { ...envelope, candidate: pollutedCandidate, publicDiagnostics: envelope.audit.rawResponse };
    const result = validateGrowthPathAICutoverCommit(pollutedEnvelope, expected);
    expect(result.issues).toContainEqual(expect.objectContaining({ code: "UNKNOWN_COMMIT_FIELD" }));
    expect(result.issues).toContainEqual(expect.objectContaining({ code: "INVALID_CANDIDATE" }));
  });
  test("rejects non-canonical audit keysets and hostile audit values", () => {
    const attacks: Array<[string, GrowthPathAICutoverCommitEnvelope]> = [
      ["extra audit field", { ...envelope, audit: { ...envelope.audit, apiKey: "secret" } } as unknown as GrowthPathAICutoverCommitEnvelope],
      ["extra validation field", { ...envelope, audit: { ...envelope.audit, validationResult: { ...envelope.audit.validationResult, generationId: envelope.generationId } } } as unknown as GrowthPathAICutoverCommitEnvelope],
      ["control in model", { ...envelope, audit: { ...envelope.audit, modelIdentifier: "model\u0000v1" } }],
      ["invisible raw response", { ...envelope, audit: { ...envelope.audit, rawResponse: "\u200B" } }],
      ["infinite latency", { ...envelope, audit: { ...envelope.audit, latencyMilliseconds: Number.POSITIVE_INFINITY } }],
    ];
    for (const [name, attacked] of attacks) {
      expect(validateGrowthPathAICutoverCommit(attacked, expected), name).toEqual(expect.objectContaining({ ok: false }));
    }
  });
  test("rejects non-canonical cutover identifiers even when expected context repeats them", () => {
    const hostile = ["\u200B", "id\u0000", "id\u034F", "id\u180B", "id\u3164", "id\uFE00", "id\uFFF0", "id with space"];
    for (const identifier of hostile) {
      const generation = { ...envelope, generationId: identifier };
      expect(validateGrowthPathAICutoverCommit(generation, { ...expected, generationId: identifier }).ok, `generationId ${JSON.stringify(identifier)}`).toBe(false);
      const fingerprint = { ...envelope, requestFingerprint: identifier };
      expect(validateGrowthPathAICutoverCommit(fingerprint, { ...expected, requestFingerprint: identifier }).ok, `fingerprint ${JSON.stringify(identifier)}`).toBe(false);
      const provider = { ...envelope, audit: { ...envelope.audit, providerRequestId: identifier } };
      expect(validateGrowthPathAICutoverCommit(provider, expected), `providerRequestId ${JSON.stringify(identifier)}`).toEqual(expect.objectContaining({ ok: false }));
    }
  });
  test("rejects a non-finite or fractional aggregate version even when the expected context repeats it", () => {
    for (const aggregateVersion of [Number.POSITIVE_INFINITY, 1.5]) {
      const attacked = { ...envelope, expectedAggregateVersion: aggregateVersion };
      expect(validateGrowthPathAICutoverCommit(attacked, { ...expected, aggregateVersion })).toEqual(expect.objectContaining({ ok: false }));
    }
  });
  test("fails closed without invoking hostile object behavior", () => {
    const nullPrototype = Object.assign(Object.create(null) as Record<string, unknown>, envelope);
    const throwingGetter = { ...envelope } as Record<string, unknown>;
    Object.defineProperty(throwingGetter, "candidate", {
      enumerable: true,
      get() { throw new Error("candidate getter must not run"); },
    });
    const throwingProxy = new Proxy({ ...envelope }, {
      ownKeys() { throw new Error("proxy ownKeys trap"); },
    });
    const hostileExpected = new Proxy({ ...expected }, {
      getOwnPropertyDescriptor() { throw new Error("expected descriptor trap"); },
    });

    for (const [name, value, context] of [
      ["null prototype", nullPrototype, expected],
      ["throwing getter", throwingGetter, expected],
      ["throwing proxy", throwingProxy, expected],
      ["hostile expected", envelope, hostileExpected],
    ] as const) {
      expect(() => validateGrowthPathAICutoverCommit(value, context), name).not.toThrow();
      expect(validateGrowthPathAICutoverCommit(value, context), name).toEqual(expect.objectContaining({ ok: false }));
    }
  });
  test("rejects symbols, sparse or decorated arrays, and non-finite JSON numbers", () => {
    const symbolEnvelope = { ...envelope } as GrowthPathAICutoverCommitEnvelope & { [key: symbol]: string };
    symbolEnvelope[Symbol("hidden")] = "reject";
    const sparseStages = structuredClone(candidate.stages);
    delete sparseStages[1];
    const decoratedStages = structuredClone(candidate.stages) as typeof candidate.stages & { hidden?: string };
    decoratedStages.hidden = "reject";
    const attacks: Array<[string, unknown]> = [
      ["symbol key", symbolEnvelope],
      ["sparse array", { ...envelope, candidate: { ...candidate, stages: sparseStages } }],
      ["extra array key", { ...envelope, candidate: { ...candidate, stages: decoratedStages } }],
      ["non-finite candidate number", { ...envelope, candidate: { ...candidate, confidence: Number.NaN } }],
    ];
    for (const [name, attacked] of attacks) {
      expect(() => validateGrowthPathAICutoverCommit(attacked, expected), name).not.toThrow();
      expect(validateGrowthPathAICutoverCommit(attacked, expected), name).toEqual(expect.objectContaining({ ok: false }));
    }
  });
  test("fails closed at the canonical snapshot depth limit", () => {
    let nested: Record<string, unknown> = {};
    for (let depth = 0; depth < 140; depth += 1) nested = { nested };
    const attacked = { ...envelope, extra: nested };
    expect(() => validateGrowthPathAICutoverCommit(attacked, expected)).not.toThrow();
    expect(validateGrowthPathAICutoverCommit(attacked, expected)).toEqual({
      ok: false,
      issues: [expect.objectContaining({ code: "INVALID_ENVELOPE", message: expect.stringContaining("canonical JSON") })],
    });
  });
});
