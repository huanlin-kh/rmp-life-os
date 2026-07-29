import { GROWTH_PATH_AI_CUTOVER_MAX_CANONICAL_SNAPSHOT_DEPTH, validateGrowthPathAICutoverCommit, type GrowthPathAICutoverCommitEnvelope, type GrowthPathAICutoverExpectedContext } from "../growth-path-ai-cutover-contract";
import {
  freezeCanonicalSnapshot,
  validateGrowthPathAISchemaSnapshot,
  type GrowthPathAIRequest,
  type GrowthPathAIResponse,
} from "../growth-path-ai-contract";
import { runGrowthPathAIEngine } from "../growth-path-ai-engine";

export type GrowthPathAICutoverEngineResult =
  | { readonly ok: true; readonly envelope: GrowthPathAICutoverCommitEnvelope }
  | { readonly ok: false; readonly reason: "growth_path_generation_rejected" | "cutover_contract_rejected"; readonly issues: readonly string[] };

export function runGrowthPathAICutoverEngine(request: GrowthPathAIRequest, response: GrowthPathAIResponse, expected: GrowthPathAICutoverExpectedContext): GrowthPathAICutoverEngineResult {
  try {
    if (!withinCutoverSnapshotBudget(request) || !withinCutoverSnapshotBudget(response)) {
      return { ok: false, reason: "growth_path_generation_rejected", issues: ["schema validation failed closed"] };
    }
    const requestValidation = validateGrowthPathAISchemaSnapshot("request", request);
    const responseValidation = validateGrowthPathAISchemaSnapshot("response", response);
    if (!requestValidation.result.ok || requestValidation.snapshot === undefined) {
      return { ok: false, reason: "growth_path_generation_rejected", issues: requestValidation.result.errors };
    }
    if (!responseValidation.result.ok || responseValidation.snapshot === undefined) {
      return { ok: false, reason: "growth_path_generation_rejected", issues: responseValidation.result.errors };
    }
    const safeRequest = freezeCanonicalSnapshot(structuredClone(requestValidation.snapshot)) as GrowthPathAIRequest;
    const safeResponse = freezeCanonicalSnapshot(structuredClone(responseValidation.snapshot)) as GrowthPathAIResponse;
    const generation = runGrowthPathAIEngine(safeRequest, safeResponse);
    if (!generation.ok) return { ok: false, reason: "growth_path_generation_rejected", issues: generation.errors };
    const envelope: GrowthPathAICutoverCommitEnvelope = {
      schemaVersion: "1.0.0", responsibility: "goal_analysis", goalId: safeRequest.aggregateId,
      expectedAggregateVersion: safeRequest.expectedAggregateVersion, generationId: generation.patch.generationId,
      requestFingerprint: generation.patch.requestFingerprint, candidate: structuredClone(generation.patch.candidate), audit: safeResponse.audit,
    };
    const validation = validateGrowthPathAICutoverCommit(envelope, expected);
    if (!validation.ok) return { ok: false, reason: "cutover_contract_rejected", issues: validation.issues.map(({ code, path, message }) => `${code} ${path}: ${message}`) };
    return { ok: true, envelope };
  } catch {
    return { ok: false, reason: "growth_path_generation_rejected", issues: ["cutover engine validation failed closed"] };
  }
}

function withinCutoverSnapshotBudget(value: unknown): boolean {
  try {
    assertWithinCutoverSnapshotBudget(value);
    return true;
  } catch {
    return false;
  }
}

function assertWithinCutoverSnapshotBudget(
  value: unknown,
  ancestors = new WeakSet<object>(),
  depth = 0,
): void {
  if (depth > GROWTH_PATH_AI_CUTOVER_MAX_CANONICAL_SNAPSHOT_DEPTH) throw new TypeError("cutover snapshot depth exceeded");
  if (value === null || typeof value !== "object") return;
  if (ancestors.has(value)) throw new TypeError("cyclic cutover snapshot");
  ancestors.add(value);
  try {
    for (const key of Reflect.ownKeys(value)) {
      const descriptor = Object.getOwnPropertyDescriptor(value, key);
      if (descriptor && "value" in descriptor) {
        assertWithinCutoverSnapshotBudget(descriptor.value, ancestors, depth + 1);
      }
    }
  } finally {
    ancestors.delete(value);
  }
}
