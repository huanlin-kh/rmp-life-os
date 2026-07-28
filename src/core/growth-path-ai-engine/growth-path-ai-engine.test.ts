import { describe, expect, test } from "vitest";

import type {
  GrowthPathAIRequest,
  GrowthPathAIResponse,
} from "../growth-path-ai-contract";
import { runGrowthPathAIEngine } from "./growth-path-ai-engine";

const request: GrowthPathAIRequest = {
  schemaVersion: "1.0.0",
  requestId: "request-1",
  generationId: "generation-1",
  aggregateId: "goal-1",
  expectedAggregateVersion: 1,
  requestFingerprint: "sha256:goal-v1",
  knowledgeVersion: "1.0.0",
  promptVersion: "growth-path-ai.prompt.v1",
  outputSchemaVersion: "1.0.0",
  input: {
    goalText: "上架 RMP Life OS",
    deadline: "2027-01-09",
    optionalContext: null,
  },
};

const response: GrowthPathAIResponse = {
  schemaVersion: "1.0.0",
  requestId: request.requestId,
  generationId: request.generationId,
  requestFingerprint: request.requestFingerprint,
  responsibility: "goal_analysis",
  candidate: {
    responsibility: "goal_analysis",
    originalText: request.input.goalText,
    normalizedText: "在 2027-01-09 前上架 RMP Life OS",
    successDefinition: "应用通过审核并可公开下载",
    domain: "product_delivery",
    pathType: "hybrid",
    confidence: 0.9,
    warnings: [],
    stages: [1, 2, 3].map((order) => ({
      id: `stage-${order}`,
      title: `成长阶段 ${order}`,
      summary: `阶段 ${order} 摘要`,
      stateBefore: `阶段 ${order} 开始前`,
      stateAfter: `阶段 ${order} 完成后`,
      goalContribution: `推进目标 ${order}`,
      entryEvidence: [`进入证据 ${order}`],
      completionEvidence: [`完成证据 ${order}`],
      dependencyIds: order === 1 ? [] : [`stage-${order - 1}`],
      parallelStageIds: [],
      order,
    })),
    summaryPath: [1, 2, 3].map((order) => ({
      id: `summary-${order}`,
      title: `路径 ${order}`,
      summary: `路径摘要 ${order}`,
      sourceStageIds: [`stage-${order}`],
      order,
    })),
  },
  audit: {
    knowledgeVersion: request.knowledgeVersion,
    promptVersion: request.promptVersion,
    outputSchemaVersion: request.outputSchemaVersion,
    modelIdentifier: "provider/model-version",
    providerRequestId: "provider-request-1",
    startedAt: "2026-07-27T03:00:00.000Z",
    completedAt: "2026-07-27T03:00:01.000Z",
    latencyMilliseconds: 1000,
    rawResponse: "raw",
    validationResult: { ok: true, errors: [] },
  },
};

describe("Growth Path AI Engine", () => {
  test("returns the exact legal goal-analysis patch", () => {
    expect(runGrowthPathAIEngine(request, response)).toEqual({
      ok: true,
      patch: {
        generationId: request.generationId,
        requestFingerprint: request.requestFingerprint,
        candidate: response.candidate,
      },
    });
  });

  test("does not mutate request or response", () => {
    const requestBefore = structuredClone(request);
    const responseBefore = structuredClone(response);

    runGrowthPathAIEngine(request, response);

    expect(request).toEqual(requestBefore);
    expect(response).toEqual(responseBefore);
  });

  test("fails closed for stale output", () => {
    const stale = { ...response, requestFingerprint: "sha256:stale" };

    expect(runGrowthPathAIEngine(request, stale)).toEqual({
      ok: false,
      errors: ["response requestFingerprint does not match the active request"],
    });
  });

  test("fails closed for malformed output", () => {
    expect(runGrowthPathAIEngine(request, { requestId: request.requestId })).toEqual({
      ok: false,
      errors: expect.arrayContaining([expect.stringContaining("required property")]),
    });
  });

  test("fails closed for unsupported candidate claims", () => {
    const invalid = structuredClone(response);
    invalid.candidate.stages[1].dependencyIds = ["missing-stage"];

    expect(runGrowthPathAIEngine(request, invalid)).toEqual({
      ok: false,
      errors: expect.arrayContaining([
        "stage reference does not exist: missing-stage",
      ]),
    });
  });

  test("fails before constructing a patch when the provider audit rejected the response", () => {
    const rejected = structuredClone(response);
    rejected.audit.validationResult = { ok: false, errors: ["provider payload invalid"] };

    expect(runGrowthPathAIEngine(request, rejected)).toEqual({
      ok: false,
      errors: ["response audit validationResult must be successful"],
    });
  });

  test("fails closed without throwing for hostile response values", () => {
    const throwingGetter = Object.defineProperty({}, "requestId", {
      get: () => { throw new Error("hostile getter"); },
    });
    const { proxy, revoke } = Proxy.revocable({}, {});
    revoke();

    for (const hostile of [throwingGetter, proxy]) {
      expect(() => runGrowthPathAIEngine(request, hostile)).not.toThrow();
      expect(runGrowthPathAIEngine(request, hostile)).toEqual(expect.objectContaining({ ok: false }));
    }
  });

  test("uses the response canonical snapshot after a live Proxy passes validation", () => {
    const snapshotResponse = structuredClone(response);
    const replacementResponse = structuredClone(response);
    replacementResponse.generationId = "replacement-generation";
    replacementResponse.requestFingerprint = "sha256:replacement";
    replacementResponse.candidate.originalText = "替换目标";
    const liveResponse = new Proxy(snapshotResponse, {
      ownKeys: (target) => Reflect.ownKeys(target),
      getOwnPropertyDescriptor: (target, property) => Reflect.getOwnPropertyDescriptor(target, property),
      get: (target, property, receiver) => {
        if (property === "candidate" || property === "generationId" || property === "requestFingerprint") {
          return replacementResponse[property];
        }
        return Reflect.get(target, property, receiver);
      },
    });

    expect(runGrowthPathAIEngine(request, liveResponse)).toEqual({
      ok: true,
      patch: {
        generationId: request.generationId,
        requestFingerprint: request.requestFingerprint,
        candidate: snapshotResponse.candidate,
      },
    });
  });

  test.each([
    ["request identity", (value: GrowthPathAIResponse) => { value.requestId = "other-request"; }, "response requestId does not match the active request"],
    ["generation identity", (value: GrowthPathAIResponse) => { value.generationId = "other-generation"; }, "response generationId does not match the active request"],
    ["fingerprint", (value: GrowthPathAIResponse) => { value.requestFingerprint = "sha256:other"; }, "response requestFingerprint does not match the active request"],
    ["knowledge version", (value: GrowthPathAIResponse) => { value.audit.knowledgeVersion = "2.0.0"; }, "/audit/knowledgeVersion must be equal to constant"],
    ["prompt version", (value: GrowthPathAIResponse) => { value.audit.promptVersion = "other.prompt.v1"; }, "response promptVersion does not match the active request"],
    ["output schema version", (value: GrowthPathAIResponse) => { value.audit.outputSchemaVersion = "2.0.0"; }, "/audit/outputSchemaVersion must be equal to constant"],
    ["original goal", (value: GrowthPathAIResponse) => { value.candidate.originalText = "另一个目标"; }, "candidate originalText must equal request input.goalText"],
  ] as const)("fails closed when %s does not correlate to the active request", (_name, mutate, error) => {
    const mismatched = structuredClone(response);
    mutate(mismatched);

    expect(runGrowthPathAIEngine(request, mismatched)).toEqual({ ok: false, errors: [error] });
  });

  test("returns an immutable Contract snapshot instead of input references", () => {
    const result = runGrowthPathAIEngine(request, response);
    expect(result.ok).toBe(true);
    if (!result.ok) return;

    expect(result.patch.candidate).not.toBe(response.candidate);
    expect(Object.isFrozen(result.patch)).toBe(true);
    expect(Object.isFrozen(result.patch.candidate)).toBe(true);
    expect(Object.isFrozen(result.patch.candidate.stages)).toBe(true);

    response.candidate.normalizedText = "被篡改的输入";
    expect(result.patch.candidate.normalizedText).toBe("在 2027-01-09 前上架 RMP Life OS");
  });

  test("is deterministic for equivalent inputs", () => {
    const first = runGrowthPathAIEngine(request, response);
    const second = runGrowthPathAIEngine(request, response);

    expect(first).toEqual(second);
  });

  test("never returns audit, canonical entities, Events, or route state in its patch", () => {
    const result = runGrowthPathAIEngine(request, response);
    expect(result.ok).toBe(true);
    if (!result.ok) return;

    expect(Object.keys(result.patch).sort()).toEqual([
      "candidate",
      "generationId",
      "requestFingerprint",
    ]);
    expect(JSON.stringify(result.patch)).not.toMatch(
      /rawResponse|modelIdentifier|aggregateVersion|events|history|route/,
    );
  });
});
