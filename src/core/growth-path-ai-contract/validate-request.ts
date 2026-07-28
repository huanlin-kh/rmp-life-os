import type { GrowthPathAIRequest, GrowthPathAIValidationResult } from "./types";
import { validateGrowthPathAISchema } from "./validate-schema";

export function validateGrowthPathAIRequest(request: unknown): GrowthPathAIValidationResult { return validateGrowthPathAISchema("request", request); }
export function asGrowthPathAIRequest(value: unknown): GrowthPathAIRequest | undefined { return validateGrowthPathAIRequest(value).ok ? value as GrowthPathAIRequest : undefined; }
