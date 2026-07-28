import { validatePlanningAICandidate } from "../planning-contract";
import type { GrowthPathAIRequest, GrowthPathAIResponse, GrowthPathAIValidationResult } from "./types";
import { validateGrowthPathAISchema } from "./validate-schema";

export function validateGrowthPathAIResponse(response: unknown): GrowthPathAIValidationResult {
  try {
    const schemaResult = validateGrowthPathAISchema("response", response);
    if (!schemaResult.ok) return schemaResult;
    const errors = validatePlanningAICandidate((response as GrowthPathAIResponse).candidate).issues.map(({ message }) => message);
    return { ok: errors.length === 0, errors: unique(errors) };
  } catch {
    return failedClosed();
  }
}

export function validateGrowthPathAIResponseAgainstRequest(response: unknown, request: unknown): GrowthPathAIValidationResult {
  try {
    const responseResult = validateGrowthPathAIResponse(response);
    const requestResult = validateGrowthPathAISchema("request", request);
    const errors = [...responseResult.errors, ...requestResult.errors];
    if (!responseResult.ok || !requestResult.ok || !isResponse(response) || !isRequest(request)) return { ok: false, errors: unique(errors) };
    if (response.requestId !== request.requestId) errors.push("response requestId does not match the active request");
    if (response.generationId !== request.generationId) errors.push("response generationId does not match the active request");
    if (response.requestFingerprint !== request.requestFingerprint) errors.push("response requestFingerprint does not match the active request");
    if (response.audit.knowledgeVersion !== request.knowledgeVersion) errors.push("response knowledgeVersion does not match the active request");
    if (response.audit.promptVersion !== request.promptVersion) errors.push("response promptVersion does not match the active request");
    if (response.audit.outputSchemaVersion !== request.outputSchemaVersion) errors.push("response outputSchemaVersion does not match the active request");
    if (response.candidate.originalText !== request.input.goalText) errors.push("candidate originalText must equal request input.goalText");
    return { ok: errors.length === 0, errors: unique(errors) };
  } catch {
    return failedClosed();
  }
}

function isRecord(value: unknown): value is Record<string, unknown> { return typeof value === "object" && value !== null && !Array.isArray(value); }
function isResponse(value: unknown): value is GrowthPathAIResponse { return isRecord(value) && isRecord(value.candidate) && isRecord(value.audit); }
function isRequest(value: unknown): value is GrowthPathAIRequest { return isRecord(value) && isRecord(value.input); }
function unique(values: readonly string[]): string[] { return [...new Set(values)]; }
function failedClosed(): GrowthPathAIValidationResult { return { ok: false, errors: ["validation failed closed"] }; }
