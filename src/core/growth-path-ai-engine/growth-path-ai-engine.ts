import {
  asGrowthPathAIPatch,
  freezeCanonicalSnapshot,
  validateGrowthPathAIPatch,
  validateGrowthPathAIResponseAgainstRequest,
  validateGrowthPathAISchemaSnapshot,
  type GrowthPathAIPatch,
  type GrowthPathAIResponse,
} from "../growth-path-ai-contract";

export type GrowthPathAIEngineResult =
  | { readonly ok: true; readonly patch: GrowthPathAIPatch }
  | { readonly ok: false; readonly errors: readonly string[] };

export function runGrowthPathAIEngine(
  requestValue: unknown,
  responseValue: unknown,
): GrowthPathAIEngineResult {
  try {
    const requestSnapshotResult = validateGrowthPathAISchemaSnapshot("request", requestValue);
    if (!requestSnapshotResult.result.ok || requestSnapshotResult.snapshot === undefined) {
      return failure(requestSnapshotResult.result.errors);
    }
    const responseSnapshotResult = validateGrowthPathAISchemaSnapshot("response", responseValue);
    if (!responseSnapshotResult.result.ok || responseSnapshotResult.snapshot === undefined) {
      return failure(responseSnapshotResult.result.errors);
    }
    const requestSnapshot = freezeCanonicalSnapshot(structuredClone(requestSnapshotResult.snapshot));
    const responseSnapshot = freezeCanonicalSnapshot(structuredClone(responseSnapshotResult.snapshot));

    const correlation = validateGrowthPathAIResponseAgainstRequest(responseSnapshot, requestSnapshot);
    if (!correlation.ok) return failure(correlation.errors);

    const response = responseSnapshot as GrowthPathAIResponse;
    const patchValue = {
      candidate: response.candidate,
      generationId: response.generationId,
      requestFingerprint: response.requestFingerprint,
    } satisfies GrowthPathAIPatch;
    const patch = asGrowthPathAIPatch(patchValue);
    if (patch !== undefined) return { ok: true, patch };

    return failure(validateGrowthPathAIPatch(patchValue).errors);
  } catch {
    return failure(["engine validation failed closed"]);
  }
}

function failure(errors: readonly string[]): GrowthPathAIEngineResult {
  return { ok: false, errors: errors.length > 0 ? errors : ["engine validation failed closed"] };
}
