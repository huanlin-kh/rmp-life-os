import {
  asGrowthPathAIPatch,
  freezeCanonicalSnapshot,
  validateGrowthPathAIPatch,
  validateGrowthPathAIRequest,
  validateGrowthPathAIResponse,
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

    const requestValidation = validateGrowthPathAIRequest(requestSnapshot);
    if (!requestValidation.ok) return failure(requestValidation.errors);

    const responseValidation = validateGrowthPathAIResponse(responseSnapshot);
    if (!responseValidation.ok) return failure(responseValidation.errors);

    const correlation = validateGrowthPathAIResponseAgainstRequest(responseSnapshot, requestSnapshot);
    if (!correlation.ok) return failure(correlation.errors);

    const response = responseSnapshot as GrowthPathAIResponse;
    const patchValue = {
      candidate: response.candidate,
      generationId: response.generationId,
      requestFingerprint: response.requestFingerprint,
    } satisfies GrowthPathAIPatch;
    const patchValidation = validateGrowthPathAIPatch(patchValue);
    if (!patchValidation.ok) return failure(patchValidation.errors);

    const patch = asGrowthPathAIPatch(patchValue);
    return patch === undefined ? failure(["patch validation failed closed"]) : { ok: true, patch };
  } catch {
    return failure(["engine validation failed closed"]);
  }
}

function failure(errors: readonly string[]): GrowthPathAIEngineResult {
  return { ok: false, errors: errors.length > 0 ? errors : ["engine validation failed closed"] };
}
