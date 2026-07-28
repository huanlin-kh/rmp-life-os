import { validatePlanningAICandidate } from "../planning-contract";
import type { GrowthPathAIRequest, GrowthPathAIResponse, GrowthPathAIValidationResult } from "./types";
import { validateGrowthPathAISchemaSnapshot } from "./validate-schema";

export function validateGrowthPathAIResponse(response: unknown): GrowthPathAIValidationResult {
  try {
    const validated = validateGrowthPathAISchemaSnapshot("response", response);
    if (!validated.result.ok || !validated.snapshot) return validated.result;
    const safeResponse = validated.snapshot as GrowthPathAIResponse;
    if (!safeResponse.audit.validationResult.ok) return { ok: false, errors: ["response audit validationResult must be successful"] };
    const errors = validatePlanningAICandidate(safeResponse.candidate).issues.map(({ message }) => message);
    return validationResult(unique(errors));
  } catch {
    return failedClosed();
  }
}

export function validateGrowthPathAIResponseAgainstRequest(response: unknown, request: unknown): GrowthPathAIValidationResult {
  try {
    const responseValidated = validateGrowthPathAISchemaSnapshot("response", response);
    const requestValidated = validateGrowthPathAISchemaSnapshot("request", request);
    const errors = [...responseValidated.result.errors, ...requestValidated.result.errors];
    if (!responseValidated.result.ok || !requestValidated.result.ok || !responseValidated.snapshot || !requestValidated.snapshot) return failure(unique(errors));
    const safeResponse = responseValidated.snapshot as GrowthPathAIResponse;
    const safeRequest = requestValidated.snapshot as GrowthPathAIRequest;
    if (!safeResponse.audit.validationResult.ok) return { ok: false, errors: ["response audit validationResult must be successful"] };
    errors.push(...validatePlanningAICandidate(safeResponse.candidate).issues.map(({ message }) => message));
    if (errors.length > 0) return failure(unique(errors));
    if (safeResponse.requestId !== safeRequest.requestId) errors.push("response requestId does not match the active request");
    if (safeResponse.generationId !== safeRequest.generationId) errors.push("response generationId does not match the active request");
    if (safeResponse.requestFingerprint !== safeRequest.requestFingerprint) errors.push("response requestFingerprint does not match the active request");
    if (safeResponse.audit.knowledgeVersion !== safeRequest.knowledgeVersion) errors.push("response knowledgeVersion does not match the active request");
    if (safeResponse.audit.promptVersion !== safeRequest.promptVersion) errors.push("response promptVersion does not match the active request");
    if (safeResponse.audit.outputSchemaVersion !== safeRequest.outputSchemaVersion) errors.push("response outputSchemaVersion does not match the active request");
    if (safeResponse.candidate.originalText !== safeRequest.input.goalText) errors.push("candidate originalText must equal request input.goalText");
    return validationResult(unique(errors));
  } catch {
    return failedClosed();
  }
}

function unique(values: readonly string[]): string[] { return [...new Set(values)]; }
function failedClosed(): GrowthPathAIValidationResult { return failure(["validation failed closed"]); }
function validationResult(errors: readonly string[]): GrowthPathAIValidationResult { return errors.length === 0 ? { ok: true, errors: [] } : failure(errors); }
function failure(errors: readonly string[]): GrowthPathAIValidationResult { return { ok: false, errors: errors.length > 0 ? [errors[0], ...errors.slice(1)] : ["validation failed closed"] }; }
