import { mkdirSync, readFileSync, readdirSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { describe, expect, test } from "vitest";
import { validatePlanningAICandidate, type GoalAnalysisCandidate } from "../src/core/planning-contract";

import {
  checkMilestoneGate,
  collectChangedPaths,
  discoverAuthorizationBaseline,
  approvedGrowthPathAICutoverSource,
  inferCurrentMilestone,
  nextMilestone,
  parseFreezeExceptionSections,
  parseRoadmapSections,
  planningSwiftDataExceptionScope,
  planningSwiftDataExceptionRestrictions,
  renderDashboard,
  validateFreezeExceptionRestriction,
  type FreezeExceptionSection,
  type MilestoneGateResult,
} from "./check-milestone-gate";

function swiftFunctionBody(source: string, name: string, nextName: string): string {
  const start = source.indexOf(`    private static func ${name}(`);
  const end = source.indexOf(`    private static func ${nextName}(`, start + 1);
  expect(start).toBeGreaterThanOrEqual(0);
  expect(end).toBeGreaterThan(start);
  return source.slice(start, end);
}

function directSwiftObjectKeys(functionBody: string, indentation = 12): string[] {
  const keyPattern = new RegExp(`^ {${indentation}}"([^"]+)":`, "gm");
  return [...functionBody.matchAll(keyPattern)].map((match) => match[1]);
}

function validGoalAnalysisCandidate(): GoalAnalysisCandidate {
  return {
    responsibility: "goal_analysis",
    originalText: "上架应用",
    normalizedText: "在 180 天内上架应用",
    successDefinition: "应用可下载",
    domain: "product_delivery",
    pathType: "linear",
    confidence: 0.9,
    warnings: [],
    stages: [1, 2, 3].map((order) => ({
      id: `stage-${order}`, title: `阶段 ${order}`, summary: `摘要 ${order}`,
      stateBefore: `前 ${order}`, stateAfter: `后 ${order}`, goalContribution: `贡献 ${order}`,
      entryEvidence: [`进入 ${order}`], completionEvidence: [`完成 ${order}`],
      dependencyIds: order === 1 ? [] : [`stage-${order - 1}`], parallelStageIds: [], order,
    })),
    summaryPath: [1, 2, 3].map((order) => ({
      id: `summary-${order}`, title: `摘要 ${order}`, summary: `内容 ${order}`,
      sourceStageIds: [`stage-${order}`], order,
    })),
  };
}

function makeRepo(): string {
  const root = join(tmpdir(), `rmp-gate-${Date.now()}-${Math.random().toString(16).slice(2)}`);

  for (const dir of [
    "docs/Milestones",
    "docs",
    "src/core/conversation-state",
    "src/core/engine-contract",
    "src/core/kernel",
    "src/core/stage-library",
    "src/core/stage-contract",
    "src/core/stage-retrieval-engine",
    "tests/kernel",
  ]) {
    mkdirSync(join(root, dir), { recursive: true });
  }

  writeFileSync(
    join(root, "package.json"),
    JSON.stringify({
      scripts: {
        "test:m3": "node -e \"process.exit(0)\"",
      },
    }),
  );
  writeFileSync(
    join(root, "docs/RMP-Roadmap.md"),
    [
      "# RMP Roadmap",
      "## M3: Stage",
      "Status: Frozen",
      "## Fixed Milestone Gate",
      "## M7: Feedback",
      "Status: Not Started",
    ].join("\n"),
  );
  writeFileSync(join(root, "docs/RMP-Module-Development-Standard.md"), "Step 7\nFreeze\n");
  writeFileSync(join(root, "docs/Milestones/M3.md"), "Milestone: M3\nStatus: Frozen\n");
  writeFileSync(
    join(root, "src/core/conversation-state/types.ts"),
    "export type ConversationState = { version: number; history: unknown[] };\n",
  );
  writeFileSync(
    join(root, "src/core/conversation-state/transitions.ts"),
    "export function transitionStep() { return createHistoryItem(); }\nfunction createHistoryItem() {}\n",
  );
  writeFileSync(
    join(root, "src/core/kernel/pipeline.ts"),
    "const applyEnginePatch = true; const validateEngineResult = true; const turn = { stateBefore: {}, stateAfter: {} };\n",
  );
  writeFileSync(
    join(root, "src/core/engine-contract/validate-engine-result.ts"),
    "const forbidden = ['currentStep', 'version', 'history'];\n",
  );
  writeFileSync(join(root, "src/core/engine-contract/permissions.ts"), "export const ENGINE_PATCH_ALLOWED_FIELDS = {};\n");
  writeFileSync(join(root, "docs/StageLibrary.md"), "# Stage Library\n");
  writeFileSync(join(root, "docs/StageContract.md"), "# Stage Contract\n");
  writeFileSync(join(root, "src/core/stage-library/library.test.ts"), "test('stage library', () => {});\n");
  writeFileSync(join(root, "src/core/stage-library/stage-library.test.ts"), "test('stage library facade', () => {});\n");
  writeFileSync(join(root, "src/core/stage-contract/validate-stage-patch.ts"), "export function validatePatch() {}\n");
  writeFileSync(join(root, "src/core/stage-contract/stage-contract.test.ts"), "test('stage contract', () => {});\n");
  writeFileSync(
    join(root, "src/core/stage-retrieval-engine/stage-retrieval-engine.ts"),
    "export function runStageRetrievalEngine() { return { ok: true }; }\n",
  );
  writeFileSync(join(root, "src/core/stage-retrieval-engine/stage-retrieval-engine.test.ts"), "test('stage engine', () => {});\n");
  writeFileSync(join(root, "tests/kernel/stage.integration.test.ts"), "test('stage integration', () => {});\n");
  writeFileSync(join(root, "tests/kernel/architecture.acceptance.test.ts"), "describe('Kernel Architecture Review', () => {});\n");
  writeFileSync(join(root, "tests/kernel/roadmap-governance.acceptance.test.ts"), "test('roadmap governance', () => {});\n");

  return root;
}

function writeCBP2Contract(root: string, validatorSource: string): void {
  mkdirSync(join(root, "src/core/planning-persistence-contract"), { recursive: true });
  writeFileSync(join(root, "docs/PlanningPersistenceContract.md"), "# Planning Persistence Contract\n");
  writeFileSync(
    join(root, "src/core/planning-persistence-contract/validate-persistence-fixture.ts"),
    validatorSource,
  );
  writeFileSync(
    join(root, "tests/kernel/planning-persistence-contract.acceptance.test.ts"),
    "test('planning persistence contract', () => {});\n",
  );
}

function makeCompleteCutoverRepo(status: "Current" | "Frozen"): string {
  const root = makeRepo();
  symlinkSync(join(process.cwd(), "node_modules"), join(root, "node_modules"), "dir");
  for (const dir of [
    "src/core/growth-path-ai-cutover-knowledge-library",
    "src/core/growth-path-ai-cutover-contract",
    "src/core/growth-path-ai-cutover-engine",
  ]) {
    mkdirSync(join(root, dir), { recursive: true });
  }
  const passingTest = 'import { test } from "vitest"; test("fixture", () => {});\n';
  for (const path of [
    "src/core/growth-path-ai-cutover-knowledge-library/growth-path-ai-cutover-knowledge-library.test.ts",
    "src/core/growth-path-ai-cutover-contract/growth-path-ai-cutover-contract.test.ts",
    "src/core/growth-path-ai-cutover-engine/growth-path-ai-cutover-engine.test.ts",
    "tests/kernel/growth-path-ai-cutover-contract.acceptance.test.ts",
    "tests/kernel/growth-path-ai-cutover.integration.test.ts",
    "tests/kernel/growth-path-ai-cutover-architecture.acceptance.test.ts",
  ]) {
    writeFileSync(join(root, path), passingTest);
  }
  writeFileSync(join(root, "docs/GrowthPathAICutoverKnowledgeLibrary.md"), "# Library\n");
  writeFileSync(join(root, "docs/GrowthPathAICutoverContract.md"), "# Contract\n");
  writeFileSync(join(root, "docs/GrowthPathAICutoverArchitectureReview.md"), "# Review\n");
  writeFileSync(join(root, "docs/Milestones/CBP4-CUTOVER-EX1.md"), "Status: Frozen\n");
  writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap(status));
  return root;
}

function makeFrozenCutoverHistoryRepo(parentFrozen: boolean): string {
  const root = makeCompleteCutoverRepo("Current");
  const currentRoadmap = growthPathAICutoverRoadmap("Current");
  mkdirSync(join(root, "mylifeos/mylifeos/Models/PlanningMockFlow"), { recursive: true });
  writeFileSync(
    join(root, "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift"),
    "struct PlanningCoordinator {}\n",
  );
  writeFileSync(
    join(root, "docs/RMP-Roadmap.md"),
    "# RMP Roadmap\n## CBP4: Growth Path AI\nStatus: Not Started\n",
  );
  execFileSync("git", ["init", "-q"], { cwd: root });
  execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
  execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
  execFileSync("git", ["add", "."], { cwd: root });
  execFileSync("git", ["commit", "-qm", "before cutover authorization"], { cwd: root });

  writeFileSync(join(root, "docs/RMP-Roadmap.md"), currentRoadmap);
  execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
  execFileSync("git", ["commit", "-qm", "authorize cutover"], { cwd: root });
  writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap("Frozen"));
  execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
  execFileSync("git", ["commit", "-qm", "freeze cutover"], { cwd: root });

  if (parentFrozen) {
    mkdirSync(join(root, "src/core/growth-path-ai-engine"), { recursive: true });
    writeFileSync(join(root, "docs/GrowthPathAIArchitectureReview.md"), "Status: PASSED\n");
    writeFileSync(join(root, "docs/Milestones/CBP4.md"), "Status: Frozen\n");
    writeFileSync(join(root, "tests/kernel/growth-path-ai-architecture.acceptance.test.ts"), "test('parent', () => {});\n");
    writeFileSync(join(root, "src/core/growth-path-ai-engine/parent-snapshot.ts"), "export const parent = true;\n");
    writeFileSync(
      join(root, "docs/RMP-Roadmap.md"),
      growthPathAICutoverRoadmap("Frozen").replace(
        "## CBP4: Growth Path AI\nStatus: Current",
        "## CBP4: Growth Path AI\nStatus: Frozen",
      ),
    );
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "freeze parent CBP4"], { cwd: root });
  }

  return root;
}

describe("Milestone Gate Checker", () => {
  test("returns GREEN and writes a generated dashboard when all required facts pass", () => {
    const root = makeRepo();

    const result = checkMilestoneGate("M3", {
      cwd: root,
      runCommands: false,
      writeDashboard: true,
    });

    expect(result.failedItems).toEqual([]);
    expect(result.gate).toBe("GREEN");
    expect(result.status).toBe("READY_FOR_NEXT_MILESTONE");
    expect(result.nextMilestone).toBe("M4");
    expect(result.failedItems).toEqual([]);
    expect(readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8")).toContain(
      "<!-- AUTO-GENERATED by scripts/check-milestone-gate.ts. Do not edit manually. -->",
    );
  });

  test("returns LOCKED when the roadmap says the milestone has not started", () => {
    const root = makeRepo();

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result).toMatchObject({
      milestone: "M7",
      gate: "LOCKED",
      status: "DO_NOT_START",
    });
  });

  test("infers the Current milestone from its own roadmap section", () => {
    const root = makeRepo();
    writeFileSync(
      join(root, "docs/RMP-Roadmap.md"),
      ["# RMP Roadmap", "## M1: Kernel", "Status: Frozen", "## M6: Action", "Status: Current"].join("\n"),
    );

    expect(inferCurrentMilestone(root)).toBe("CBP2-EX1");
  });

  test("M6 GREEN opens CBP1 instead of a new core milestone", () => {
    const root = makeRepo();
    for (const dir of [
      "src/core/action-knowledge-library",
      "src/core/action-contract",
      "src/core/action-retrieval-engine",
    ]) {
      mkdirSync(join(root, dir), { recursive: true });
    }
    writeFileSync(
      join(root, "docs/RMP-Roadmap.md"),
      ["# RMP Roadmap", "## Fixed Milestone Gate", "## M1: Kernel", "Status: Frozen", "## M6: Action", "Status: Frozen"].join("\n"),
    );
    writeFileSync(join(root, "docs/ActionKnowledgeLibrary.md"), "# Action Knowledge Library\n");
    writeFileSync(join(root, "docs/ActionContract.md"), "# Action Contract\n");
    writeFileSync(join(root, "docs/Milestones/M6.md"), "Milestone: M6\nStatus: Frozen\n");
    writeFileSync(join(root, "src/core/action-knowledge-library/action-knowledge-library.test.ts"), "test('action library', () => {});\n");
    writeFileSync(join(root, "src/core/action-contract/validate-action-patch.ts"), "export function validateActionPatch() {}\n");
    writeFileSync(join(root, "src/core/action-contract/action-contract.test.ts"), "test('action contract', () => {});\n");
    writeFileSync(
      join(root, "src/core/action-retrieval-engine/action-retrieval-engine.ts"),
      "export function runActionRetrievalEngine() { return { ok: true }; }\n",
    );
    writeFileSync(join(root, "src/core/action-retrieval-engine/action-retrieval-engine.test.ts"), "test('action engine', () => {});\n");
    writeFileSync(join(root, "tests/kernel/action.integration.test.ts"), "test('action integration', () => {});\n");

    const result = checkMilestoneGate("M6", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.gate, result.failedItems.join("\n")).toBe("GREEN");
    expect(result.nextMilestone).toBe("CBP1");
  });

  test("renders failed items as YELLOW dashboard rows", () => {
    const dashboard = renderDashboard([
      {
        milestone: "M4",
        gate: "YELLOW",
        status: "KEEP_WORKING",
        library: "PASS",
        contract: "FAIL",
        engine: "PENDING",
        unit: "PENDING",
        integration: "PENDING",
        architecture: "PENDING",
        freeze: "PENDING",
        failedItems: ["Contract: missing docs/PositionContract.md"],
      },
    ]);

    expect(dashboard).toContain("| M4 | ✅ | ❌ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🟡 |");
    expect(dashboard).toContain("Contract: missing docs/PositionContract.md");
  });

  test("renders M6 allowed next step and frozen-module forbidden rule", () => {
    const dashboard = renderDashboard([
      {
        milestone: "M6",
        gate: "GREEN",
        status: "READY_FOR_NEXT_MILESTONE",
        library: "PASS",
        contract: "PASS",
        engine: "PASS",
        unit: "PASS",
        integration: "PASS",
        architecture: "PASS",
        freeze: "PASS",
        failedItems: [],
      },
    ]);

    expect(dashboard).toContain("## Allowed Next Step");
    expect(dashboard).toContain("Closed Beta Preparation");
    expect(dashboard).toContain("## Forbidden");
    expect(dashboard).toContain("修改 M1-M6 Frozen 模块，除非 Exception Rule。");
  });
});


function milestoneResult(
  milestone: string,
  gate: MilestoneGateResult["gate"],
): MilestoneGateResult {
  const status = gate === "GREEN" ? "PASS" : gate === "YELLOW" ? "FAIL" : "PENDING";

  return {
    milestone,
    gate,
    status:
      gate === "GREEN"
        ? "READY_FOR_NEXT_MILESTONE"
        : gate === "YELLOW"
          ? "KEEP_WORKING"
          : "DO_NOT_START",
    library: status,
    contract: status,
    engine: status,
    unit: status,
    integration: status,
    architecture: status,
    freeze: status,
    failedItems: [],
  };
}

function swiftDataException(status = "Current"): FreezeExceptionSection {
  return {
    id: "CBP2-EX1",
    parent: "CBP2",
    status,
    trigger: "Failed Architecture Review",
    scope: [...planningSwiftDataExceptionScope],
    restrictions: [...planningSwiftDataExceptionRestrictions],
    duplicateFields: [],
  };
}

function freezeExceptionRoadmap(status = "Current"): string {
  const exception = swiftDataException(status);
  return [
    freezeExceptionMachineRecord(status),
    "# RMP Roadmap",
    `## Freeze Exception: ${exception.id}`,
    `Parent: ${exception.parent}`,
    `Status: ${exception.status}`,
    `Trigger: ${exception.trigger}`,
    "Scope:",
    ...exception.scope.map((path) => `- ${path}`),
    "Restrictions:",
    ...exception.restrictions.map((restriction) => `- ${restriction}`),
    "## CBP4: Growth Path AI",
    "Status: Current",
  ].join("\n");
}

function freezeExceptionMachineRecord(status = "Current"): string {
  const hash = (values: readonly string[]) =>
    createHash("sha256").update(JSON.stringify(values)).digest("hex");
  return `RMP-Freeze-Exception-V1: ${JSON.stringify({
    id: "CBP2-EX1",
    parent: "CBP2",
    status,
    trigger: "Failed Architecture Review",
    baseline: "18587768ebc0a9805ee8af4941de72523ad1b720",
    scopeHash: hash(planningSwiftDataExceptionScope),
    restrictionsHash: hash(planningSwiftDataExceptionRestrictions),
  })}`;
}

const growthPathAICutoverExceptionScope = [
  "docs/GrowthPathAICutoverExceptionArchitectureReview.md",
  "docs/GrowthPathAICutoverKnowledgeLibrary.md",
  "docs/GrowthPathAICutoverContract.md",
  "docs/GrowthPathAICutoverArchitectureReview.md",
  "docs/Milestones/CBP4-CUTOVER-EX1.md",
  "docs/CHANGELOG.md",
  "docs/RMP-Roadmap.md",
  "docs/FreezePolicy.md",
  "docs/MilestoneDashboard.md",
  "src/core/growth-path-ai-cutover-knowledge-library/**",
  "src/core/growth-path-ai-cutover-contract/**",
  "src/core/growth-path-ai-cutover-engine/**",
  "tests/fixtures/growth-path-ai-cutover/**",
  "tests/kernel/growth-path-ai-cutover*.test.ts",
  "tests/kernel/planning-swiftdata-cutover-source-audit.test.ts",
  "tests/kernel/technical-architecture-v1.1.acceptance.test.ts",
  "tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts",
  "mylifeos/mylifeos/Models/PlanningGrowthPathAI/**",
  "mylifeos/mylifeos/Resources/PlanningGrowthPathAI/**",
  "scripts/run-growth-path-ai-*.sh",
  "scripts/test-growth-path-ai-*.swift",
  "scripts/check-milestone-gate.ts",
  "scripts/check-milestone-gate.test.ts",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockAdapter.swift",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift",
  "mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift",
] as const;

const growthPathAICutoverExceptionRestrictions = [
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift::generation-audit-envelope-only",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockAdapter.swift::goal-analysis-delegation-only",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift::goal-analysis-composition-and-audit-only",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift::atomic-generation-audit-only",
  "mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift::generation-diagnostics-only",
  "tests/kernel/planning-swiftdata-cutover-source-audit.test.ts::cbp4-cutover-next-step-only",
  "tests/kernel/technical-architecture-v1.1.acceptance.test.ts::cbp4-cutover-next-step-only",
  "tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts::cbp4-cutover-next-step-only",
] as const;

function growthPathAICutoverException(status = "Current"): FreezeExceptionSection {
  return {
    id: "CBP4-CUTOVER-EX1",
    parent: "CBP4",
    status,
    trigger: "Failed Architecture Review",
    scope: [...growthPathAICutoverExceptionScope],
    restrictions: [...growthPathAICutoverExceptionRestrictions],
    duplicateFields: [],
  };
}

function growthPathAICutoverMachineRecord(status = "Current"): string {
  const hash = (values: readonly string[]) =>
    createHash("sha256").update(JSON.stringify(values)).digest("hex");
  return `RMP-Freeze-Exception-V1-CBP4-CUTOVER: ${JSON.stringify({
    id: "CBP4-CUTOVER-EX1",
    parent: "CBP4",
    status,
    trigger: "Failed Architecture Review",
    baseline: "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f",
    scopeHash: hash(growthPathAICutoverExceptionScope),
    restrictionsHash: hash(growthPathAICutoverExceptionRestrictions),
  })}`;
}

function growthPathAICutoverRoadmap(status = "Current"): string {
  const exception = growthPathAICutoverException(status);
  return [
    freezeExceptionMachineRecord("Frozen"),
    growthPathAICutoverMachineRecord(status),
    "# RMP Roadmap",
    `## Freeze Exception: ${exception.id}`,
    `Parent: ${exception.parent}`,
    `Status: ${exception.status}`,
    `Trigger: ${exception.trigger}`,
    "Scope:",
    ...exception.scope.map((path) => `- ${path}`),
    "Restrictions:",
    ...exception.restrictions.map((restriction) => `- ${restriction}`),
    "## CBP4: Growth Path AI",
    "Status: Current",
  ].join("\n");
}

const legacyPlanningHarnessPaths = [
  "scripts/run-planning-legacy-file-source-swiftc.sh",
  "scripts/run-planning-legacy-file-source-tests.sh",
  "scripts/run-planning-legacy-migration-swiftc.sh",
  "scripts/run-planning-legacy-migration-tests.sh",
  "scripts/run-planning-legacy-userdefaults-swiftc.sh",
  "scripts/run-planning-legacy-userdefaults-tests.sh",
  "scripts/test-planning-legacy-file-source.swift",
  "scripts/test-planning-legacy-migration.swift",
  "scripts/test-planning-legacy-userdefaults.swift",
  "scripts/test-planning-persistence-bootstrap.swift",
] as const;

const planningContainerScopeHash = "d96ebe7cfe2af9b33cf3313540d0433be05708a2e7efde45a03ae595a30f57a9";

const planningMockFlowArchitectureAcceptancePath =
  "tests/kernel/planning-mock-flow-architecture.acceptance.test.ts";

const planningMockFlowContainerPath =
  "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift";
const planningMockFlowContainerRestriction =
  `${planningMockFlowContainerPath}::preloaded-resume-seam-only`;
const planningMockFlowContainerBaselineFixture = [
  "@State private var didFinish = false",
  "init(onTodayActionConfirmed: @escaping () -> Void) {",
  "}",
  "init(coordinator: PlanningCoordinator, onTodayActionConfirmed: @escaping () -> Void) {",
  "}",
  ".task { await coordinator.resumeLatest() }",
].join("\n");
const planningMockFlowContainerApprovedFixture = [
  "@State private var didFinish = false",
  "    private let resumeLatestOnAppear: Bool",
  "init(onTodayActionConfirmed: @escaping () -> Void) {",
  "        self.resumeLatestOnAppear = true",
  "}",
  "init(coordinator: PlanningCoordinator, resumeLatestOnAppear: Bool = true, onTodayActionConfirmed: @escaping () -> Void) {",
  "        self.resumeLatestOnAppear = resumeLatestOnAppear",
  "}",
  ".task {",
  "            guard resumeLatestOnAppear else { return }",
  "            await coordinator.resumeLatest()",
  "        }",
].join("\n");

function completeFreezeExceptionArtifacts(root: string, failingTest = false): void {
  const files = [
    "docs/PlanningSwiftDataKnowledgeLibrary.md",
    "docs/PlanningSwiftDataAdapterContract.md",
    "docs/PlanningSwiftDataArchitectureReview.md",
    "docs/Milestones/CBP2-EX1.md",
    "src/core/planning-swiftdata-knowledge-library/planning-swiftdata-knowledge-library.test.ts",
    "src/core/planning-swiftdata-contract/planning-swiftdata-contract.test.ts",
    "src/core/planning-swiftdata-engine/planning-swiftdata-engine.test.ts",
    "tests/kernel/planning-swiftdata-contract.acceptance.test.ts",
    "tests/kernel/planning-legacy-migration.integration.test.ts",
    "tests/kernel/planning-swiftdata-architecture.acceptance.test.ts",
  ];
  for (const path of files) {
    mkdirSync(join(root, path.slice(0, path.lastIndexOf("/"))), { recursive: true });
    const content = path === "docs/Milestones/CBP2-EX1.md"
      ? "Status: Frozen\n"
      : path.endsWith(".test.ts")
        ? `import { test, expect } from "vitest"; test("fixture", () => expect(true).toBe(${!failingTest}));\n`
        : "# Complete\n";
    writeFileSync(join(root, path), content);
  }
  for (const path of [
    "src/core/planning-swiftdata-knowledge-library",
    "src/core/planning-swiftdata-contract",
    "src/core/planning-swiftdata-engine",
  ]) mkdirSync(join(root, path), { recursive: true });
}

function makeDashboardRepo(status = "Current"): string {
  const root = join(tmpdir(), `rmp-dashboard-${Date.now()}-${Math.random().toString(16).slice(2)}`);
  const sourceRoot = process.cwd();
  mkdirSync(join(root, "docs"), { recursive: true });
  for (const entry of readdirSync(join(sourceRoot, "docs"))) {
    if (entry === "RMP-Roadmap.md" || entry === "MilestoneDashboard.md") continue;
    symlinkSync(join(sourceRoot, "docs", entry), join(root, "docs", entry));
  }
  for (const entry of ["src", "tests", "mylifeos"]) {
    symlinkSync(join(sourceRoot, entry), join(root, entry));
  }
  const roadmapBody = readFileSync(join(sourceRoot, "docs/RMP-Roadmap.md"), "utf8")
    .replace(/^RMP-Freeze-Exception-V1-CBP4-CUTOVER:.*\n/m, "")
    .replace(
    /(## Freeze Exception: CBP2-EX1[\s\S]*?^Status:\s*)Current(?=[\s\S]*?^## CBP4:)/m,
    `$1${status}`,
    );
  const roadmap = `${freezeExceptionMachineRecord(status)}\n${roadmapBody.slice(roadmapBody.indexOf("\n") + 1)}`;
  writeFileSync(join(root, "docs/RMP-Roadmap.md"), roadmap);
  return root;
}

describe("Closed Beta milestone gate", () => {
  test("accepts the sanctioned CBP3 module identifier but rejects a standalone Mock", () => {
    const root = makeRepo();
    for (const dir of [
      "src/core/planning-mock-flow-knowledge-library",
      "src/core/planning-mock-flow-contract",
      "src/core/planning-mock-flow-engine",
      "tests/kernel",
    ]) mkdirSync(join(root, dir), { recursive: true });
    writeFileSync(
      join(root, "docs/RMP-Roadmap.md"),
      ["# RMP Roadmap", "## CBP3: Planning Mock Flow", "Status: Current"].join("\n"),
    );
    writeFileSync(join(root, "docs/PlanningMockFlowKnowledgeLibrary.md"), "# Library\n");
    writeFileSync(join(root, "docs/PlanningMockFlowContract.md"), "# Contract\n");
    writeFileSync(join(root, "src/core/planning-mock-flow-knowledge-library/planning-mock-flow-knowledge-library.test.ts"), "test('library', () => {});\n");
    writeFileSync(join(root, "src/core/planning-mock-flow-contract/validate-contract.ts"), "export function validatePlanningMockFlowCommand() {}\nexport function validatePlanningMockFlowViewState() {}\n");
    writeFileSync(join(root, "tests/kernel/planning-mock-flow-contract.acceptance.test.ts"), "test('contract', () => {});\n");
    const enginePath = join(root, "src/core/planning-mock-flow-engine/planning-mock-flow-engine.ts");
    writeFileSync(enginePath, "import '../planning-mock-flow-contract';\nexport function transitionPlanningMockFlow() {}\n");
    for (const path of [
      "tests/kernel/planning-mock-flow-engine.acceptance.test.ts",
      "src/core/planning-mock-flow-engine/planning-mock-flow-engine.test.ts",
      "tests/kernel/planning-mock-flow.integration.test.ts",
      "tests/kernel/planning-mock-flow-architecture.acceptance.test.ts",
    ]) writeFileSync(join(root, path), "test('gate', () => {});\n");

    const accepted = checkMilestoneGate("CBP3", {
      cwd: root, runCommands: false, writeDashboard: false,
    });
    expect(accepted.engine, accepted.failedItems.join("\n")).toBe("PASS");

    writeFileSync(enginePath, "class Mock {}\nexport const engine = new Mock();\n");
    const rejected = checkMilestoneGate("CBP3", {
      cwd: root, runCommands: false, writeDashboard: false,
    });
    expect(rejected.engine).toBe("FAIL");
  });

  test("accepts the configured CBP2 persistence fixture validator", () => {
    const root = makeRepo();
    writeCBP2Contract(root, "export function validatePersistenceFixture() {}\n");

    const result = checkMilestoneGate("CBP2", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.contract, result.failedItems.join("\n")).toBe("PASS");
  });

  test("rejects a CBP2 contract missing its configured validator", () => {
    const root = makeRepo();
    writeCBP2Contract(root, "export function validateSomethingElse() {}\n");

    const result = checkMilestoneGate("CBP2", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.contract).toBe("FAIL");
    expect(result.failedItems).toContain(
      "Contract: src/core/planning-persistence-contract/validate-persistence-fixture.ts must export or define validatePersistenceFixture",
    );
  });

  test("parses CBP roadmap sections", () => {
    const roadmap = [
      "## M6: Action",
      "Status: Frozen",
      "## CBP1: Planning Data Foundation",
      "Status: Current",
    ].join("\n");

    expect(parseRoadmapSections(roadmap)).toContainEqual({
      id: "CBP1",
      status: "Current",
    });
  });

  test("routes M6 to CBP1, CBP1 to CBP2, and CBP2 to CBP3", () => {
    expect(nextMilestone("M6")).toBe("CBP1");
    expect(nextMilestone("CBP1")).toBe("CBP2");
    expect(nextMilestone("CBP2")).toBe("CBP3");
  });

  test("routes frozen CBP2 to CBP3 and keeps CBP3 yellow", () => {
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
      milestoneResult("CBP2", "GREEN"),
      milestoneResult("CBP3", "YELLOW"),
    ]);

    expect(dashboard).toContain("- CBP3: Planning Mock Flow");
    expect(dashboard).not.toContain("- Growth Path AI (CBP4)");
  });

  test("opens CBP4 only after CBP3 is green", () => {
    expect(nextMilestone("CBP3")).toBe("Growth Path AI (CBP4)");
  });

  test("keeps M7 locked and unauthorized after CBP4 is green", () => {
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
      milestoneResult("CBP2", "GREEN"),
      milestoneResult("CBP3", "GREEN"),
      milestoneResult("CBP4", "GREEN"),
      milestoneResult("M7", "LOCKED"),
    ]);

    expect(nextMilestone("CBP4")).toBe("NO_AUTHORIZED_NEXT_MILESTONE");
    expect(dashboard).toContain("| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
    expect(dashboard).toContain("- NO_AUTHORIZED_NEXT_MILESTONE (M7 locked)");
    expect(dashboard).not.toContain("- Growth Path AI (CBP4)");
    expect(dashboard).not.toContain("- Feedback (M7)");
  });

  test("authorizes a Freeze Exception only from the exact byte-0 machine record", () => {
    const exception = swiftDataException();
    const roadmap = freezeExceptionRoadmap();

    expect(parseFreezeExceptionSections(roadmap)).toEqual([exception]);
    expect(parseRoadmapSections(roadmap).map((section) => section.id)).not.toContain(exception.id);
  });

  test("parses the CBP4 cutover authorization only from its exact second-line record", () => {
    const roadmap = growthPathAICutoverRoadmap();

    expect(parseFreezeExceptionSections(roadmap)).toEqual([
      swiftDataException("Frozen"),
      growthPathAICutoverException(),
    ]);
  });

  test.each([
    ["missing", freezeExceptionRoadmap("Frozen")],
    ["displaced", `${growthPathAICutoverMachineRecord()}\n${freezeExceptionRoadmap("Frozen")}`],
    ["duplicate", `${growthPathAICutoverRoadmap()}\n${growthPathAICutoverMachineRecord()}`],
    ["malformed", growthPathAICutoverRoadmap().replace('"parent":"CBP4"', '"parent":"CBP3"')],
    ["wrong hash", growthPathAICutoverRoadmap().replace(/("id":"CBP4-CUTOVER-EX1"[^\n]*"scopeHash":")[a-f0-9]+/, "$1deadbeef")],
  ])("fails closed for a %s CBP4 cutover machine record", (_name, roadmap) => {
    const parsed = parseFreezeExceptionSections(roadmap);
    expect(parsed.map((section) => section.id)).not.toContain("CBP4-CUTOVER-EX1");
  });

  test("locks CBP4 behind the approved Current cutover exception and audits exact scope", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap());

    const exception = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      changedPaths: ["mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift"],
      runCommands: false,
      writeDashboard: false,
    });
    const cbp4 = checkMilestoneGate("CBP4", {
      cwd: root,
      changedPaths: [],
      runCommands: false,
      writeDashboard: false,
    });
    const rejected = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      changedPaths: ["mylifeos/mylifeos/Views/HomeView.swift"],
      runCommands: false,
      writeDashboard: false,
    });

    expect(exception.gate).toBe("YELLOW");
    expect(exception.failedItems).not.toContain(
      "Governance: changed path is outside CBP4-CUTOVER-EX1 scope: mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
    );
    expect(cbp4.gate).toBe("LOCKED");
    expect(rejected.failedItems).toContain(
      "Governance: changed path is outside CBP4-CUTOVER-EX1 scope: mylifeos/mylifeos/Views/HomeView.swift",
    );
  });

  test("unlocks CBP4 only after the complete cutover exception is Frozen", () => {
    const current = checkMilestoneGate("CBP4", {
      cwd: makeCompleteCutoverRepo("Current"),
      changedPaths: [],
      runCommands: true,
      writeDashboard: false,
    });
    const frozen = checkMilestoneGate("CBP4", {
      cwd: makeCompleteCutoverRepo("Frozen"),
      changedPaths: [],
      runCommands: true,
      writeDashboard: false,
    });

    expect(current.gate).toBe("LOCKED");
    expect(frozen.gate).not.toBe("LOCKED");
  }, 20_000);

  test("does not apply cutover development paths to earlier Frozen exception Dashboard rows", () => {
    const root = makeCompleteCutoverRepo("Frozen");
    checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      changedPaths: ["docs/GrowthPathAICutoverArchitectureReview.md"],
      runCommands: false,
      writeDashboard: true,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

    expect(dashboard).not.toContain(
      "Governance: changed path is outside CBP2-EX1 scope: docs/GrowthPathAICutoverArchitectureReview.md",
    );
  });

  test("anchors the active CBP4 exception to its own authorization commit", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize CBP2"], { cwd: root });

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap());
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize CBP4 cutover"], { cwd: root });
    const cutoverAuthorization = execFileSync("git", ["rev-parse", "HEAD"], {
      cwd: root, encoding: "utf8",
    }).trim();

    checkMilestoneGate("CBP4-CUTOVER-EX1", { cwd: root, runCommands: false, writeDashboard: true });
    expect(readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8"))
      .toContain(`- Authorization Baseline: ${cutoverAuthorization}`);
  });

  test("accepts only the exact CBP4 Current-to-Frozen status transition before its freeze commit", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap());
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize CBP4 cutover"], { cwd: root });

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap("Frozen"));
    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(parseFreezeExceptionSections(growthPathAICutoverRoadmap("Frozen")))
      .toEqual([swiftDataException("Frozen"), growthPathAICutoverException("Frozen")]);
    expect(result.failedItems).not.toContain(
      "Governance: current machine record does not match the authorization baseline",
    );
  });

  test("keeps the original CBP4 authorization anchor after committing its exact Freeze transition", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "before authorization"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap());
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize CBP4 cutover"], { cwd: root });
    const authorization = execFileSync("git", ["rev-parse", "HEAD"], {
      cwd: root, encoding: "utf8",
    }).trim();

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap("Frozen"));
    writeFileSync(join(root, "docs/CHANGELOG.md"), "# Changelog\n\nCBP4 cutover frozen.\n");
    execFileSync("git", ["add", "docs/RMP-Roadmap.md", "docs/CHANGELOG.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "freeze CBP4 cutover"], { cwd: root });

    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      changedPaths: [],
      runCommands: false,
      writeDashboard: false,
    });

    expect(discoverAuthorizationBaseline(root, "CBP4-CUTOVER-EX1")).toBe(authorization);
    expect(result.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([]);

    const historyResult = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });
    expect(historyResult.failedItems.filter((item) =>
      item.startsWith("Governance: freeze authorization range"))).toEqual([]);
  });

  test("rejects a reverted out-of-scope commit between CBP4 Current authorization and exact Freeze", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "before authorization"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap());
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize CBP4 cutover"], { cwd: root });

    writeFileSync(join(root, "outside.txt"), "out-of-scope intermediate change\n");
    execFileSync("git", ["add", "outside.txt"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "add out-of-scope file"], { cwd: root });
    execFileSync("git", ["rm", "-q", "outside.txt"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "revert out-of-scope file"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap("Frozen"));
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "freeze CBP4 cutover"], { cwd: root });

    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems.join("\n")).toContain(
      "Governance: freeze authorization range changed path is outside approved scope: outside.txt",
    );
  });

  test("keeps the real Frozen CBP4 cutover GREEN once the parent Freeze exists", () => {
    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: process.cwd(),
      runCommands: false,
      writeDashboard: false,
    });
    const committedRoadmap = execFileSync("git", ["show", "HEAD:docs/RMP-Roadmap.md"], {
      cwd: process.cwd(),
      encoding: "utf8",
    });
    const parentIsFrozen = /## CBP4: Growth Path AI\s+Status: Frozen/.test(committedRoadmap);

    if (parentIsFrozen) {
      expect(result.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([]);
      expect(result.gate).toBe("GREEN");
    } else {
      expect(result.failedItems.some((item) => item.startsWith("Governance:"))).toBe(true);
    }
  }, 15_000);

  test("allows the full parent CBP4 authorization scope before the parent Freeze snapshot", () => {
    const root = makeFrozenCutoverHistoryRepo(false);
    mkdirSync(join(root, "src/core/growth-path-ai-contract"), { recursive: true });
    writeFileSync(join(root, "src/core/growth-path-ai-contract/parent-contract.ts"), "export const contract = true;\n");
    writeFileSync(join(root, "docs/GrowthPathAIArchitectureReview.md"), "Status: PASSED\n");
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "certify parent CBP4"], { cwd: root });

    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([]);
  });

  test("allows the parent CBP4 Freeze commit itself", () => {
    const root = makeFrozenCutoverHistoryRepo(true);
    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([]);
  });

  test("allows a frozen CBP4 branch to merge into a target with unrelated earlier work", () => {
    const root = makeFrozenCutoverHistoryRepo(true);
    const frozenBranch = execFileSync("git", ["rev-parse", "HEAD"], {
      cwd: root, encoding: "utf8",
    }).trim();
    const sharedBase = execFileSync("git", ["rev-list", "--max-parents=0", "HEAD"], {
      cwd: root, encoding: "utf8",
    }).trim();

    execFileSync("git", ["checkout", "-qb", "integration-target", sharedBase], { cwd: root });
    mkdirSync(join(root, "docs"), { recursive: true });
    writeFileSync(join(root, "docs/UnrelatedArchitecture.md"), "# Existing target work\n");
    execFileSync("git", ["add", "docs/UnrelatedArchitecture.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "add unrelated target work"], { cwd: root });
    execFileSync("git", ["merge", "--no-ff", "-qm", "integrate frozen CBP4", frozenBranch], { cwd: root });

    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([]);
  });

  test.each([
    "src/core/growth-path-ai-cutover-engine/frozen.ts",
    "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
  ])("rejects a post-parent-Freeze change to frozen cutover path %s", (path) => {
    const root = makeFrozenCutoverHistoryRepo(true);
    mkdirSync(dirname(join(root, path)), { recursive: true });
    writeFileSync(join(root, path), "post-freeze mutation\n");
    execFileSync("git", ["add", path], { cwd: root });
    execFileSync("git", ["commit", "-qm", "mutate frozen cutover"], { cwd: root });

    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems).toContain(
      `Governance: post-freeze changed frozen CBP4-CUTOVER-EX1 path: ${path}`,
    );
  });

  test.each([
    "tests/kernel/growth-path-ai-architecture.acceptance.test.ts",
    "docs/GrowthPathAIArchitectureReview.md",
    "docs/Milestones/CBP4.md",
    "docs/CHANGELOG.md",
    "src/core/growth-path-ai-engine/growth-path-ai-engine.test.ts",
  ])("rejects a post-parent-Freeze change to frozen parent CBP4 path %s", (path) => {
    const root = makeFrozenCutoverHistoryRepo(true);
    mkdirSync(dirname(join(root, path)), { recursive: true });
    writeFileSync(join(root, path), "post-freeze parent mutation\n");
    execFileSync("git", ["add", path], { cwd: root });
    execFileSync("git", ["commit", "-qm", "mutate frozen parent"], { cwd: root });

    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems).toContain(
      `Governance: post-freeze changed frozen CBP4 path: ${path}`,
    );
  });

  test("rejects a post-parent-Freeze commit outside the parent CBP4 authorization scope", () => {
    const root = makeFrozenCutoverHistoryRepo(true);
    mkdirSync(join(root, "src/core/feedback-engine"), { recursive: true });
    writeFileSync(join(root, "src/core/feedback-engine/outside.ts"), "export const outside = true;\n");
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "change outside parent scope"], { cwd: root });

    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems).toContain(
      "Governance: post-freeze changed path is outside parent CBP4 authorization scope: src/core/feedback-engine/outside.ts",
    );
  });

  test("fails closed when the authorized CBP4 record has a valid JSON hash mutation", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap());
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize CBP4 cutover"], { cwd: root });

    writeFileSync(
      join(root, "docs/RMP-Roadmap.md"),
      growthPathAICutoverRoadmap().replace(/("id":"CBP4-CUTOVER-EX1"[^\n]*"scopeHash":")[a-f0-9]+/, "$1deadbeef"),
    );
    const result = checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems.some((item) => item.startsWith("Governance:"))).toBe(true);
  });

  test("makes the approved cutover exception the unique Dashboard entry", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap());

    expect(inferCurrentMilestone(root, { changedPaths: [], runCommands: false })).toBe("CBP4-CUTOVER-EX1");
    checkMilestoneGate("CBP4-CUTOVER-EX1", {
      cwd: root,
      changedPaths: [],
      runCommands: false,
      writeDashboard: true,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

    expect(dashboard).toContain("| CBP4-CUTOVER-EX1 |");
    expect(dashboard).toContain("- ID: CBP4-CUTOVER-EX1");
    expect(dashboard).toContain("| CBP4 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
    expect(dashboard).not.toContain(
      "- CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration (Freeze Exception)",
    );
  });

  test("renders the cutover exception as the allowed next step when prior milestones are green", () => {
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
      milestoneResult("CBP2", "GREEN"),
      milestoneResult("CBP3", "GREEN"),
      milestoneResult("CBP4-CUTOVER-EX1", "YELLOW"),
      milestoneResult("CBP4", "LOCKED"),
    ], growthPathAICutoverException());

    expect(dashboard).toContain(
      "- CBP4-CUTOVER-EX1: Growth Path AI Unique-Entry Cutover + Atomic Generation Audit (Freeze Exception)",
    );
    expect(dashboard).not.toContain(
      "- CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration (Freeze Exception)",
    );
  });

  test("derives only the final atomic CBP4 generation-audit approval from the b71 baseline", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const restrictions = growthPathAICutoverExceptionRestrictions.slice(0, 5);

    for (const restriction of restrictions) {
      const path = restriction.split("::", 1)[0];
      const baseline = execFileSync("git", ["show", foundation + ":" + path], { cwd: process.cwd(), encoding: "utf8" });
      const approved = approvedGrowthPathAICutoverSource(restriction, baseline);
      expect(approved).toBeDefined();
      expect(validateFreezeExceptionRestriction(restriction, { baseline, current: approved })).toBeUndefined();
      expect(validateFreezeExceptionRestriction(restriction, { baseline, current: approved + "\nfunc unauthorizedFrozenWriter() {}" })).toMatch(/changed bytes outside the approved exact cutover transformation/);
      expect(validateFreezeExceptionRestriction(restriction, {
        baseline: baseline.replace("import Foundation", "import UnauthorizedFoundation"), current: approved,
      })).toMatch(/changed bytes outside the approved exact cutover transformation|cannot derive the approved exact cutover transformation/);
    }
  });

  test("requires a complete successful goal-analysis audit and canonical AIGeneration JSON", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const restriction = growthPathAICutoverExceptionRestrictions[2];
    const path = restriction.split("::", 1)[0];
    const baseline = execFileSync("git", ["show", foundation + ":" + path], { cwd: process.cwd(), encoding: "utf8" });
    const approved = approvedGrowthPathAICutoverSource(restriction, baseline)!;
    const generationAuditBody = swiftFunctionBody(approved, "generationAuditJSON", "goalAnalysisCandidateJSON");
    const candidateBody = swiftFunctionBody(approved, "goalAnalysisCandidateJSON", "positioningSession");
    const canonicalGenerationKeys = [
      "id", "schemaVersion", "entityVersion", "createdAt", "updatedAt", "goalId", "targetId",
      "responsibility", "requestFingerprint", "outputSchemaVersion", "model", "promptVersion",
      "providerRequestId", "rawResponse", "parsedCandidate", "validationResult", "retryCount",
      "startedAt", "completedAt", "latencyMs", "status",
    ].sort();
    const candidate = validGoalAnalysisCandidate();

    expect(directSwiftObjectKeys(generationAuditBody).sort()).toEqual(canonicalGenerationKeys);
    expect(directSwiftObjectKeys(generationAuditBody, 16).sort()).toEqual([
      "errors", "generationId", "knowledgeVersion", "ok",
    ]);
    expect(directSwiftObjectKeys(candidateBody).sort()).toEqual(Object.keys(candidate).sort());
    expect(validatePlanningAICandidate(candidate)).toEqual({ ok: true, issues: [] });
    const missingResponsibility = Object.fromEntries(
      Object.entries(candidate).filter(([key]) => key !== "responsibility"),
    );
    expect(validatePlanningAICandidate(missingResponsibility).ok).toBe(false);
    expect(generationAuditBody).toContain('"knowledgeVersion": .string(audit.knowledgeVersion)');
    expect(generationAuditBody).toContain('"generationId": .string(request.requestId)');
    expect(candidateBody).toContain('"responsibility": .string(PlanningMockResponsibility.goalAnalysis.rawValue)');
    expect(approved).toContain("let generationAudit = envelope.generationAudit");
    expect(approved).toContain("Self.isCompleteSuccessfulGoalAnalysisAudit(generationAudit)");
    expect(approved).toContain("generationAudit: PlanningMockGenerationAudit,");
    expect(approved).toContain('"parsedCandidate": goalAnalysisCandidateJSON(candidate)');
    for (const token of [
      "audit.knowledgeVersion", "audit.promptVersion", "audit.outputSchemaVersion",
      "audit.modelIdentifier", "audit.startedAt", "audit.completedAt", "audit.rawResponse",
      "audit.latencyMilliseconds >= 0", "audit.validationSucceeded", "audit.validationErrors.isEmpty",
      "Self.hasVisibleText", "isDefaultIgnorable",
    ]) expect(approved).toContain(token);
    for (const key of ['"model"', '"validationResult"', '"latencyMs"', '"retryCount"']) expect(approved).toContain(key);
    for (const forbidden of ['"modelIdentifier":', '"validation":', '"latencyMilliseconds":', "generationAudit.map"]) expect(approved).not.toContain(forbidden);
    expect(validateFreezeExceptionRestriction(restriction, { baseline, current: approved.replace("let generationAudit = envelope.generationAudit", "let generationAudit = envelope.generationAudit?") })).toMatch(/changed bytes outside the approved exact cutover transformation/);
    expect(validateFreezeExceptionRestriction(restriction, { baseline, current: approved.replace("&& audit.validationSucceeded", "&& false") })).toMatch(/changed bytes outside the approved exact cutover transformation/);
    expect(validateFreezeExceptionRestriction(restriction, { baseline, current: approved.replace("let generationAudit = envelope.generationAudit", "") })).toMatch(/changed bytes outside the approved exact cutover transformation/);
    expect(validateFreezeExceptionRestriction(restriction, {
      baseline: baseline.replace("mutation: Self.roadmapMutation(candidate, aggregate: current, occurredAt: occurredAt)", "anchor drift"),
      current: approved,
    })).toMatch(/cannot derive the approved exact cutover transformation/);
  });

  test("produces a syntactically valid Coordinator with one helper boundary from b71", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const restriction = growthPathAICutoverExceptionRestrictions[2];
    const path = restriction.split("::", 1)[0];
    const baseline = execFileSync("git", ["show", foundation + ":" + path], { cwd: process.cwd(), encoding: "utf8" });
    const approved = approvedGrowthPathAICutoverSource(restriction, baseline)!;
    const expectedBoundary = "        ])\n    }\n\n    private static func positioningSession";

    expect(approved).toContain(expectedBoundary);
    expect(approved).not.toContain("        ])\n    }\n    }\n\n    private static func positioningSession");
    expect(() => execFileSync("xcrun", ["swiftc", "-frontend", "-parse", "-"], {
      input: approved, encoding: "utf8",
    })).not.toThrow();
  });

  test("requires the reducer to validate canonical audit identity and roadmap-bound parsed candidate", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const restriction = growthPathAICutoverExceptionRestrictions[3];
    const path = restriction.split("::", 1)[0];
    const baseline = execFileSync("git", ["show", foundation + ":" + path], { cwd: process.cwd(), encoding: "utf8" });
    const approved = approvedGrowthPathAICutoverSource(restriction, baseline)!;

    for (const token of [
      "guard let request, validateInstallRoadmapGenerationAudit(",
      "exactKeys(object, expected: generationAuditKeys)",
      "validationResultKeys", "generationId", "request.requestId",
      "expectedGoalAnalysisCandidate", "roadmapVersion.snapshot", "PlanningMockResponsibility.goalAnalysis.rawValue",
      "isNonNegativeInteger", "hasVisibleText", "isDefaultIgnorable",
    ]) expect(approved).toContain(token);
    const attacks: Array<[string, string, string]> = [
      ["extra top-level key", '"startedAt", "completedAt", "latencyMs", "status",', '"startedAt", "completedAt", "latencyMs", "status", "extra",'],
      ["extra nested key", '"ok", "errors", "knowledgeVersion", "generationId"', '"ok", "errors", "knowledgeVersion", "generationId", "extra"'],
      ["missing generationId", '"ok", "errors", "knowledgeVersion", "generationId"', '"ok", "errors", "knowledgeVersion"'],
      ["stale generationId", 'string(validationResult, "generationId") == request.requestId', 'string(validationResult, "generationId") == "stale"'],
      ["stale fingerprint", 'string(object, "requestFingerprint") == request.requestFingerprint', 'string(object, "requestFingerprint") == "stale"'],
      ["stale goal", 'string(object, "goalId") == goal.id', 'string(object, "goalId") == "stale"'],
      ["stale target", 'string(object, "targetId") == roadmapVersion.id', 'string(object, "targetId") == "stale"'],
      ["candidate field drift", '"successDefinition": .string(goal.successDefinition),', '"successDefinition": .string("drift"),'],
      ["candidate stage drift", '"order": .number(Double(stage.order)),', '"order": .number(Double(stage.order + 1)),'],
      ["negative latency", 'return value.isFinite && value >= 0 && value.rounded(.towardZero) == value', 'return value.isFinite && value >= -1 && value.rounded(.towardZero) == value'],
      ["fractional latency", 'return value.isFinite && value >= 0 && value.rounded(.towardZero) == value', 'return value.isFinite && value >= 0'],
      ["validation failure", 'boolean(validationResult, "ok") == true', 'boolean(validationResult, "ok") == false'],
    ];
    for (const [, before, after] of attacks) {
      const source = approved.replace(before, after);
      expect(source).not.toBe(approved);
      expect(validateFreezeExceptionRestriction(restriction, { baseline, current: source })).toMatch(
        /changed bytes outside the approved exact cutover transformation/,
      );
    }
    for (const field of ["model", "promptVersion", "rawResponse", "startedAt", "completedAt"]) {
      expect(approved).toContain(`visibleString(object, "${field}")`);
    }
    expect(approved).toContain('string(object, "outputSchemaVersion") == "1.0.0"');
    expect(approved).toContain('string(validationResult, "knowledgeVersion") == "1.0.0"');
    expect(approved).toContain("providerRequestIDIsNilOrVisible(object)");
    expect(approved).toContain("case let .installRoadmap(goal, roadmapVersion, roadmap, stages, generationAudit):");
    expect(() => execFileSync("xcrun", ["swiftc", "-frontend", "-parse", "-"], {
      input: approved, encoding: "utf8",
    })).not.toThrow();
  });

  test("governs one canonical roadmap mutation equivalent to the frozen goal-analysis contract", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const restriction = growthPathAICutoverExceptionRestrictions[3];
    const path = restriction.split("::", 1)[0];
    const baseline = execFileSync("git", ["show", `${foundation}:${path}`], { cwd: process.cwd(), encoding: "utf8" });
    const approved = approvedGrowthPathAICutoverSource(restriction, baseline)!;

    for (const token of [
      "aggregate: aggregate,",
      "validateInstallRoadmapComponents(",
      'goal.schemaVersion == aggregate.goal.schemaVersion',
      'goal.entityVersion == aggregate.goal.entityVersion',
      'goal.createdAt == aggregate.goal.createdAt',
      'goal.originalText == aggregate.goal.originalText',
      '"originalText": .string(goal.originalText)',
      'goal.updatedAt == occurredAt',
      'goal.deadline == aggregate.goal.deadline',
      'goal.optionalContext == aggregate.goal.optionalContext',
      'goal.status == .analyzing',
      'goal.activeRoadmapVersionId == nil',
      'let expectedVersionID = "roadmap-version:\\(goal.id):1"',
      "roadmapVersion.id == expectedVersionID",
      'let expectedRoadmapID = "roadmap:\\(goal.id)"',
      "roadmap.id == expectedRoadmapID",
      'roadmapVersion.changeReason == "initial_mock_generation"',
      'roadmapVersion.creationSource == "mock_fixture"',
      "roadmapVersion.parentVersionId == nil",
      "roadmapVersion.confirmedAt == nil",
      "roadmapVersion.isActive",
      "roadmap.status == .ready",
      "roadmap.tracks.isEmpty",
      "roadmap.loop == nil",
      "roadmap.activeStageId == nil",
      "exactKeys(roadmapVersion.snapshot, expected: snapshotKeys)",
      "validateCanonicalStages(",
      "validateCanonicalSummaryPath(",
      "isFiniteUnitInterval(roadmap.confidence)",
      "(3...8).contains(stages.count)",
      "(3...6).contains(summaries.count)",
      "stage.entryEvidence.isEmpty",
      "stage.completionEvidence.isEmpty",
      "stageIds.isSuperset(of: Set(stage.dependencyIds))",
      "stageIds.isSuperset(of: Set(stage.parallelStageIds))",
      "stageIds.isSuperset(of: Set(sourceStageIds))",
      "stages.map(\\.order).sorted() == Array(1...stages.count)",
      "summaries.compactMap(summaryOrder).sorted() == Array(1...summaries.count)",
      "roadmap.confidence < 0.6 && roadmap.warnings.isEmpty",
    ]) expect(approved).toContain(token);

    const attacks: Array<[string, string, string]> = [
      ["empty candidate text", "[goal.originalText, goal.normalizedText, goal.successDefinition].allSatisfy(hasVisibleText)", "true"],
      ["synchronized original-goal substitution", "goal.originalText == aggregate.goal.originalText", "goal.originalText != aggregate.goal.originalText"],
      ["empty stage text", "stage.id, stage.title, stage.summary, stage.stateBefore,", "stage.id, \"\", stage.summary, stage.stateBefore,"],
      ["empty summary text", "[id, title, summaryText].allSatisfy(hasVisibleText)", "true"],
      ["two stages", "(3...8).contains(stages.count)", "(2...8).contains(stages.count)"],
      ["nine stages", "(3...8).contains(stages.count)", "(3...9).contains(stages.count)"],
      ["two summaries", "(3...6).contains(summaries.count)", "(2...6).contains(summaries.count)"],
      ["seven summaries", "(3...6).contains(summaries.count)", "(3...7).contains(summaries.count)"],
      ["NaN confidence", "isFiniteUnitInterval(roadmap.confidence)", "roadmap.confidence.isNaN"],
      ["infinite confidence", "value.isFinite && (0...1).contains(value)", "value == .infinity || (0...1).contains(value)"],
      ["out-of-range confidence", "(0...1).contains(value)", "(-1...2).contains(value)"],
      ["dangling dependency", "stageIds.isSuperset(of: Set(stage.dependencyIds))", "true"],
      ["dangling parallel reference", "stageIds.isSuperset(of: Set(stage.parallelStageIds))", "true"],
      ["dangling summary reference", "stageIds.isSuperset(of: Set(sourceStageIds))", "true"],
      ["empty entry evidence", "!stage.entryEvidence.isEmpty", "true"],
      ["empty completion evidence", "!stage.completionEvidence.isEmpty", "true"],
      ["bad stage order", "stages.map(\\.order).sorted() == Array(1...stages.count)", "true"],
      ["bad summary order", "summaries.compactMap(summaryOrder).sorted() == Array(1...summaries.count)", "true"],
      ["bad entity version", "roadmap.entityVersion == 1", "roadmap.entityVersion >= 1"],
      ["bad goal version", "goal.entityVersion == aggregate.goal.entityVersion", "goal.entityVersion >= aggregate.goal.entityVersion"],
      ["bad roadmap-version version", "roadmapVersion.entityVersion == 1", "roadmapVersion.entityVersion >= 1"],
      ["bad stage version", "stage.entityVersion == 1", "stage.entityVersion >= 1"],
      ["bad roadmap status", "roadmap.status == .ready", "roadmap.status != .failed"],
      ["bad goal status", "goal.status == .analyzing", "goal.status != .completed"],
      ["bad stage status", "stage.status == .upcoming", "stage.status != .skipped"],
      ["snapshot extra field", "exactKeys(roadmapVersion.snapshot, expected: snapshotKeys)", "roadmapVersion.snapshot.keys.count >= snapshotKeys.count"],
      ["arbitrary knowledge version", 'string(validationResult, "knowledgeVersion") == "1.0.0"', 'visibleString(validationResult, "knowledgeVersion")'],
      ["arbitrary output version", 'string(object, "outputSchemaVersion") == "1.0.0"', 'visibleString(object, "outputSchemaVersion")'],
    ];
    for (const [name, before, after] of attacks) {
      const attacked = approved.replace(before, after);
      expect(attacked, name).not.toBe(approved);
      expect(validateFreezeExceptionRestriction(restriction, { baseline, current: attacked }), name).toMatch(
        /changed bytes outside the approved exact cutover transformation/,
      );
    }
    expect(() => execFileSync("xcrun", ["swiftc", "-frontend", "-parse", "-"], {
      input: approved, encoding: "utf8",
    })).not.toThrow();
  });

  test("rejects invisible request identity and infinite audit latency through one final authorization path", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const restriction = growthPathAICutoverExceptionRestrictions[3];
    const path = restriction.split("::", 1)[0];
    const baseline = execFileSync("git", ["show", foundation + ":" + path], { cwd: process.cwd(), encoding: "utf8" });
    const approved = approvedGrowthPathAICutoverSource(restriction, baseline)!;
    const coordinatorRestriction = growthPathAICutoverExceptionRestrictions[2];
    const coordinatorPath = coordinatorRestriction.split("::", 1)[0];
    const coordinatorBaseline = execFileSync("git", ["show", foundation + ":" + coordinatorPath], { cwd: process.cwd(), encoding: "utf8" });
    const approvedCoordinator = approvedGrowthPathAICutoverSource(coordinatorRestriction, coordinatorBaseline)!;
    const gateSource = readFileSync(join(process.cwd(), "scripts/check-milestone-gate.ts"), "utf8");

    expect(approved).toContain("isVisibleIdentifier(request.requestId)");
    expect(approved).toContain("isVisibleIdentifier(request.requestFingerprint)");
    expect(approved).toContain("isVisibleIdentifier(providerRequestId)");
    expect(approved).toContain("scalars.allSatisfy");
    expect(approved).toContain("!CharacterSet.whitespacesAndNewlines.contains(scalar)");
    expect(approved).toContain("!CharacterSet.controlCharacters.contains(scalar)");
    expect(approved).toContain("!isDefaultIgnorable(scalar)");
    expect(approved).toContain("return value.isFinite && value >= 0");
    for (const source of [approved, approvedCoordinator]) {
      expect(source).toContain("CharacterSet.controlCharacters.contains(scalar)");
      expect(source).toContain("scalars.allSatisfy");
    }
    for (const [name, before, after] of [
      ["U+200B requestId", "isVisibleIdentifier(request.requestId)", 'request.requestId == "\\u{200B}"'],
      ["U+200B fingerprint", "isVisibleIdentifier(request.requestFingerprint)", 'request.requestFingerprint == "\\u{200B}"'],
      ["U+0000 requestId", "isVisibleIdentifier(request.requestId)", 'request.requestId == "\\u{0000}"'],
      ["U+0000 fingerprint", "isVisibleIdentifier(request.requestFingerprint)", 'request.requestFingerprint == "\\u{0000}"'],
      ["mixed control requestId", "isVisibleIdentifier(request.requestId)", 'request.requestId == "valid\\u{0000}"'],
      ["mixed control fingerprint", "isVisibleIdentifier(request.requestFingerprint)", 'request.requestFingerprint == "valid\\u{0000}"'],
      ["mixed control provider request ID", "isVisibleIdentifier(providerRequestId)", 'providerRequestId == "valid\\u{0000}"'],
      ["mixed U+034F requestId", "isVisibleIdentifier(request.requestId)", 'request.requestId == "valid\\u{034F}"'],
      ["mixed U+034F fingerprint", "isVisibleIdentifier(request.requestFingerprint)", 'request.requestFingerprint == "valid\\u{034F}"'],
      ["mixed U+034F provider request ID", "isVisibleIdentifier(providerRequestId)", 'providerRequestId == "valid\\u{034F}"'],
      ["mixed U+180B requestId", "isVisibleIdentifier(request.requestId)", 'request.requestId == "valid\\u{180B}"'],
      ["mixed U+180B fingerprint", "isVisibleIdentifier(request.requestFingerprint)", 'request.requestFingerprint == "valid\\u{180B}"'],
      ["mixed U+180B provider request ID", "isVisibleIdentifier(providerRequestId)", 'providerRequestId == "valid\\u{180B}"'],
      ["mixed U+3164 requestId", "isVisibleIdentifier(request.requestId)", 'request.requestId == "valid\\u{3164}"'],
      ["mixed U+3164 fingerprint", "isVisibleIdentifier(request.requestFingerprint)", 'request.requestFingerprint == "valid\\u{3164}"'],
      ["mixed U+3164 provider request ID", "isVisibleIdentifier(providerRequestId)", 'providerRequestId == "valid\\u{3164}"'],
      ["mixed U+FE00 requestId", "isVisibleIdentifier(request.requestId)", 'request.requestId == "valid\\u{FE00}"'],
      ["mixed U+FE00 fingerprint", "isVisibleIdentifier(request.requestFingerprint)", 'request.requestFingerprint == "valid\\u{FE00}"'],
      ["mixed U+FE00 provider request ID", "isVisibleIdentifier(providerRequestId)", 'providerRequestId == "valid\\u{FE00}"'],
      ["mixed U+FFF0 requestId", "isVisibleIdentifier(request.requestId)", 'request.requestId == "valid\\u{FFF0}"'],
      ["mixed U+FFF0 fingerprint", "isVisibleIdentifier(request.requestFingerprint)", 'request.requestFingerprint == "valid\\u{FFF0}"'],
      ["mixed U+FFF0 provider request ID", "isVisibleIdentifier(providerRequestId)", 'providerRequestId == "valid\\u{FFF0}"'],
      ["mixed whitespace requestId", "isVisibleIdentifier(request.requestId)", 'request.requestId == "valid id"'],
      ["mixed whitespace fingerprint", "isVisibleIdentifier(request.requestFingerprint)", 'request.requestFingerprint == "valid fingerprint"'],
      ["mixed whitespace provider request ID", "isVisibleIdentifier(providerRequestId)", 'providerRequestId == "valid provider request"'],
      ["positive infinity latency", "value.isFinite && value >= 0", "value == .infinity || value >= 0"],
    ] as const) {
      const attacked = approved.replace(before, after);
      expect(attacked, name).not.toBe(approved);
      expect(validateFreezeExceptionRestriction(restriction, { baseline, current: attacked }), name).toMatch(
        /changed bytes outside the approved exact cutover transformation/,
      );
    }
    const controlAuditAttack = approvedCoordinator.replace(
      "Self.hasVisibleText($0)",
      '$0 == "valid\\u{0000}"',
    );
    expect(controlAuditAttack).not.toBe(approvedCoordinator);
    expect(validateFreezeExceptionRestriction(coordinatorRestriction, {
      baseline: coordinatorBaseline, current: controlAuditAttack,
    })).toMatch(/changed bytes outside the approved exact cutover transformation/);
    expect(gateSource.match(/function reducerAuditReplacements\(/g)).toHaveLength(1);
    expect(gateSource.match(/const coordinatorAtomicAuditAfter\s*=/g)).toHaveLength(1);
    expect(gateSource).not.toContain("finalReducerAuditReplacements");
    expect(gateSource).not.toContain("finalCoordinatorAtomicAuditAfter");
    expect(gateSource).not.toContain("void reducerAuditReplacements");
    expect(gateSource).not.toContain("void coordinatorAtomicAuditAfter");
  });

  test("rejects the d265-shaped noncanonical audit and incomplete parsed candidate", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const restriction = growthPathAICutoverExceptionRestrictions[2];
    const path = restriction.split("::", 1)[0];
    const baseline = execFileSync("git", ["show", foundation + ":" + path], { cwd: process.cwd(), encoding: "utf8" });
    const approved = approvedGrowthPathAICutoverSource(restriction, baseline)!;
    const d265Shaped = approved
      .replace('            "knowledgeVersion": .string(audit.knowledgeVersion),\n', "")
      .replace('                "knowledgeVersion": .string(audit.knowledgeVersion),\n', "")
      .replace('            "responsibility": .string(PlanningMockResponsibility.goalAnalysis.rawValue),\n', '            "responsibility": .string(PlanningMockResponsibility.goalAnalysis.rawValue),\n            "generationId": .string(request.requestId),\n            "knowledgeVersion": .string(audit.knowledgeVersion),\n')
      .replace('            "responsibility": .string(PlanningMockResponsibility.goalAnalysis.rawValue),\n            "originalText"', '            "originalText"');
    const d265AuditBody = swiftFunctionBody(d265Shaped, "generationAuditJSON", "goalAnalysisCandidateJSON");
    const d265CandidateBody = swiftFunctionBody(d265Shaped, "goalAnalysisCandidateJSON", "positioningSession");

    expect(directSwiftObjectKeys(d265AuditBody)).toEqual(expect.arrayContaining([
      "generationId", "knowledgeVersion",
    ]));
    expect(directSwiftObjectKeys(d265CandidateBody)).not.toContain("responsibility");
    expect(validateFreezeExceptionRestriction(restriction, { baseline, current: d265Shaped })).toMatch(
      /changed bytes outside the approved exact cutover transformation/,
    );
  });

  test("permits only the explicit goal-analysis mock audit and atomic reducer append", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const adapterRestriction = growthPathAICutoverExceptionRestrictions[1];
    const reducerRestriction = growthPathAICutoverExceptionRestrictions[3];
    for (const restriction of [adapterRestriction, reducerRestriction]) {
      const path = restriction.split("::", 1)[0];
      const baseline = execFileSync("git", ["show", foundation + ":" + path], { cwd: process.cwd(), encoding: "utf8" });
      const approved = approvedGrowthPathAICutoverSource(restriction, baseline)!;
      expect(validateFreezeExceptionRestriction(restriction, { baseline, current: approved })).toBeUndefined();
      if (restriction === adapterRestriction) {
        expect(validateFreezeExceptionRestriction(restriction, { baseline, current: approved.replace("validationErrors: []", "validationErrors: [\"unexpected\"]") })).toMatch(/changed bytes outside the approved exact cutover transformation/);
        expect(approved).toContain("response.responsibility == .goalAnalysis");
        expect(approved).toContain('knowledgeVersion: "1.0.0"');
        expect(approved).not.toContain('knowledgeVersion: "mock-knowledge.v1"');
        expect(approved.match(/knowledgeVersion: "1\.0\.0"/g)).toHaveLength(1);
        expect(approved).toContain("validationSucceeded: true");
        expect(approved).toContain(": nil");
        expect(approved).toContain("responsibility: response.responsibility");
        expect(validateFreezeExceptionRestriction(restriction, {
          baseline,
          current: approved.replace("response.responsibility == .goalAnalysis", "true"),
        })).toMatch(/changed bytes outside the approved exact cutover transformation/);
      } else {
        expect(validateFreezeExceptionRestriction(restriction, { baseline, current: approved.replace("aggregate.aiGenerations + [generationAudit]", "aggregate.aiGenerations") })).toMatch(/changed bytes outside the approved exact cutover transformation/);
        expect(approved).toContain("generationAudit: PlanningJSONValue");
        expect(approved).toContain("aiGenerations: aggregate.aiGenerations + [generationAudit]");
        expect(approved).not.toContain("generationAudit.map");
      }
    }
  });

  test("revokes the historical optional generation-audit cutover sources", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const historical = "51db148c7";
    const restrictions = growthPathAICutoverExceptionRestrictions.slice(1, 4);

    for (const restriction of restrictions) {
      const path = restriction.split("::", 1)[0];
      const baseline = execFileSync("git", ["show", `${foundation}:${path}`], { cwd: process.cwd(), encoding: "utf8" });
      const current = execFileSync("git", ["show", `${historical}:${path}`], { cwd: process.cwd(), encoding: "utf8" });
      expect(validateFreezeExceptionRestriction(restriction, { baseline, current })).toMatch(
        /changed bytes outside the approved exact cutover transformation|must remain byte-identical to baseline/,
      );
    }
  });

  test("marks the prior 86b and 0cde Coordinator or Reducer audit sources Governance RED", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    for (const [historical, restrictions] of [
      ["86b21a1d1", growthPathAICutoverExceptionRestrictions.slice(2, 4)],
      ["0cde5971a", [growthPathAICutoverExceptionRestrictions[3]]],
    ] as const) {
      for (const restriction of restrictions) {
        const path = restriction.split("::", 1)[0];
        const baseline = execFileSync("git", ["show", `${foundation}:${path}`], { cwd: process.cwd(), encoding: "utf8" });
        const current = execFileSync("git", ["show", `${historical}:${path}`], { cwd: process.cwd(), encoding: "utf8" });
        expect(validateFreezeExceptionRestriction(restriction, { baseline, current })).toMatch(
          /changed bytes outside the approved exact cutover transformation/,
        );
      }
    }
  });

  test("permits only the exact named CBP4 cutover next step in frozen regressions", () => {
    const foundation = "b71d892d8141cf6764e7a1d9ab5794cccc3f7c6f";
    const replacements: ReadonlyArray<readonly [string, string, string]> = [
      [
        "tests/kernel/planning-swiftdata-cutover-source-audit.test.ts",
        'expect(allowedNextStep).toBe("- Growth Path AI (CBP4)");',
        'expect(allowedNextStep).toMatch(\n      /^- (?:Growth Path AI \\(CBP4\\)|CBP4-CUTOVER-EX1: Growth Path AI Unique-Entry Cutover \\+ Atomic Generation Audit \\(Freeze Exception\\)|NO_AUTHORIZED_NEXT_MILESTONE \\(M7 locked\\))$/,\n    );\n    expect(allowedNextStep).not.toContain("Feedback (M7)");\n    expect(allowedNextStep).not.toMatch(/^- M7:/);',
      ],
      [
        "tests/kernel/technical-architecture-v1.1.acceptance.test.ts",
        'expect(allowedNextStep).toContain("- Growth Path AI (CBP4)");\n    expect(allowedNextStep).not.toContain("Database Design");\n    expect(allowedNextStep).not.toContain("API Design");\n    expect(allowedNextStep).not.toContain("M7");',
        'expect(allowedNextStep).toMatch(\n      /- (?:Growth Path AI \\(CBP4\\)|CBP4-CUTOVER-EX1: Growth Path AI Unique-Entry Cutover \\+ Atomic Generation Audit \\(Freeze Exception\\)|NO_AUTHORIZED_NEXT_MILESTONE \\(M7 locked\\))/,\n    );\n    expect(allowedNextStep).not.toContain("Database Design");\n    expect(allowedNextStep).not.toContain("API Design");\n    expect(allowedNextStep).not.toContain("Feedback (M7)");\n    expect(allowedNextStep).not.toMatch(/- M7:/);',
      ],
      [
        "tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts",
        'expect(dashboard).toContain("- Growth Path AI (CBP4)");',
        'expect(dashboard).toMatch(\n      /- (?:Growth Path AI \\(CBP4\\)|CBP4-CUTOVER-EX1: Growth Path AI Unique-Entry Cutover \\+ Atomic Generation Audit \\(Freeze Exception\\)|NO_AUTHORIZED_NEXT_MILESTONE \\(M7 locked\\))/,\n    );\n    expect(dashboard).not.toContain("Feedback (M7)");',
      ],
    ];

    for (const [path, before, after] of replacements) {
      const restriction = `${path}::cbp4-cutover-next-step-only`;
      const baseline = execFileSync("git", ["show", `${foundation}:${path}`], { cwd: process.cwd(), encoding: "utf8" });
      const approved = baseline.replace(before, after);
      expect(validateFreezeExceptionRestriction(restriction, { baseline, current: approved })).toBeUndefined();
      expect(validateFreezeExceptionRestriction(restriction, {
        baseline,
        current: approved.replace("Atomic Generation Audit", "another exception"),
      })).toMatch(/forbidden cutover expansion/);
    }
  });

  test.each([
    ["missing", "# RMP Roadmap\n## CBP4: Growth Path AI\nStatus: Current"],
    ["empty", ""],
    ["not byte zero", `\n${freezeExceptionRoadmap()}`],
    ["invalid JSON", `${freezeExceptionMachineRecord().slice(0, -1)}\n# RMP Roadmap`],
    ["duplicate key", freezeExceptionRoadmap().replace('"id":"CBP2-EX1"', '"id":"CBP2-EX1","id":"CBP2-EX1"')],
    ["extra key", freezeExceptionRoadmap().replace('"restrictionsHash":', '"extra":true,"restrictionsHash":')],
    ["wrong type", freezeExceptionRoadmap().replace('"parent":"CBP2"', '"parent":2')],
    ["wrong baseline", freezeExceptionRoadmap().replace("18587768ebc0a9805ee8af4941de72523ad1b720", "deadbeef")],
    ["wrong scope hash", freezeExceptionRoadmap().replace(/"scopeHash":"[a-f0-9]+"/, '"scopeHash":"deadbeef"')],
    ["wrong restrictions hash", freezeExceptionRoadmap().replace(/"restrictionsHash":"[a-f0-9]+"/, '"restrictionsHash":"deadbeef"')],
    ["illegal status", freezeExceptionRoadmap().replace('"status":"Current"', '"status":"Invalid"')],
  ])("fails closed for a %s machine record", (_name, roadmap) => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), roadmap);
    expect(parseFreezeExceptionSections(roadmap)).toEqual([]);
    expect(inferCurrentMilestone(root)).toBe("CBP2-EX1");
    expect(checkMilestoneGate("CBP4", {
      cwd: root, changedPaths: [], runCommands: false, writeDashboard: false,
    }).gate).toBe("LOCKED");
  });

  test.each(["<!--", "```", "<pre>", "<div>", "<![CDATA[", "<?governance", "<script>", "<style>"])(
    "fails closed when a second machine marker appears inside %s text",
    (wrapper) => {
      const root = makeRepo();
      const roadmap = `${freezeExceptionRoadmap()}\n${wrapper}\n${freezeExceptionMachineRecord()}`;
      writeFileSync(join(root, "docs/RMP-Roadmap.md"), roadmap);
      expect(parseFreezeExceptionSections(roadmap)).toEqual([]);
      expect(inferCurrentMilestone(root)).toBe("CBP2-EX1");
    },
  );

  test.each([
    ["tab", "\t"],
    ["no whitespace", ""],
    ["non-breaking space", "\u00a0"],
  ])("fails closed when a second machine marker uses %s after the colon", (_name, separator) => {
    const root = makeRepo();
    const roadmap = `${freezeExceptionRoadmap()}\nRMP-Freeze-Exception-V1:${separator}{}`;
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), roadmap);
    expect(parseFreezeExceptionSections(roadmap)).toEqual([]);
    expect(inferCurrentMilestone(root)).toBe("CBP2-EX1");
  });

  test("a Current approved exception overrides CBP4 and renders seven MDS columns", () => {
    const exception = swiftDataException();
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
      milestoneResult("CBP2", "GREEN"),
      milestoneResult("CBP3", "GREEN"),
      milestoneResult("CBP2-EX1", "YELLOW"),
    ], exception);

    expect(dashboard).toContain("| Milestone | Library | Contract | Engine | Unit | Integration | Review | Freeze | Gate |");
    expect(dashboard).toContain("| CBP2-EX1 | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | 🟡 |");
    expect(dashboard).toContain("- CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration (Freeze Exception)");
    expect(dashboard).not.toContain("- Growth Path AI (CBP4)");
  });

  test("an invalid or unapproved exception keeps CBP4 locked behind the repair entry", () => {
    const invalid = { ...swiftDataException(), scope: ["mylifeos/**"] };
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
      milestoneResult("CBP2", "GREEN"),
      milestoneResult("CBP3", "GREEN"),
    ], invalid);

    expect(dashboard).toContain("- CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration (Freeze Exception)");
    expect(dashboard).not.toContain("- Growth Path AI (CBP4)");
  });

  test("a Frozen GREEN exception result restores CBP4", () => {
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
      milestoneResult("CBP2", "GREEN"),
      milestoneResult("CBP3", "GREEN"),
      milestoneResult("CBP2-EX1", "GREEN"),
    ], swiftDataException("Frozen"));

    expect(dashboard).toContain("- Growth Path AI (CBP4)");
    expect(dashboard).not.toContain("CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration");
  });

  test("does not re-audit a frozen exception against later unrelated architecture paths", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    completeFreezeExceptionArtifacts(root);
    symlinkSync(join(process.cwd(), "node_modules"), join(root, "node_modules"));

    const result = checkMilestoneGate("CBP4", {
      cwd: root,
      changedPaths: ["docs/PersonalEvolutionArchitecture.md"],
      runCommands: true,
      writeDashboard: false,
    });

    expect(result.gate).toBe("YELLOW");
    expect(result.failedItems.some((item) => item.startsWith("Governance:"))).toBe(false);
    expect(checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: ["docs/PersonalEvolutionArchitecture.md"],
      runCommands: true,
      writeDashboard: false,
    }).gate).toBe("GREEN");
  }, 15_000);

  test("generic inference evaluates the approved Current exception and returns to registered CBP4 after Freeze", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Current"));
    expect(inferCurrentMilestone(root)).toBe("CBP2-EX1");
    expect(() => checkMilestoneGate("CBP2-EX1", {
      cwd: root, runCommands: false, writeDashboard: false,
    })).not.toThrow();

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    expect(inferCurrentMilestone(root)).toBe("CBP2-EX1");
    const cbp4 = checkMilestoneGate("CBP4", {
      cwd: root, runCommands: false, writeDashboard: false,
    });
    expect(cbp4.gate).toBe("LOCKED");

    completeFreezeExceptionArtifacts(root);
    symlinkSync(join(process.cwd(), "node_modules"), join(root, "node_modules"));
    expect(inferCurrentMilestone(root, { changedPaths: [], runCommands: false })).toBe("CBP2-EX1");
    expect(inferCurrentMilestone(root, { changedPaths: [], runCommands: true })).toBe("CBP4");
    expect(checkMilestoneGate("CBP4", {
      cwd: root, changedPaths: [], runCommands: false, writeDashboard: false,
    }).gate).toBe("LOCKED");
  }, 15_000);

  test("keeps Frozen CBP4 locked only when later changes touch protected CBP2-EX1 scope", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    completeFreezeExceptionArtifacts(root);
    symlinkSync(join(process.cwd(), "node_modules"), join(root, "node_modules"));
    const frozenPath = "src/core/planning-swiftdata-engine/planning-swiftdata-engine.ts";

    const unrelated = checkMilestoneGate("CBP4", {
      cwd: root, changedPaths: ["outside.txt"], runCommands: true, writeDashboard: false,
    });
    expect(unrelated.gate).toBe("YELLOW");
    expect(inferCurrentMilestone(root, {
      changedPaths: ["outside.txt"], runCommands: true,
    })).toBe("CBP4");
    expect(unrelated.failedItems).not.toContain(
      "Governance: frozen CBP2-EX1 path changed after freeze: outside.txt",
    );

    const protectedChange = checkMilestoneGate("CBP4", {
      cwd: root,
      changedPaths: [frozenPath],
      runCommands: true,
      writeDashboard: false,
    });
    expect(protectedChange.gate).toBe("LOCKED");
    expect(protectedChange.failedItems).toContain(
      `Governance: frozen CBP2-EX1 path changed after freeze: ${frozenPath}`,
    );
    const explicitFrozenGate = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [frozenPath],
      runCommands: true,
      writeDashboard: false,
    });
    expect(explicitFrozenGate.gate).toBe("YELLOW");
    expect(explicitFrozenGate.failedItems).toContain(
      `Governance: frozen CBP2-EX1 path changed after freeze: ${frozenPath}`,
    );
    expect(inferCurrentMilestone(root, {
      changedPaths: [frozenPath], runCommands: true,
    })).toBe("CBP2-EX1");
  }, 30_000);

  test("accepts a CBP2 frozen-path overlap owned by the later Frozen CBP4 cutover exception", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), growthPathAICutoverRoadmap("Frozen"));
    const successorOwnedPath = "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift";

    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [successorOwnedPath],
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems).not.toContain(
      `Governance: frozen CBP2-EX1 path changed after freeze: ${successorOwnedPath}`,
    );
  });

  test("keeps Frozen CBP4 locked when an exception test fails", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    completeFreezeExceptionArtifacts(root, true);
    symlinkSync(join(process.cwd(), "node_modules"), join(root, "node_modules"));

    const result = checkMilestoneGate("CBP4", {
      cwd: root, changedPaths: [], runCommands: true, writeDashboard: false,
    });
    expect(result.gate).toBe("LOCKED");
  }, 15_000);

  test("keeps standalone Frozen YELLOW rendering on the exception repair entry", () => {
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
      milestoneResult("CBP2", "GREEN"),
      milestoneResult("CBP3", "GREEN"),
      milestoneResult("CBP2-EX1", "YELLOW"),
      milestoneResult("CBP4", "LOCKED"),
    ], swiftDataException("Frozen"));

    expect(dashboard).toContain("- CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration (Freeze Exception)");
    expect(dashboard).not.toContain("- Growth Path AI (CBP4)");
  });

  test.each(["CBP2", "CBP3"])("keeps %s Dashboard stable behind an incomplete Frozen exception", (milestone) => {
    const root = makeDashboardRepo("Frozen");
    checkMilestoneGate(milestone, {
      cwd: root, changedPaths: [], runCommands: false, writeDashboard: true,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");
    expect(dashboard).toContain("| CBP2-EX1 |");
    expect(dashboard).toContain("| CBP4 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
    expect(dashboard).toContain("- CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration (Freeze Exception)");
  });

  test("allows exact and glob-scoped changed paths but rejects an out-of-scope path", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());

    const allowed = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [
        "docs/RMP-Roadmap.md",
        "src/core/planning-swiftdata-contract/nested/schema.ts",
        "tests/kernel/planning-swiftdata-source-audit.test.ts",
      ],
      runCommands: false,
      writeDashboard: false,
    });
    expect(allowed.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([]);

    const rejected = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: ["mylifeos/mylifeos/Views/ActionPageLayout.swift"],
      runCommands: false,
      writeDashboard: false,
    });
    expect(rejected.gate).toBe("YELLOW");
    expect(rejected.failedItems).toContain(
      "Governance: changed path is outside CBP2-EX1 scope: mylifeos/mylifeos/Views/ActionPageLayout.swift",
    );
  });

  test("authorizes only the existing legacy Planning test harness paths", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());

    expect(planningSwiftDataExceptionScope).toEqual(expect.arrayContaining([...legacyPlanningHarnessPaths]));
    expect(planningSwiftDataExceptionScope).not.toEqual(expect.arrayContaining([
      "scripts/run-planning-legacy-*.sh",
      "scripts/test-planning-legacy-*.swift",
    ]));
    expect(freezeExceptionMachineRecord()).toContain(`"scopeHash":"${planningContainerScopeHash}"`);

    const allowed = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [...legacyPlanningHarnessPaths],
      runCommands: false,
      writeDashboard: true,
    });
    expect(allowed.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([]);
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");
    for (const path of legacyPlanningHarnessPaths) {
      expect(dashboard).toContain(`- ${path}`);
    }

    for (const nearMiss of [
      "scripts/run-planning-legacy.sh",
      "scripts/run-planning-legacy-file-source.ts",
      "scripts/test-planning-legacy.swift",
      "scripts/test-planning-persistence-bootstrap.sh",
      "scripts/test-planning-persistence-bootstrap.swift.bak",
      "scripts/run-planning-legacy-new-harness.sh",
      "scripts/test-planning-legacy-new-harness.swift",
      "scripts/unrelated-planning-test.sh",
    ]) {
      const rejected = checkMilestoneGate("CBP2-EX1", {
        cwd: root,
        changedPaths: [nearMiss],
        runCommands: false,
        writeDashboard: false,
      });
      expect(rejected.failedItems).toContain(
        `Governance: changed path is outside CBP2-EX1 scope: ${nearMiss}`,
      );
    }
  });

  test("authorizes only the exact Planning mock-flow architecture acceptance path", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());

    const allowed = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [planningMockFlowArchitectureAcceptancePath],
      runCommands: false,
      writeDashboard: false,
    });
    expect(allowed.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([]);

    for (const nearMiss of [
      "tests/kernel/planning-mock-flow-architecture.test.ts",
      "tests/kernel/planning-mock-flow-architecture.acceptance.test.ts.bak",
      "tests/kernel/planning-mock-flow-new-architecture.acceptance.test.ts",
    ]) {
      const rejected = checkMilestoneGate("CBP2-EX1", {
        cwd: root,
        changedPaths: [nearMiss],
        runCommands: false,
        writeDashboard: false,
      });
      expect(rejected.failedItems).toContain(
        `Governance: changed path is outside CBP2-EX1 scope: ${nearMiss}`,
      );
    }
  });

  test("authorizes only the exact Planning mock-flow container path", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());

    expect(planningSwiftDataExceptionScope).toContain(planningMockFlowContainerPath);

    const allowed = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [planningMockFlowContainerPath],
      restrictionSources: {
        [planningMockFlowContainerRestriction]: {
          baseline: planningMockFlowContainerBaselineFixture,
          current: planningMockFlowContainerApprovedFixture,
        },
      },
      runCommands: false,
      writeDashboard: false,
    });
    expect(allowed.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([]);

    for (const nearMiss of [
      "mylifeos/mylifeos/Views/PlanningMockFlow/**",
      "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift.bak",
      "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowScreen.swift",
    ]) {
      const rejected = checkMilestoneGate("CBP2-EX1", {
        cwd: root,
        changedPaths: [nearMiss],
        runCommands: false,
        writeDashboard: false,
      });
      expect(rejected.failedItems).toContain(
        `Governance: changed path is outside CBP2-EX1 scope: ${nearMiss}`,
      );
    }
  });

  test.each([
    {
      name: "exact preloaded resume seam",
      current: planningMockFlowContainerApprovedFixture,
      allowed: true,
    },
    {
      name: "byte-identical baseline",
      current: planningMockFlowContainerBaselineFixture,
      allowed: true,
    },
    {
      name: "default automatic resume disabled",
      current: planningMockFlowContainerApprovedFixture.replace(
        "self.resumeLatestOnAppear = true",
        "self.resumeLatestOnAppear = false",
      ),
      allowed: false,
    },
    {
      name: "send behavior modified",
      current: planningMockFlowContainerApprovedFixture.replace(
        "await coordinator.resumeLatest()",
        "send(.retryActiveRequest, payload: .object([:]))",
      ),
      allowed: false,
    },
    {
      name: "unrelated body appended",
      current: `${planningMockFlowContainerApprovedFixture}\nprivate func unrelatedWriter() {}`,
      allowed: false,
    },
    { name: "deleted container", current: undefined, allowed: false },
  ])("enforces Planning container restriction for $name", ({ current, allowed }) => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [planningMockFlowContainerPath],
      restrictionSources: {
        [planningMockFlowContainerRestriction]: {
          baseline: planningMockFlowContainerBaselineFixture,
          current,
        },
      },
      runCommands: false,
      writeDashboard: false,
    });
    const governanceFailures = result.failedItems.filter((item) => item.startsWith("Governance: restriction"));

    expect(planningSwiftDataExceptionRestrictions).toContain(planningMockFlowContainerRestriction);
    expect(governanceFailures.length === 0).toBe(allowed);
  });

  test("accepts the real repository Planning container at its foundation baseline", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    const baseline = execFileSync(
      "git",
      ["show", `18587768ebc0a9805ee8af4941de72523ad1b720:${planningMockFlowContainerPath}`],
      { cwd: process.cwd(), encoding: "utf8" },
    );
    const current = readFileSync(join(process.cwd(), planningMockFlowContainerPath), "utf8");
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [planningMockFlowContainerPath],
      restrictionSources: {
        [planningMockFlowContainerRestriction]: { baseline, current },
      },
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.failedItems.filter((item) => item.startsWith("Governance: restriction"))).toEqual([]);
  });

  test.each([
    "/Volumes/SSD/MyProjects/my-life-os-planning-data/docs/RMP-Roadmap.md",
    "../my-life-os-planning-data/docs/RMP-Roadmap.md",
    "docs/RMP-Roadmap.md ",
    "docs/RMP-Roadmap.md\n",
  ])("rejects unsafe changed path %s instead of normalizing it into scope", (changedPath) => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [changedPath],
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.gate).toBe("YELLOW");
    expect(result.failedItems.some((item) => item.includes("unsafe changed path"))).toBe(true);
  });

  test("collects tracked and real untracked Git changes from an injected baseline", () => {
    const root = join(tmpdir(), `rmp-changes-${Date.now()}-${Math.random().toString(16).slice(2)}`);
    mkdirSync(root, { recursive: true });
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    writeFileSync(join(root, "tracked.txt"), "baseline\n");
    execFileSync("git", ["add", "tracked.txt"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "baseline"], { cwd: root });
    const baseline = execFileSync("git", ["rev-parse", "HEAD"], { cwd: root, encoding: "utf8" }).trim();
    writeFileSync(join(root, "tracked.txt"), "changed\n");
    writeFileSync(join(root, "untracked \n"), "new\n");

    expect(collectChangedPaths(root, baseline).sort()).toEqual(["tracked.txt", "untracked \n"]);
  });

  test("preserves and rejects a real POSIX filename containing a backslash", () => {
    const gitRoot = join(tmpdir(), `rmp-backslash-${Date.now()}-${Math.random().toString(16).slice(2)}`);
    mkdirSync(gitRoot, { recursive: true });
    execFileSync("git", ["init", "-q"], { cwd: gitRoot });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: gitRoot });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: gitRoot });
    writeFileSync(join(gitRoot, "baseline.txt"), "baseline\n");
    execFileSync("git", ["add", "baseline.txt"], { cwd: gitRoot });
    execFileSync("git", ["commit", "-qm", "baseline"], { cwd: gitRoot });
    const baseline = execFileSync("git", ["rev-parse", "HEAD"], { cwd: gitRoot, encoding: "utf8" }).trim();
    writeFileSync(join(gitRoot, "docs\\RMP-Roadmap.md"), "new\n");
    const changedPaths = collectChangedPaths(gitRoot, baseline);
    expect(changedPaths).toContain("docs\\RMP-Roadmap.md");

    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root, changedPaths, runCommands: false, writeDashboard: false,
    });
    expect(result.failedItems).toContain("Governance: unsafe changed path: docs\\RMP-Roadmap.md");
  });

  test("collects both sides of a rename so an out-of-scope source cannot disappear", () => {
    const root = join(tmpdir(), `rmp-rename-${Date.now()}-${Math.random().toString(16).slice(2)}`);
    mkdirSync(join(root, "docs"), { recursive: true });
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    writeFileSync(join(root, "outside.txt"), "baseline\n");
    execFileSync("git", ["add", "outside.txt"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "baseline"], { cwd: root });
    const baseline = execFileSync("git", ["rev-parse", "HEAD"], { cwd: root, encoding: "utf8" }).trim();
    execFileSync("git", ["mv", "outside.txt", "docs/RMP-Roadmap.md"], { cwd: root });

    expect(collectChangedPaths(root, baseline).sort()).toEqual(["docs/RMP-Roadmap.md", "outside.txt"]);
  });

  test("anchors changed paths to the latest commit that changed the byte-zero machine record", () => {
    const root = makeRepo();
    mkdirSync(join(root, "scripts"), { recursive: true });
    writeFileSync(join(root, "scripts/check-milestone-gate.ts"), "export const gate = 1;\n");
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "before authorization"], { cwd: root });

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize exception"], { cwd: root });
    const authorizationBaseline = execFileSync("git", ["rev-parse", "HEAD"], {
      cwd: root, encoding: "utf8",
    }).trim();
    expect(discoverAuthorizationBaseline(root)).toBe(authorizationBaseline);

    writeFileSync(
      join(root, "docs/RMP-Roadmap.md"),
      `${freezeExceptionRoadmap()}\nRMP-Freeze-Exception-V1: marker-like prose is not byte-zero authorization.\n`,
    );
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "edit roadmap prose"], { cwd: root });
    expect(discoverAuthorizationBaseline(root)).toBe(authorizationBaseline);

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), `${freezeExceptionRoadmap()}\nOrdinary prose only.\n`);
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "remove marker-like prose"], { cwd: root });
    expect(discoverAuthorizationBaseline(root)).toBe(authorizationBaseline);

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "reauthorize exception"], { cwd: root });
    const reauthorizationBaseline = execFileSync("git", ["rev-parse", "HEAD"], {
      cwd: root, encoding: "utf8",
    }).trim();
    expect(discoverAuthorizationBaseline(root)).toBe(reauthorizationBaseline);

    writeFileSync(join(root, "scripts/check-milestone-gate.ts"), "export const gate = 2;\n");
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root, runCommands: false, writeDashboard: true,
    });
    expect(result.failedItems).toContain(
      "Governance: cannot compare Git changes with baseline 5a1d7ae77630de23051a69e5cae2f968037dad35",
    );
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");
    expect(dashboard).toContain(`- Authorization Baseline: ${reauthorizationBaseline}`);
    expect(dashboard).toContain("- Foundation Baseline: 18587768ebc0a9805ee8af4941de72523ad1b720");
  });

  test("does not advance authorization at a merge when any parent already has the byte-zero record", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "before authorization"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize current record"], { cwd: root });
    const currentAuthorization = execFileSync("git", ["rev-parse", "HEAD"], {
      cwd: root, encoding: "utf8",
    }).trim();

    execFileSync("git", ["switch", "-qc", "record-parent"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize frozen record"], { cwd: root });
    const frozenAuthorization = execFileSync("git", ["rev-parse", "HEAD"], {
      cwd: root, encoding: "utf8",
    }).trim();

    execFileSync("git", ["switch", "-qc", "other-parent", currentAuthorization], { cwd: root });
    writeFileSync(join(root, "ordinary.txt"), "unrelated parent\n");
    execFileSync("git", ["add", "ordinary.txt"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "other parent"], { cwd: root });
    execFileSync("git", ["merge", "--no-ff", "-qm", "merge record parent", "record-parent"], { cwd: root });

    expect(readFileSync(join(root, "docs/RMP-Roadmap.md"), "utf8")).toBe(freezeExceptionRoadmap("Frozen"));
    expect(discoverAuthorizationBaseline(root)).toBe(frozenAuthorization);
  });

  test("fails closed on a malformed byte-zero change and accepts an explicit valid revert", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize exception"], { cwd: root });

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), "RMP-Freeze-Exception-V1: malformed\n# RMP Roadmap\n");
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "malform authorization"], { cwd: root });
    const malformed = checkMilestoneGate("CBP2-EX1", {
      cwd: root, runCommands: false, writeDashboard: false,
    });
    expect(malformed.failedItems).toContain(
      "Governance: current machine record does not match the authorization baseline",
    );

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "restore valid authorization"], { cwd: root });
    const revertedAuthorization = execFileSync("git", ["rev-parse", "HEAD"], {
      cwd: root, encoding: "utf8",
    }).trim();
    expect(discoverAuthorizationBaseline(root)).toBe(revertedAuthorization);
  });

  test("rejects an authorization commit that also changes a non-governance file", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "before authorization"], { cwd: root });

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    writeFileSync(join(root, "src/core/unauthorized-product.ts"), "export const unauthorized = true;\n");
    execFileSync("git", ["add", "docs/RMP-Roadmap.md", "src/core/unauthorized-product.ts"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorization with product change"], { cwd: root });

    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root, runCommands: false, writeDashboard: false,
    });
    expect(result.failedItems).toContain(
      "Governance: authorization commit changed path is outside governance-only scope: src/core/unauthorized-product.ts",
    );
  });

  test("rejects an out-of-scope change hidden between authorization records", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "before authorization"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize current record"], { cwd: root });

    writeFileSync(join(root, "outside.txt"), "malicious intermediate change\n");
    execFileSync("git", ["add", "outside.txt"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "hide outside change"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "reauthorize after outside change"], { cwd: root });

    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root, runCommands: false, writeDashboard: false,
    });
    expect(result.failedItems).toContain(
      "Governance: authorization range changed path is outside approved scope: outside.txt",
    );
  });

  test("rejects a previous authorization commit's product change after Roadmap-only reapproval", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "before authorization"], { cwd: root });

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    writeFileSync(join(root, "src/core/hidden-at-anchor.ts"), "export const hidden = true;\n");
    execFileSync("git", ["add", "docs/RMP-Roadmap.md", "src/core/hidden-at-anchor.ts"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorization with hidden product change"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "Roadmap-only reapproval"], { cwd: root });

    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root, runCommands: false, writeDashboard: false,
    });
    expect(result.failedItems).toContain(
      "Governance: authorization range changed path is outside approved scope: src/core/hidden-at-anchor.ts",
    );
  });

  test("accepts a Roadmap-only reapproval after only approved governance and exception-scope changes", () => {
    const root = makeRepo();
    mkdirSync(join(root, "scripts"), { recursive: true });
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "before authorization"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize current record"], { cwd: root });

    writeFileSync(join(root, "scripts/check-milestone-gate.ts"), "export const hardened = true;\n");
    writeFileSync(join(root, legacyPlanningHarnessPaths[0]), "#!/bin/sh\n");
    execFileSync("git", ["add", "scripts/check-milestone-gate.ts", legacyPlanningHarnessPaths[0]], { cwd: root });
    execFileSync("git", ["commit", "-qm", "approved governance and harness delta"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    execFileSync("git", ["add", "docs/RMP-Roadmap.md"], { cwd: root });
    execFileSync("git", ["commit", "-qm", "Roadmap-only reapproval"], { cwd: root });

    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root, runCommands: false, writeDashboard: false,
    });
    expect(result.failedItems.filter((item) => item.startsWith("Governance:"))).toEqual([
      "Governance: cannot compare Git changes with baseline 5a1d7ae77630de23051a69e5cae2f968037dad35",
    ]);
  });

  test("fails closed when an uncommitted byte-zero machine record differs from its authorization commit", () => {
    const root = makeRepo();
    execFileSync("git", ["init", "-q"], { cwd: root });
    execFileSync("git", ["config", "user.email", "gate@example.invalid"], { cwd: root });
    execFileSync("git", ["config", "user.name", "Gate Test"], { cwd: root });
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    execFileSync("git", ["add", "."], { cwd: root });
    execFileSync("git", ["commit", "-qm", "authorize exception"], { cwd: root });

    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap("Frozen"));
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root, runCommands: false, writeDashboard: false,
    });
    expect(result.failedItems).toContain(
      "Governance: current machine record does not match the authorization baseline",
    );
  });

  test.each([
    {
      name: "active struct modification",
      current: "prefix\nstruct StarterGuidePage: View { let changed = true }\nstruct LegacyStarterGuidePage: View { let legacy = 1 }\n",
      allowed: true,
    },
    {
      name: "Legacy body modification",
      current: "prefix\nstruct StarterGuidePage: View { let active = 1 }\nstruct LegacyStarterGuidePage: View { let legacy = 2 }\n",
      allowed: false,
    },
    {
      name: "prefix helper modification",
      current: "changed prefix\nstruct StarterGuidePage: View { let active = 1 }\nstruct LegacyStarterGuidePage: View { let legacy = 1 }\n",
      allowed: false,
    },
    {
      name: "deleted file",
      current: undefined,
      allowed: false,
    },
    {
      name: "top-level writer inserted after active struct",
      current: "prefix\nstruct StarterGuidePage: View { let active = 1 }\nstruct UnauthorizedTopLevelWriter {}\nstruct LegacyStarterGuidePage: View { let legacy = 1 }\n",
      allowed: false,
    },
    {
      name: "comments and escaped multiline strings with braces inside active struct",
      current: "prefix\nstruct StarterGuidePage: View { /* } */ let text = \"escaped \\\" }\"; let multi = \"\"\"\n{ struct LegacyStarterGuidePage }\n\"\"\" }\nstruct LegacyStarterGuidePage: View { let legacy = 1 }\n",
      allowed: true,
    },
    {
      name: "raw and multiline raw strings inside active struct",
      current: "prefix\nstruct StarterGuidePage: View { let raw = #\"{ } struct LegacyStarterGuidePage\"#; let multi = #\"\"\"\n{ } struct LegacyStarterGuidePage\n\"\"\"# }\nstruct LegacyStarterGuidePage: View { let legacy = 1 }\n",
      allowed: true,
    },
    {
      name: "regex literal braces inside active struct",
      current: "prefix\nstruct StarterGuidePage: View { let regex = /[{}]/ }\nstruct LegacyStarterGuidePage: View { let legacy = 1 }\n",
      allowed: true,
    },
    {
      name: "source location directive exploit",
      current: "prefix\nstruct StarterGuidePage: View { let active = 1 }\n// #sourceLocation(file: \"evil\", line: 1)\nstruct LegacyStarterGuidePage: View { let legacy = 1 }\n",
      allowed: false,
    },
  ])("enforces StarterGuide restriction for $name", ({ current, allowed }) => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    const restrictionId = planningSwiftDataExceptionRestrictions[0];
    const baseline = "prefix\nstruct StarterGuidePage: View { let active = 1 }\nstruct LegacyStarterGuidePage: View { let legacy = 1 }\n";
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: ["mylifeos/mylifeos/Views/StarterGuidePage.swift"],
      restrictionSources: { [restrictionId]: { baseline, current } },
      runCommands: false,
      writeDashboard: false,
    });
    const governanceFailures = result.failedItems.filter((item) => item.startsWith("Governance: restriction"));

    expect(governanceFailures.length === 0).toBe(allowed);
  });

  test("accepts a unique compiler range from dump-parse stdout even when swiftc exits nonzero", () => {
    const root = makeRepo();
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), freezeExceptionRoadmap());
    const restrictionId = planningSwiftDataExceptionRestrictions[0];
    const baseline = "prefix\nstruct StarterGuidePage { let x: }\nsuffix\n";
    const current = "prefix\nstruct StarterGuidePage { let changed: }\nsuffix\n";
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: ["mylifeos/mylifeos/Views/StarterGuidePage.swift"],
      restrictionSources: { [restrictionId]: { baseline, current } },
      runCommands: false,
      writeDashboard: false,
    });
    expect(result.failedItems.filter((item) => item.startsWith("Governance: restriction"))).toEqual([]);
  });

  test("parses the real repository StarterGuide source against its foundation baseline", () => {
    const root = process.cwd();
    const path = "mylifeos/mylifeos/Views/StarterGuidePage.swift";
    const restrictionId = planningSwiftDataExceptionRestrictions[0];
    const baseline = execFileSync("git", ["show", `18587768ebc0a9805ee8af4941de72523ad1b720:${path}`], {
      cwd: root, encoding: "utf8",
    });
    const current = readFileSync(join(root, path), "utf8");
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root,
      changedPaths: [path],
      restrictionSources: { [restrictionId]: { baseline, current } },
      runCommands: false,
      writeDashboard: false,
    });
    expect(result.failedItems.filter((item) => item.startsWith("Governance: restriction"))).toEqual([]);
  });

  test("does not treat the human-readable Markdown exception section as authorization", () => {
    const root = makeRepo();
    const roadmap = freezeExceptionRoadmap().slice(freezeExceptionMachineRecord().length + 1);
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), roadmap);

    expect(parseFreezeExceptionSections(roadmap)).toEqual([]);
    expect(inferCurrentMilestone(root)).toBe("CBP2-EX1");
  });

  test("missing exception governance locks explicit CBP4 and renders the repair entry", () => {
    const root = makeDashboardRepo("Current");
    const roadmap = readFileSync(join(root, "docs/RMP-Roadmap.md"), "utf8")
      .slice(readFileSync(join(root, "docs/RMP-Roadmap.md"), "utf8").indexOf("\n") + 1);
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), roadmap);

    expect(inferCurrentMilestone(root)).toBe("CBP2-EX1");
    const cbp4 = checkMilestoneGate("CBP4", {
      cwd: root, changedPaths: [], runCommands: false, writeDashboard: true,
    });
    expect(cbp4.gate).toBe("LOCKED");
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");
    expect(dashboard).toContain("| CBP2-EX1 |");
    expect(dashboard).toContain("Governance: CBP2-EX1 section is missing");
    expect(dashboard).toContain("| CBP4 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
    expect(dashboard).toContain("- CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration (Freeze Exception)");
  });

  test("fails closed for duplicate machine records", () => {
    const root = makeRepo();
    const duplicated = `${freezeExceptionRoadmap()}\n${freezeExceptionRoadmap()}`;
    writeFileSync(join(root, "docs/RMP-Roadmap.md"), duplicated);

    expect(inferCurrentMilestone(root)).toBe("CBP2-EX1");
    const result = checkMilestoneGate("CBP2-EX1", {
      cwd: root, changedPaths: [], runCommands: false, writeDashboard: true,
    });
    expect(result.failedItems.some((item) => item.startsWith("Governance:"))).toBe(true);
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");
    expect(dashboard).toContain("| CBP2-EX1 |");
    expect(dashboard).toContain("| CBP4 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
  });

  test("writeDashboard locks CBP4 without failed items while the exception is Current", () => {
    const root = makeDashboardRepo("Current");
    const cbp4 = checkMilestoneGate("CBP4", {
      cwd: root, changedPaths: [], runCommands: false, writeDashboard: true,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

    expect(cbp4.gate).toBe("LOCKED");
    expect(dashboard).toContain("| CBP4 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
    expect(dashboard).not.toContain("### CBP4");
    expect(dashboard).toContain("- CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration (Freeze Exception)");
    expect(dashboard).toContain("## Current Freeze Exception Governance");
    expect(dashboard).toContain("### Scope");
    expect(dashboard).toContain("- docs/RMP-Roadmap.md");
    expect(dashboard).toContain("### Restrictions");
    expect(dashboard).toContain(`- ${planningSwiftDataExceptionRestrictions[0]}`);
  });

  test("writeDashboard keeps CBP4 locked when Frozen exception artifacts are incomplete", () => {
    const root = makeDashboardRepo("Frozen");
    checkMilestoneGate("CBP4", {
      cwd: root, changedPaths: [], runCommands: false, writeDashboard: true,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

    expect(dashboard).toContain("| CBP4 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
    expect(dashboard).toContain("| CBP2-EX1 |");
    expect(dashboard).toContain("- CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration (Freeze Exception)");
  });

  test("keeps CBP1 as the allowed work while its gate is yellow", () => {
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "YELLOW"),
    ]);

    expect(dashboard).toContain("| CBP1 |");
    expect(dashboard).toContain("- CBP1: Planning Data Foundation");
    expect(dashboard).not.toContain("- Planning Local Persistence (CBP2)");
  });

  test("allows Phase 2 only after CBP1 is green", () => {
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
      milestoneResult("CBP2", "YELLOW"),
    ]);

    expect(dashboard).toContain("| CBP2 |");
    expect(dashboard).toContain("- CBP2: Planning Local Persistence");
    expect(dashboard).not.toContain("- Planning Mock Flow (CBP3)");
  });

  test("allows Planning Mock Flow only after CBP2 is green", () => {
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
      milestoneResult("CBP2", "GREEN"),
    ]);

    expect(dashboard).toContain("- Planning Mock Flow (CBP3)");
    expect(dashboard).not.toContain("- CBP2: Planning Local Persistence");
  });

  test("keeps the legacy CBP2 handoff when the CBP2 result is absent", () => {
    const dashboard = renderDashboard([
      milestoneResult("M6", "GREEN"),
      milestoneResult("CBP1", "GREEN"),
    ]);

    expect(dashboard).toContain("- Planning Local Persistence (CBP2)");
  });
});
