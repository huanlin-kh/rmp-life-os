import { execFileSync } from "node:child_process";
import { existsSync, readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

const baseline = "38e660f7";
const reviewedTypeCoherenceException = [
  "src/core/conversation-state/requirements.ts",
  "src/core/conversation-state/state.ts",
  "src/core/conversation-state/transitions.test.ts",
  "src/core/conversation-state/transitions.ts",
];
const planningRoots = [
  "src/core/planning-knowledge-library",
  "src/core/planning-contract",
  "src/core/planning-state-machine",
  "mylifeos/mylifeos/Models/Planning",
];
const frozenRoots = [
  "src/core/conversation-state", "src/core/engine-contract", "src/core/intent-engine",
  "src/core/result-retrieval-engine", "src/core/result-confirm-engine",
  "src/core/stage-library", "src/core/stage-contract", "src/core/stage-retrieval-engine",
  "src/core/position-knowledge-library", "src/core/position-contract", "src/core/position-evaluation-engine",
  "src/core/blueprint-knowledge-library", "src/core/blueprint-contract", "src/core/blueprint-retrieval-engine",
  "src/core/action-knowledge-library", "src/core/action-contract", "src/core/action-retrieval-engine", "src/core/action-loop",
];

describe("Planning Phase 1 architecture boundary", () => {
  test("derives Contract and state transitions from the Knowledge Library", () => {
    expect(readFileSync("src/core/planning-contract/types.ts", "utf8")).toContain("../planning-knowledge-library");
    const machine = readFileSync("src/core/planning-state-machine/planning-state-machine.ts", "utf8");
    expect(machine).toContain("../planning-contract");
    expect(machine).toContain("../planning-knowledge-library");
    expect(machine).not.toMatch(/stage-retrieval-engine|position-evaluation-engine|blueprint-retrieval-engine|action-retrieval-engine/i);
  });

  test("keeps adapters, storage, providers, UI, and the Coordinator outside Phase 1", () => {
    const source = sourceFiles(planningRoots).map((path) => readFileSync(path, "utf8")).join("\n");
    expect(source).not.toMatch(/\bfetch\s*\(|OpenAI|Anthropic|Gemini|URLSession/);
    expect(source).not.toMatch(/import\s+SwiftData|UserDefaults|ExpeditionBlueprintStore/);
    expect(source).not.toMatch(/repository\.(save|write|insert|update)|PlanningCoordinator/i);
    expect(source).not.toMatch(/import\s+SwiftUI/);
  });

  test("allows only the closed P0 type-coherence exception in frozen M1-M6 source", () => {
    const changed = execFileSync("git", ["diff", "--name-only", baseline, "--", ...frozenRoots], { encoding: "utf8" }).trim();
    expect(changed.split("\n").filter(Boolean)).toEqual(reviewedTypeCoherenceException);
    const exception = readFileSync("docs/Exceptions/CBP-BASELINE-EX1-Type-Coherence.md", "utf8");
    expect(exception).toContain("**Status:** CLOSED — PASS");
    for (const path of reviewedTypeCoherenceException) expect(exception).toContain(`\`${path}\``);
  });

  test("keeps diagnostics out of public DTOs and direct checkmarks out of commands", () => {
    const viewSchema = readFileSync("src/core/planning-contract/schemas/planning-view-state.schema.json", "utf8");
    expect(viewSchema).toContain("rawResponse");
    expect(viewSchema).toContain('"not"');
    const commandTypes = readFileSync("src/core/planning-contract/types.ts", "utf8");
    expect(commandTypes).not.toMatch(/PlanningCommandEnvelope<"complete_(goal|stage|quest|milestone|step)"/);
    expect(commandTypes).toContain('"record_verified_completion"');
  });

  test("documents every MDS review decision and deferred boundary", () => {
    expect(existsSync("docs/PlanningPhase1ArchitectureReview.md")).toBe(true);
    const review = readFileSync("docs/PlanningPhase1ArchitectureReview.md", "utf8");
    for (const evidence of [
      "Knowledge Library", "Contract", "Engine", "Unit Test", "Integration Test",
      "Architecture Review", "Baseline exception", "Frozen M1-M6", "Coordinator",
      "persistence", "UI", "AI",
    ]) expect(review).toContain(evidence);
    expect(review).not.toMatch(/\bFAIL\b/);
  });
});

function sourceFiles(roots: string[]): string[] {
  return roots.flatMap(walk).filter((path) => /\.(ts|swift)$/.test(path) && !path.endsWith(".test.ts"));
}

function walk(path: string): string[] {
  if (!existsSync(path)) return [];
  if (!statSync(path).isDirectory()) return [path];
  return readdirSync(path).flatMap((entry) => walk(join(path, entry)));
}
