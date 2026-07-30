import { readFileSync } from "node:fs";

import { describe, expect, test } from "vitest";

import { validatePlanningPatch } from "../planning-contract";
import {
  GROWTH_PATH_AI_PATCH_ALLOWED_FIELDS,
  GROWTH_PATH_AI_REQUEST_ALLOWED_FIELDS,
  GROWTH_PATH_AI_RESPONSE_ALLOWED_FIELDS,
  GROWTH_PATH_AI_SCHEMAS,
  asGrowthPathAIPatch,
  asGrowthPathAIRequest,
  validateGrowthPathAIPatch,
  validateGrowthPathAIRequest,
  validateGrowthPathAIResponse,
  validateGrowthPathAIResponseAgainstRequest,
  type GrowthPathAIPatch,
  type GrowthPathAIRequest,
  type GrowthPathAIResponse,
} from ".";

type Mutable<T> = T extends readonly unknown[]
  ? number extends T["length"]
    ? Mutable<T[number]>[]
    : { -readonly [Key in keyof T]: Mutable<T[Key]> }
  : T extends object
    ? { -readonly [Key in keyof T]: Mutable<T[Key]> }
    : T;

function mutableClone<T>(value: T): Mutable<T> {
  return structuredClone(value) as unknown as Mutable<T>;
}

const request: GrowthPathAIRequest = {
  schemaVersion: "1.0.0",
  requestId: "request-growth-path-1",
  generationId: "generation-growth-path-1",
  aggregateId: "goal-1",
  expectedAggregateVersion: 1,
  requestFingerprint: "sha256:goal-1-v1-growth-path",
  knowledgeVersion: "1.0.0",
  promptVersion: "growth-path-ai.prompt.v1",
  outputSchemaVersion: "1.0.0",
  input: {
    goalText: "上架 RMP Life OS",
    deadline: "2027-01-09",
    optionalContext: "本地优先，先完成核心闭环",
  },
};

const candidate = {
  responsibility: "goal_analysis" as const,
  originalText: request.input.goalText,
  normalizedText: "在 2027-01-09 前上架 RMP Life OS",
  successDefinition: "应用通过审核并可公开下载",
  domain: "product_delivery",
  pathType: "hybrid" as const,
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
    summary: "路径摘要",
    sourceStageIds: [`stage-${order}`],
    order,
  })),
};

const response: GrowthPathAIResponse = {
  schemaVersion: "1.0.0",
  requestId: request.requestId,
  generationId: request.generationId,
  requestFingerprint: request.requestFingerprint,
  responsibility: "goal_analysis",
  candidate,
  audit: {
    knowledgeVersion: request.knowledgeVersion,
    promptVersion: request.promptVersion,
    outputSchemaVersion: request.outputSchemaVersion,
    modelIdentifier: "provider/model-version",
    providerRequestId: "provider-request-1",
    startedAt: "2026-07-27T03:00:00.000Z",
    completedAt: "2026-07-27T03:00:01.250Z",
    latencyMilliseconds: 1250,
    rawResponse: "{\"responsibility\":\"goal_analysis\"}",
    validationResult: { ok: true, errors: [] },
  },
};

const patch: GrowthPathAIPatch = {
  generationId: request.generationId,
  requestFingerprint: request.requestFingerprint,
  candidate,
};

describe("Growth Path AI Contract", () => {
  test("accepts a versioned and fingerprinted request", () => {
    expect(validateGrowthPathAIRequest(request)).toEqual({ ok: true, errors: [] });
  });

  test("accepts an internal response with complete generation audit", () => {
    expect(validateGrowthPathAIResponse(response)).toEqual({ ok: true, errors: [] });
    expect(validateGrowthPathAIResponseAgainstRequest(response, request)).toEqual({ ok: true, errors: [] });
  });

  test("produces only the frozen goal-analysis acceptance patch", () => {
    expect(GROWTH_PATH_AI_PATCH_ALLOWED_FIELDS).toEqual(["candidate", "generationId", "requestFingerprint"]);
    expect(validateGrowthPathAIPatch(patch)).toEqual({ ok: true, errors: [] });
    expect(validatePlanningPatch("goal_analysis", patch)).toEqual({ ok: true, errors: [] });
  });

  test("rejects downstream generation responsibility", () => {
    const invalid = structuredClone(response) as unknown as Record<string, unknown>;
    invalid.responsibility = "current_quest";
    expect(validateGrowthPathAIResponse(invalid)).toEqual({ ok: false, errors: expect.arrayContaining([expect.stringContaining("responsibility")]) });
  });

  test("rejects persistence and authority fields in a patch", () => {
    const invalid = { ...patch, aggregateVersion: 2, events: [], route: "stage_selection" };
    expect(validateGrowthPathAIPatch(invalid)).toEqual({ ok: false, errors: expect.arrayContaining(["goal_analysis patch contains forbidden field: aggregateVersion", "goal_analysis patch contains forbidden field: events", "goal_analysis patch contains forbidden field: route"]) });
  });

  test("rejects a stale response identity", () => {
    expect(validateGrowthPathAIResponseAgainstRequest({ ...response, requestFingerprint: "sha256:stale" }, request)).toEqual({ ok: false, errors: ["response requestFingerprint does not match the active request"] });
  });

  test("rejects candidate input substitution", () => {
    const substituted = structuredClone(response);
    substituted.candidate.originalText = "另一个目标";
    expect(validateGrowthPathAIResponseAgainstRequest(substituted, request)).toEqual({ ok: false, errors: ["candidate originalText must equal request input.goalText"] });
  });

  test("rejects low-confidence output without a warning", () => {
    const invalid = structuredClone(patch);
    invalid.candidate.confidence = 0.4;
    expect(validateGrowthPathAIPatch(invalid)).toEqual({ ok: false, errors: expect.arrayContaining([expect.stringContaining("low-confidence candidate must contain a warning")]) });
  });

  test("rejects incomplete or secret-bearing audit envelopes", () => {
    const incomplete = structuredClone(response) as unknown as Record<string, unknown>;
    const audit = incomplete.audit as Record<string, unknown>;
    delete audit.promptVersion;
    audit.apiKey = "secret";
    const result = validateGrowthPathAIResponse(incomplete);
    expect(result.ok).toBe(false);
    expect(result.errors).toEqual(expect.arrayContaining([expect.stringContaining("promptVersion"), expect.stringContaining("additional properties")]));
  });

  test("fails closed for malformed unknown correlation inputs", () => {
    expect(() => validateGrowthPathAIResponseAgainstRequest(null, { input: null })).not.toThrow();
    expect(validateGrowthPathAIResponseAgainstRequest(null, { input: null })).toEqual(expect.objectContaining({ ok: false }));
  });

  test("fails closed before frozen business validation for partial candidates", () => {
    const partialResponse = { ...response, candidate: { responsibility: "goal_analysis" } };
    const partialPatch = { ...patch, candidate: { responsibility: "goal_analysis" } };
    const missingDependencies = structuredClone(patch);
    delete (missingDependencies.candidate.stages[0] as Partial<typeof missingDependencies.candidate.stages[number]>).dependencyIds;

    expect(() => validateGrowthPathAIResponse(partialResponse)).not.toThrow();
    expect(validateGrowthPathAIResponse(partialResponse)).toEqual(expect.objectContaining({ ok: false }));
    expect(() => validateGrowthPathAIPatch(partialPatch)).not.toThrow();
    expect(validateGrowthPathAIPatch(partialPatch)).toEqual(expect.objectContaining({ ok: false }));
    expect(() => validateGrowthPathAIPatch(missingDependencies)).not.toThrow();
    expect(validateGrowthPathAIPatch(missingDependencies)).toEqual(expect.objectContaining({ ok: false }));
  });

  test("fails closed for throwing getters and revoked proxies at every public boundary", () => {
    const throwingGetter = Object.defineProperty({}, "requestId", { get: () => { throw new Error("hostile getter"); } });
    const { proxy, revoke } = Proxy.revocable({}, {});
    revoke();

    for (const validate of [
      () => validateGrowthPathAIRequest(throwingGetter),
      () => validateGrowthPathAIResponse(throwingGetter),
      () => validateGrowthPathAIPatch(throwingGetter),
      () => validateGrowthPathAIResponseAgainstRequest(throwingGetter, request),
      () => validateGrowthPathAIRequest(proxy),
      () => validateGrowthPathAIResponse(proxy),
      () => validateGrowthPathAIPatch(proxy),
      () => validateGrowthPathAIResponseAgainstRequest(response, proxy),
    ]) {
      expect(validate).not.toThrow();
      expect(validate()).toEqual(expect.objectContaining({ ok: false }));
    }
  });

  test("requires non-blank evidence at both Stage boundaries", () => {
    const emptyEntry = structuredClone(patch);
    emptyEntry.candidate.stages[0].entryEvidence = [];
    const blankCompletion = structuredClone(patch);
    blankCompletion.candidate.stages[0].completionEvidence = ["  "];

    expect(validateGrowthPathAIPatch(emptyEntry)).toEqual({ ok: false, errors: expect.arrayContaining([expect.stringContaining("entryEvidence")]) });
    expect(validateGrowthPathAIPatch(blankCompletion)).toEqual({ ok: false, errors: expect.arrayContaining([expect.stringContaining("completionEvidence")]) });
    expect(validateGrowthPathAIPatch(patch)).toEqual({ ok: true, errors: [] });
  });

  test("rejects non-canonical JSON object and array boundaries without executing input behavior", () => {
    const inherited = Object.assign(Object.create({ inherited: "no" }), request);
    const hidden = structuredClone(request);
    Object.defineProperty(hidden, "hidden", { value: "no", enumerable: false });
    const symbolBearing = Object.assign(structuredClone(request), { [Symbol("hidden")]: "no" });
    const accessor = structuredClone(request) as unknown as Record<string, unknown>;
    Object.defineProperty(accessor, "requestId", { get: () => request.requestId, enumerable: true });
    const exoticArray = structuredClone(patch);
    Object.assign(exoticArray.candidate.stages, { map: () => [] });

    for (const invalid of [inherited, hidden, symbolBearing, accessor]) {
      expect(() => validateGrowthPathAIRequest(invalid)).not.toThrow();
      expect(validateGrowthPathAIRequest(invalid)).toEqual(expect.objectContaining({ ok: false }));
    }
    expect(() => validateGrowthPathAIPatch(exoticArray)).not.toThrow();
    expect(validateGrowthPathAIPatch(exoticArray)).toEqual(expect.objectContaining({ ok: false }));
  });

  test("uses a safe candidate snapshot before frozen validation", () => {
    const dangling = structuredClone(patch);
    dangling.candidate.stages[1].dependencyIds = ["missing-stage"];

    expect(validateGrowthPathAIPatch(dangling)).toEqual({ ok: false, errors: expect.arrayContaining([expect.stringContaining("stage reference does not exist")]) });
  });

  test("rejects blank and invisible text consistently", () => {
    const blankRequest = { ...request, requestId: "\u200B", input: { ...request.input, goalText: " \t" } };
    const blankPatch = mutableClone(patch);
    blankPatch.generationId = " ";
    blankPatch.candidate.stages[0].entryEvidence = ["\u200B"];

    expect(validateGrowthPathAIRequest(blankRequest)).toEqual(expect.objectContaining({ ok: false }));
    expect(validateGrowthPathAIPatch(blankPatch)).toEqual(expect.objectContaining({ ok: false }));
  });

  test("keeps schemas protected from external mutation", () => {
    const requestSchema = GROWTH_PATH_AI_SCHEMAS.find((schema) => String(schema.$id).includes("growth-path-ai/request"));
    try { (requestSchema as { type?: string }).type = "string"; } catch { /* frozen by contract */ }
    expect(validateGrowthPathAIRequest(request)).toEqual({ ok: true, errors: [] });
  });

  test("returns deep-frozen snapshots from as helpers", () => {
    const requestInput = mutableClone(request);
    const patchInput = mutableClone(patch);
    const acceptedRequest = asGrowthPathAIRequest(requestInput);
    const acceptedPatch = asGrowthPathAIPatch(patchInput);
    requestInput.input.goalText = "mutated";
    patchInput.candidate.stages[0].title = "mutated";

    expect(acceptedRequest?.input.goalText).toBe(request.input.goalText);
    expect(acceptedPatch?.candidate.stages[0].title).toBe(patch.candidate.stages[0].title);
    expect(Object.isFrozen(acceptedRequest?.input)).toBe(true);
    expect(Object.isFrozen(acceptedPatch?.candidate.stages)).toBe(true);
  });

  test("keeps permission constants in parity with exact contract envelopes", () => {
    expect(Object.keys(request).sort()).toEqual([...GROWTH_PATH_AI_REQUEST_ALLOWED_FIELDS].sort());
    expect(Object.keys(response).sort()).toEqual([...GROWTH_PATH_AI_RESPONSE_ALLOWED_FIELDS].sort());
    expect(Object.keys(patch).sort()).toEqual([...GROWTH_PATH_AI_PATCH_ALLOWED_FIELDS].sort());
  });

  test("accepts schema-aligned audit success and failure result unions", () => {
    const failedAudit = mutableClone(response);
    failedAudit.audit.validationResult = { ok: false, errors: ["candidate rejected"] };

    expect(validateGrowthPathAIResponse(failedAudit)).toEqual(expect.objectContaining({ ok: false }));
    expect(validateGrowthPathAIResponseAgainstRequest(failedAudit, request)).toEqual(expect.objectContaining({ ok: false }));
  });

  test("preserves JSON __proto__ as an own forbidden key without prototype pollution", () => {
    const inject = <T extends object>(value: T): T => JSON.parse(`${JSON.stringify(value).slice(0, -1)},"__proto__":{"polluted":true}}`) as T;
    const injectedRequest = inject(request);
    const injectedResponse = inject(response);
    const injectedPatch = inject(patch);

    expect(validateGrowthPathAIRequest(injectedRequest)).toEqual(expect.objectContaining({ ok: false }));
    expect(validateGrowthPathAIResponse(injectedResponse)).toEqual(expect.objectContaining({ ok: false }));
    expect(validateGrowthPathAIPatch(injectedPatch)).toEqual(expect.objectContaining({ ok: false }));
    expect(asGrowthPathAIRequest(injectedRequest)).toBeUndefined();
    expect(asGrowthPathAIPatch(injectedPatch)).toBeUndefined();
    expect(({} as { polluted?: boolean }).polluted).toBeUndefined();
  });

  test("rejects all reviewed invisible-only identifiers, goals, and evidence", () => {
    for (const invisible of ["\u034F", "\u3164", "\uFFA0"]) {
      expect(validateGrowthPathAIRequest({ ...request, requestId: invisible })).toEqual(expect.objectContaining({ ok: false }));
      expect(validateGrowthPathAIRequest({ ...request, input: { ...request.input, goalText: invisible } })).toEqual(expect.objectContaining({ ok: false }));
      const invalidPatch = structuredClone(patch);
      invalidPatch.candidate.stages[0].entryEvidence = [invisible];
      expect(validateGrowthPathAIPatch(invalidPatch)).toEqual(expect.objectContaining({ ok: false }));
    }
  });

  test("compares permission constants directly against schema properties", () => {
    const schemaProperties = (name: string) => Object.keys((GROWTH_PATH_AI_SCHEMAS.find((schema) => String(schema.$id).includes(name)) as { properties: object }).properties).sort();
    expect(schemaProperties("growth-path-ai/request")).toEqual([...GROWTH_PATH_AI_REQUEST_ALLOWED_FIELDS].sort());
    expect(schemaProperties("growth-path-ai/response")).toEqual([...GROWTH_PATH_AI_RESPONSE_ALLOWED_FIELDS].sort());
    expect(schemaProperties("growth-path-ai/patch")).toEqual([...GROWTH_PATH_AI_PATCH_ALLOWED_FIELDS].sort());
  });

  test("documents input, output, patch, permissions, validation, and redaction", () => {
    const source = readFileSync("docs/GrowthPathAIContract.md", "utf8");
    for (const heading of ["## 3. Input Contract", "## 4. Output Contract", "## 5. Patch Contract", "## 6. Permission Boundary", "## 7. Validation Order", "## 8. Audit and Redaction"]) expect(source).toContain(heading);
    expect(source).toContain("PlanningCoordinator");
    expect(source).toContain("候选不是真相");
  });
});
