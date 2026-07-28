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
});
