import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();

function source(path: string): string {
  return readFileSync(join(root, path), "utf8");
}

describe("Growth Path AI architecture acceptance", () => {
  test("keeps declarative knowledge as the authority for responsibility and boundaries", () => {
    const library = source("src/core/growth-path-ai-knowledge-library/library.ts");
    const engine = source("src/core/growth-path-ai-engine/growth-path-ai-engine.ts");

    expect(engine).toContain('from "../growth-path-ai-contract"');
    expect(engine).toContain('validateGrowthPathAISchemaSnapshot("request", requestValue)');
    expect(library).toContain('responsibility: "goal_analysis"');
    for (const prohibition of [
      "positioning_generation",
      "quest_generation",
      "milestone_generation",
      "step_generation",
      "dynamic_replanning",
      "direct_aggregate_write",
    ]) expect(library).toContain(`"${prohibition}"`);
  });

  test("keeps the Engine pure and fail-closed before producing a minimal patch", () => {
    const engine = source("src/core/growth-path-ai-engine/growth-path-ai-engine.ts");

    expect(engine).toContain('validateGrowthPathAISchemaSnapshot("request", requestValue)');
    expect(engine).toContain('validateGrowthPathAISchemaSnapshot("response", responseValue)');
    expect(engine).toContain("validateGrowthPathAIResponseAgainstRequest(responseSnapshot, requestSnapshot)");
    expect(engine).toContain("validateGrowthPathAIPatch(patchValue)");
    expect(engine).not.toMatch(/fetch\s*\(|URLSession|FileManager|Repository|\.save\s*\(|writeFile|EventBus|publish\s*\(/);
  });

  test("binds every accepted response to active identity, versions, and input evidence", () => {
    const validator = source("src/core/growth-path-ai-contract/validate-response.ts");

    for (const binding of [
      "requestId",
      "generationId",
      "requestFingerprint",
    ]) expect(validator).toContain(`safeResponse.${binding}`);
    for (const binding of ["knowledgeVersion", "promptVersion", "outputSchemaVersion"]) {
      expect(validator).toContain(`safeResponse.audit.${binding}`);
    }
    expect(validator).toContain("safeResponse.candidate.originalText !== safeRequest.input.goalText");
  });

  test("prevents candidate output from acquiring Command, state, Event, or route authority", () => {
    const permissions = source("src/core/growth-path-ai-contract/permissions.ts");
    const patchSchema = source("src/core/growth-path-ai-contract/schemas/growth-path-ai-patch.schema.json");

    expect(permissions).toContain('"candidate"');
    expect(permissions).toContain('"generationId"');
    expect(permissions).toContain('"requestFingerprint"');
    for (const forbidden of ["aggregateVersion", "events", "history", "route", "status"]) {
      expect(permissions).toContain(`"${forbidden}"`);
      expect(patchSchema).not.toContain(`"${forbidden}"`);
    }
    expect(patchSchema).toContain('"additionalProperties": false');
  });

  test("preserves the frozen Planning lifecycle and atomic internal audit cutover", () => {
    const integration = source("tests/kernel/growth-path-ai.integration.test.ts");
    const cutover = source("tests/kernel/growth-path-ai-cutover-architecture.acceptance.test.ts");

    expect(integration).toContain('command("accept_goal_analysis_candidate"');
    expect(integration).toContain("transitionPlanningAggregate(aggregate, planningCommand)");
    expect(integration).toContain("stale output cannot produce a Command or change canonical state");
    expect(cutover).toContain("keeps PlanningCoordinator as the only production composition entry");
    expect(cutover).toContain("commits roadmap and audit in one reducer transition");
    expect(cutover).toContain("keeps raw provider diagnostics out of public Planning ViewState");
  });

  test("records a passing review with the long-term boundaries and verification evidence", () => {
    const reviewPath = "docs/GrowthPathAIArchitectureReview.md";
    expect(existsSync(join(root, reviewPath))).toBe(true);
    const review = source(reviewPath);

    for (const evidence of [
      "Status: PASSED",
      "PlanningCoordinator",
      "goal_analysis",
      "JSON Schema",
      "request fingerprint",
      "atomic",
      "public ViewState",
      "Personal Evolution Runtime",
      "Human Governance",
      "Second Self",
      "2170",
      "BUILD SUCCEEDED",
    ]) expect(review).toContain(evidence);
    expect(review).not.toMatch(/^Status:\s*FAILED\s*$/im);
  });
});
