import type { GrowthPathAIRequest, GrowthPathAIValidationResult } from "./types";
import { freezeCanonicalSnapshot, validateGrowthPathAISchemaSnapshot } from "./validate-schema";

export function validateGrowthPathAIRequest(request: unknown): GrowthPathAIValidationResult {
  try {
    return validateGrowthPathAISchemaSnapshot("request", request).result;
  } catch {
    return { ok: false, errors: ["validation failed closed"] };
  }
}
export function asGrowthPathAIRequest(value: unknown): GrowthPathAIRequest | undefined {
  const validated = validateGrowthPathAISchemaSnapshot("request", value);
  return validated.result.ok && validated.snapshot ? freezeCanonicalSnapshot(validated.snapshot) as GrowthPathAIRequest : undefined;
}
