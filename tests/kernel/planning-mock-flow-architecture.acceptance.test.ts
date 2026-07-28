// @vitest-environment node

import { execFileSync } from "node:child_process";
import { existsSync, readFileSync, readdirSync, statSync } from "node:fs";
import { basename, join } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, test } from "vitest";

const repoRoot = fileURLToPath(new URL("../../", import.meta.url));
const tsLibraryRoot = join(repoRoot, "src/core/planning-mock-flow-knowledge-library");
const tsContractRoot = join(repoRoot, "src/core/planning-mock-flow-contract");
const tsEngineRoot = join(repoRoot, "src/core/planning-mock-flow-engine");
const swiftRoot = join(repoRoot, "mylifeos/mylifeos/Models/PlanningMockFlow");
const viewsRoot = join(repoRoot, "mylifeos/mylifeos/Views/PlanningMockFlow");
const resourcesRoot = join(repoRoot, "mylifeos/mylifeos/Resources/PlanningMockFlow");
const reviewPath = join(repoRoot, "docs/PlanningMockFlowArchitectureReview.md");

const cbpBaseline = "94345134";
const cbpFrozenPaths = [
  "docs/PlanningSystemKnowledgeLibrary.md",
  "docs/PlanningSystemContract.md",
  "docs/PlanningPhase1ArchitectureReview.md",
  "docs/PlanningPersistenceKnowledgeLibrary.md",
  "docs/PlanningPersistenceContract.md",
  "docs/PlanningPersistenceArchitectureReview.md",
  "src/core/planning-knowledge-library",
  "src/core/planning-contract",
  "src/core/planning-state-machine",
  "src/core/planning-persistence-knowledge-library",
  "src/core/planning-persistence-contract",
  "mylifeos/mylifeos/Models/Planning",
  "mylifeos/mylifeos/Models/PlanningPersistence",
];
const coreBaseline = "38e660f7";
const reviewedTypeCoherenceException = [
  "src/core/conversation-state/requirements.ts",
  "src/core/conversation-state/state.ts",
  "src/core/conversation-state/transitions.test.ts",
  "src/core/conversation-state/transitions.ts",
];
const frozenCorePaths = [
  "src/core/conversation-state", "src/core/engine-contract", "src/core/intent-engine",
  "src/core/result-retrieval-engine", "src/core/result-confirm-engine", "src/core/verification-engine",
  "src/core/stage-library", "src/core/stage-contract", "src/core/stage-retrieval-engine",
  "src/core/position-knowledge-library", "src/core/position-contract", "src/core/position-evaluation-engine",
  "src/core/blueprint-knowledge-library", "src/core/blueprint-contract", "src/core/blueprint-retrieval-engine",
  "src/core/action-knowledge-library", "src/core/action-contract", "src/core/action-retrieval-engine",
  "src/core/action-loop",
];

describe("Planning Mock Flow architecture boundary", () => {
  test("routes and generation responsibilities come from the Knowledge Library", () => {
    const engine = readFileSync(join(tsEngineRoot, "planning-mock-flow-engine.ts"), "utf8");
    const library = readFileSync(join(tsLibraryRoot, "library.ts"), "utf8");

    expect(engine).toContain('from "../planning-mock-flow-knowledge-library"');
    expect(engine).toContain("flowRule(");
    expect(engine).toContain("deriveResumeRoute(");
    expect(library).toContain("PLANNING_MOCK_FLOW_KNOWLEDGE");
    expect(library).toContain("generation:");
  });

  test("keeps the TypeScript and Swift Engines pure", () => {
    const engines = [
      readFileSync(join(tsEngineRoot, "planning-mock-flow-engine.ts"), "utf8"),
      readFileSync(join(swiftRoot, "PlanningMockFlowEngine.swift"), "utf8"),
    ].join("\n");

    expect(engines).not.toMatch(/FileManager|PlanningFileRepository|UserDefaults|SwiftData|URLSession|\bfetch\s*\(|OpenAI|Anthropic|Gemini/);
    expect(engines).not.toMatch(/\.save\s*\(|Data\(contentsOf:|write\s*\(/);
  });

  test("allows only PlanningCoordinator to compose the concrete adapter and Repository", () => {
    const offenders = swiftFiles(swiftRoot)
      .filter((path) => !["PlanningCoordinator.swift", "PlanningMockAdapter.swift"].includes(basename(path)))
      .filter((path) => /PlanningMockAdapter|PlanningFileRepository/.test(readFileSync(path, "utf8")))
      .map((path) => basename(path));
    const coordinator = readFileSync(join(swiftRoot, "PlanningCoordinator.swift"), "utf8");

    expect(offenders).toEqual([]);
    expect(coordinator).toContain("PlanningMockAdapter(scenario:");
    expect(coordinator).toContain("PlanningPersistenceProductionComposition.makeRepository()");
    expect(coordinator).not.toContain("PlanningFileRepository()");
  });

  test("keeps Views away from persistence, providers, AI services, and direct state mutation", () => {
    const views = swiftFiles(viewsRoot).map((path) => readFileSync(path, "utf8")).join("\n");

    expect(views).toContain("coordinator.send(");
    expect(views).not.toMatch(/PlanningFileRepository|FileManager|UserDefaults|SwiftData|URLSession/);
    expect(views).not.toMatch(/OpenAI|Anthropic|Gemini|PathStagePlanningAIService|StartingPointAIService|TerritoryPlanning\w*AIService/);
    expect(views).not.toMatch(/\.status\s*=|aggregateVersion\s*=/);
  });

  test("keeps scenario-specific business copy in fixtures", () => {
    const productSource = [
      ...sourceFiles(tsLibraryRoot), ...sourceFiles(tsContractRoot), ...sourceFiles(tsEngineRoot),
      ...swiftFiles(swiftRoot), ...swiftFiles(viewsRoot),
    ].map((path) => readFileSync(path, "utf8")).join("\n");
    const fixtures = files(resourcesRoot).map((path) => readFileSync(path, "utf8")).join("\n");

    for (const phrase of ["上架 RMP Life OS", "核心流程已经跑通", "收集20条跨领域失败案例"]) {
      expect(productSource).not.toContain(phrase);
      expect(fixtures).toContain(phrase);
    }
  });

  test("proves progressive generation and exactly one current Quest", () => {
    const validator = readFileSync(join(tsContractRoot, "validate-scenario.ts"), "utf8");
    const engine = readFileSync(join(tsEngineRoot, "planning-mock-flow-engine.ts"), "utf8");

    expect(validator).toContain("CURRENT_QUEST_COUNT");
    expect(validator).toContain("generation must follow goal analysis, positioning, current Quest, Milestones, then Steps");
    expect(engine).toContain('case "milestones"');
    expect(engine).toContain('type: "request_milestones"');
    expect(engine).toContain('case "steps"');
    expect(engine).toContain('type: "request_steps"');
    expect(engine).toContain('return reject(state, "CURRENT_QUEST_EXISTS")');
  });

  test("redacts provider diagnostics from public presentation DTOs", () => {
    const types = readFileSync(join(tsContractRoot, "types.ts"), "utf8");
    const presentationSlice = types.slice(
      types.indexOf("export interface GoalInputPresentation"),
      types.indexOf("export interface PlanningMockGoalAnalysisCandidate"),
    );
    const validator = readFileSync(join(tsContractRoot, "validate-view-state.ts"), "utf8");

    expect(presentationSlice).not.toMatch(/rawResponse|rawResult|model|provider|providerRequestId|promptVersion/);
    expect(validator).toContain('"rawResponse"');
    expect(validator).toContain("PUBLIC_DIAGNOSTIC");
  });

  test("delegates Starter Guide and synchronizes all Swift files into the app target", () => {
    const starter = readFileSync(join(repoRoot, "mylifeos/mylifeos/Views/StarterGuidePage.swift"), "utf8");
    const project = readFileSync(join(repoRoot, "mylifeos/mylifeos.xcodeproj/project.pbxproj"), "utf8");

    expect(starter.slice(0, starter.indexOf("struct LegacyStarterGuidePage"))).toContain("PlanningMockFlowContainer(");
    expect(project).toContain("PBXFileSystemSynchronizedRootGroup");
    expect(project).toMatch(/path = mylifeos;/);
    expect(swiftFiles(swiftRoot).length).toBeGreaterThan(0);
    expect(swiftFiles(viewsRoot).length).toBe(11);
    expect(project).not.toMatch(/membershipExceptions = \([\s\S]*?PlanningMockFlow/);
  });

  test("does not modify Frozen CBP1/CBP2 and allows only the closed P0 core exception", () => {
    expect(changedSince(cbpBaseline, cbpFrozenPaths)).toEqual([]);
    expect(changedSince(coreBaseline, frozenCorePaths)).toEqual(reviewedTypeCoherenceException);
    const exception = readFileSync(join(repoRoot, "docs/Exceptions/CBP-BASELINE-EX1-Type-Coherence.md"), "utf8");
    expect(exception).toContain("**Status:** CLOSED — PASS");
    for (const path of reviewedTypeCoherenceException) expect(exception).toContain(`\`${path}\``);
  });

  test("records every MDS architecture decision and deferred boundary", () => {
    expect(existsSync(reviewPath)).toBe(true);
    const review = readFileSync(reviewPath, "utf8");
    for (const evidence of [
      "Knowledge Library", "PlanningCoordinator", "transition parity", "progressive generation",
      "history", "request fingerprint", "no-network", "Mock Today", "LegacyStarterGuidePage",
      "CBP4", "manual", "Xcode 26.3 / Build version 17C529",
    ]) expect(review).toContain(evidence);
    expect(review).not.toMatch(/\bFAIL\b/);
  });
});

function changedSince(baseline: string, paths: string[]): string[] {
  const output = execFileSync("git", ["diff", "--name-only", baseline, "--", ...paths], {
    cwd: repoRoot,
    encoding: "utf8",
  }).trim();
  return output ? output.split("\n") : [];
}

function sourceFiles(root: string): string[] {
  return files(root).filter((path) => /\.(ts|swift)$/.test(path) && !path.endsWith(".test.ts"));
}

function swiftFiles(root: string): string[] {
  return files(root).filter((path) => path.endsWith(".swift"));
}

function files(path: string): string[] {
  if (!existsSync(path)) return [];
  if (!statSync(path).isDirectory()) return [path];
  return readdirSync(path).flatMap((entry) => files(join(path, entry)));
}
