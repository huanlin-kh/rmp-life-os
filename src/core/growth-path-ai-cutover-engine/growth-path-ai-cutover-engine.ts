import { validateGrowthPathAICutoverCommit, type GrowthPathAICutoverCommitEnvelope, type GrowthPathAICutoverExpectedContext } from "../growth-path-ai-cutover-contract";
import type { GrowthPathAIRequest, GrowthPathAIResponse } from "../growth-path-ai-contract";
import { runGrowthPathAIEngine } from "../growth-path-ai-engine";

export type GrowthPathAICutoverEngineResult =
  | { readonly ok: true; readonly envelope: GrowthPathAICutoverCommitEnvelope }
  | { readonly ok: false; readonly reason: "growth_path_generation_rejected" | "cutover_contract_rejected"; readonly issues: readonly string[] };

export function runGrowthPathAICutoverEngine(request: GrowthPathAIRequest, response: GrowthPathAIResponse, expected: GrowthPathAICutoverExpectedContext): GrowthPathAICutoverEngineResult {
  const generation = runGrowthPathAIEngine(request, response);
  if (!generation.ok) return { ok: false, reason: "growth_path_generation_rejected", issues: generation.errors };
  const envelope: GrowthPathAICutoverCommitEnvelope = {
    schemaVersion: "1.0.0", responsibility: "goal_analysis", goalId: request.aggregateId,
    expectedAggregateVersion: request.expectedAggregateVersion, generationId: generation.patch.generationId,
    requestFingerprint: generation.patch.requestFingerprint, candidate: structuredClone(generation.patch.candidate), audit: response.audit,
  };
  const validation = validateGrowthPathAICutoverCommit(envelope, expected);
  if (!validation.ok) return { ok: false, reason: "cutover_contract_rejected", issues: validation.issues.map(({ code, path, message }) => `${code} ${path}: ${message}`) };
  return { ok: true, envelope };
}
