import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";
import type { GoalAnalysisCandidate } from "../planning-contract";
import type { GrowthPathAIRequest, GrowthPathAIResponse } from "../growth-path-ai-contract";
import { runGrowthPathAICutoverEngine } from "./index";

const fixture = JSON.parse(readFileSync(join(process.cwd(), "tests/fixtures/planning/valid/ai-candidates.json"), "utf8")) as { value: GoalAnalysisCandidate[] };
const request: GrowthPathAIRequest = { schemaVersion: "1.0.0", requestId: "request-1", generationId: "generation-1", aggregateId: "goal-1", expectedAggregateVersion: 1, requestFingerprint: "sha256:goal-1-v1", knowledgeVersion: "1.0.0", promptVersion: "growth-path-ai.prompt.v1", outputSchemaVersion: "1.0.0", input: { goalText: "上架应用", deadline: "2027-01-09", optionalContext: null } };
const response: GrowthPathAIResponse = { schemaVersion: "1.0.0", requestId: request.requestId, generationId: request.generationId, requestFingerprint: request.requestFingerprint, responsibility: "goal_analysis", candidate: fixture.value[0], audit: { knowledgeVersion: request.knowledgeVersion, promptVersion: request.promptVersion, outputSchemaVersion: request.outputSchemaVersion, modelIdentifier: "provider/model-version", providerRequestId: "provider-request-1", startedAt: "2026-07-27T03:00:00.000Z", completedAt: "2026-07-27T03:00:01.000Z", latencyMilliseconds: 1000, rawResponse: "raw provider response", validationResult: { ok: true, errors: [] } } };
const expected = { goalId: request.aggregateId, aggregateVersion: request.expectedAggregateVersion, generationId: request.generationId, requestFingerprint: request.requestFingerprint };

describe("Growth Path AI cutover engine", () => {
  test("returns one exact candidate + audit atomic envelope", () => {
    expect(runGrowthPathAICutoverEngine(request, response, expected)).toEqual({ ok: true, envelope: { schemaVersion: "1.0.0", responsibility: "goal_analysis", goalId: request.aggregateId, expectedAggregateVersion: request.expectedAggregateVersion, generationId: request.generationId, requestFingerprint: request.requestFingerprint, candidate: response.candidate, audit: response.audit } });
  });
  test("fails closed when the provider response is stale or invalid", () => {
    expect(runGrowthPathAICutoverEngine(request, { ...response, requestFingerprint: "sha256:stale" }, expected)).toMatchObject({ ok: false, reason: "growth_path_generation_rejected" });
    expect(runGrowthPathAICutoverEngine(request, { ...response, audit: { ...response.audit, validationResult: { ok: false, errors: ["invalid"] } } }, expected)).toMatchObject({ ok: false, reason: "growth_path_generation_rejected" });
  });
  test("fails closed when canonical context moved after generation", () => {
    expect(runGrowthPathAICutoverEngine(request, response, { ...expected, aggregateVersion: 2 })).toMatchObject({ ok: false, reason: "cutover_contract_rejected", issues: [expect.stringContaining("STALE_AGGREGATE_VERSION")] });
  });
  test("does not mutate its request, response, or expected context", () => {
    const before = structuredClone({ request, response, expected }); runGrowthPathAICutoverEngine(request, response, expected); expect({ request, response, expected }).toEqual(before);
  });
  test("uses only validated request and response snapshots after schema validation", () => {
    const canonical = { ok: true, envelope: expect.objectContaining({
      goalId: request.aggregateId,
      expectedAggregateVersion: request.expectedAggregateVersion,
      audit: expect.objectContaining({
        modelIdentifier: response.audit.modelIdentifier,
        rawResponse: response.audit.rawResponse,
      }),
    }) };
    const cases: Array<[string, GrowthPathAIRequest, GrowthPathAIResponse]> = [
      ["throwing aggregate read", new Proxy(request, {
        get(target, key, receiver) {
          if (key === "aggregateId") throw new Error("raw aggregateId reread");
          return Reflect.get(target, key, receiver);
        },
      }), response],
      ["substituted aggregate and version", new Proxy(request, {
        get(target, key, receiver) {
          if (key === "aggregateId") return "goal-forged-after-validation";
          if (key === "expectedAggregateVersion") return 999;
          return Reflect.get(target, key, receiver);
        },
      }), response],
      ["throwing audit read", request, new Proxy(response, {
        get(target, key, receiver) {
          if (key === "audit") throw new Error("raw audit reread");
          return Reflect.get(target, key, receiver);
        },
      })],
      ["substituted audit", request, new Proxy(response, {
        get(target, key, receiver) {
          if (key === "audit") return { ...response.audit, modelIdentifier: "attacker-model", rawResponse: "forged raw" };
          return Reflect.get(target, key, receiver);
        },
      })],
    ];
    for (const [name, hostileRequest, hostileResponse] of cases) {
      let accepted: ReturnType<typeof runGrowthPathAICutoverEngine> | undefined;
      expect(() => { accepted = runGrowthPathAICutoverEngine(hostileRequest, hostileResponse, expected); }, name).not.toThrow();
      expect(accepted, name).toEqual(canonical);
      const movedContext = { ...expected, aggregateVersion: expected.aggregateVersion + 1 };
      let rejected: ReturnType<typeof runGrowthPathAICutoverEngine> | undefined;
      expect(() => { rejected = runGrowthPathAICutoverEngine(hostileRequest, hostileResponse, movedContext); }, `${name} rejected`).not.toThrow();
      expect(rejected, `${name} rejected`).toMatchObject({
        ok: false,
        reason: "cutover_contract_rejected",
        issues: [expect.stringContaining("STALE_AGGREGATE_VERSION")],
      });
    }
  });
  test("fails closed at the engine-entry snapshot depth budget", () => {
    let nested: Record<string, unknown> = {};
    for (let depth = 0; depth < 140; depth += 1) nested = { nested };
    const deepRequest = { ...request, extra: nested } as unknown as GrowthPathAIRequest;
    const deepResponse = { ...response, extra: nested } as unknown as GrowthPathAIResponse;
    const cyclicRequest = structuredClone(request) as unknown as GrowthPathAIRequest & { cycle?: unknown };
    cyclicRequest.cycle = cyclicRequest;
    const expectedFailure = {
      ok: false,
      reason: "growth_path_generation_rejected",
      issues: ["schema validation failed closed"],
    };

    expect(() => runGrowthPathAICutoverEngine(deepRequest, response, expected)).not.toThrow();
    expect(runGrowthPathAICutoverEngine(deepRequest, response, expected)).toEqual(expectedFailure);
    expect(() => runGrowthPathAICutoverEngine(request, deepResponse, expected)).not.toThrow();
    expect(runGrowthPathAICutoverEngine(request, deepResponse, expected)).toEqual(expectedFailure);
    expect(() => runGrowthPathAICutoverEngine(cyclicRequest, response, expected)).not.toThrow();
    expect(runGrowthPathAICutoverEngine(cyclicRequest, response, expected)).toEqual(expectedFailure);
  });
});
