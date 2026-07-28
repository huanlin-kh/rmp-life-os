import type { GrowthPathAIRequest, GrowthPathAIValidationResult } from "./types";
import { validateGrowthPathAISchema } from "./validate-schema";

export function validateGrowthPathAIRequest(request: unknown): GrowthPathAIValidationResult {
  try {
    return validateGrowthPathAISchema("request", request);
  } catch {
    return { ok: false, errors: ["validation failed closed"] };
  }
}
export function asGrowthPathAIRequest(value: unknown): GrowthPathAIRequest | undefined { return validateGrowthPathAIRequest(value).ok ? value as GrowthPathAIRequest : undefined; }
