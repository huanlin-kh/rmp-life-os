import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

import {
  checkMilestoneGate,
  inferCurrentMilestone,
  isThreeLayerFourSystemReconciliationRegistry,
  isExact12GovernanceSynchronizedRegistry,
  isMvpT16GovernanceOpenRegistry,
  renderDashboard,
} from "./check-milestone-gate";

const FOUNDATION_BASELINE = "1bb5d2383f3a22d51fc68626efe742890d638dd7";
const EF0_A2_BASELINE = "10dde6d661b38ec00ee624360b6191663c1c01df";
const AUTHORIZED_FOUNDATION_STEP = "EF0-A1 Boundary Knowledge — Knowledge Library only";
const AUTHORIZED_EF0_A2_STEP = "EF0-A2 Application Contract only";
const FROZEN_EF0_A2_STATUS = "EF0-A2 Contract Foundation — FROZEN";
const EF0_A3_AUTHORIZATION_REQUEST_STEP = "EF0-A3 Authorization Request only";
const AUTHORIZED_CBP_UI_STEP = "CBP-UI-001 Problem Solver Action Home only";
const NO_AUTHORIZED_FOUNDATION_STEP = "NO_AUTHORIZED_NEXT_MILESTONE (M7 locked)";

type MvpT16RegistryFixture = Record<string, unknown> & {
  phase0Closure: {
    activeGate: string;
    allowedStep: string;
    phase05IntegrationAcceptanceFinalFreeze: { exactManifestPathCount: number; phase075: string };
    phase075ScopeReuseBaselineConstructionAdmission: { taskCard: string };
  };
};

function foundationWorkUnit(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    id: "EF0-A1",
    name: "Boundary Knowledge",
    phase: "Phase0",
    baseline: FOUNDATION_BASELINE,
    authorizationStatus: "approved",
    allowedStep: "Knowledge Library only",
    restrictions: ["M7 locked", "No successor"],
    ...overrides,
  };
}

function applicationContractWorkUnit(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    id: "EF0-A2",
    name: "Application Contract",
    phase: "Phase0",
    baseline: EF0_A2_BASELINE,
    authorizationStatus: "approved",
    allowedStep: "Application Contract only",
    restrictions: [
      "No Application Session",
      "No Boundary Enforcement",
      "No Verification",
      "No Freeze",
      "M7 locked",
      "No successor",
    ],
    ...overrides,
  };
}

function frozenApplicationContractWorkUnit(
  overrides: Record<string, unknown> = {},
): Record<string, unknown> {
  return {
    id: "EF0-A2",
    name: "Application Contract Foundation",
    phase: "Phase0",
    contractVersion: "1.0.0",
    baseline: "fcfa5f47e2c02264bddc8615101f917a38f9e6d9",
    authorizationStatus: "frozen",
    authority: "Human Approved",
    scope: "Contract only",
    allowedStep: EF0_A3_AUTHORIZATION_REQUEST_STEP,
    freezeRecord: "docs/EngineeringFoundation/EF0-A2-Freeze-Decision-Record.md",
    restrictions: [
      "No Application Session",
      "No Handler Runtime",
      "No PlanningCoordinator",
      "No Repository",
      "No SwiftData",
      "No AI Gateway",
      "No UI Migration",
      "No Phase 1",
      "No Personal Model",
      "No Memory",
      "M7 locked",
      "No automatic successor",
    ],
    ...overrides,
  };
}

function writeFoundationRegistry(root: string, value: unknown): void {
  mkdirSync(join(root, "docs/EngineeringFoundation"), { recursive: true });
  writeFileSync(
    join(root, "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
    JSON.stringify(value),
  );
}

function closedBetaUIWorkUnit(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    id: "CBP-UI-001",
    name: "Problem Solver Action Home",
    track: "Closed Beta Preparation",
    authorizationStatus: "approved",
    allowedStep: "Problem Solver Action Home only",
    restrictions: [
      "No M1-M6 Frozen Core changes",
      "No Planning Contract or Coordinator changes",
      "No Repository or SwiftData changes",
      "No AI Service or Prompt changes",
      "No successor",
    ],
    ...overrides,
  };
}

function writeClosedBetaRegistry(root: string, value: unknown): void {
  mkdirSync(join(root, "docs/ClosedBeta"), { recursive: true });
  writeFileSync(
    join(root, "docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json"),
    JSON.stringify(value),
  );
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

    expect(inferCurrentMilestone(root)).toBe("M6");
  });

  test("M6 GREEN opens Closed Beta Preparation instead of a new core milestone", () => {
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
    expect(result.nextMilestone).toBe("Closed Beta Preparation");
  });

  test("authorizes the exact EF0-A1 Foundation work unit while M7 remains locked", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, foundationWorkUnit());

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: true,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

    expect(result.foundationAuthorization).toBe(AUTHORIZED_FOUNDATION_STEP);
    expect(result.gate).toBe("LOCKED");
    expect(dashboard).toContain("## Engineering Foundation");
    expect(dashboard).toContain(AUTHORIZED_FOUNDATION_STEP);
    expect(dashboard).toContain("| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
  });

  test("authorizes the exact EF0-A2 Application Contract work unit while M7 remains locked", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, applicationContractWorkUnit());

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: true,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");
    const authorizedDashboard = renderDashboard(
      [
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
      ],
      result.foundationAuthorization,
    );

    expect(result.foundationAuthorization).toBe(AUTHORIZED_EF0_A2_STEP);
    expect(result.gate).toBe("LOCKED");
    expect(dashboard).toContain(`## Engineering Foundation\n\n- ${AUTHORIZED_EF0_A2_STEP}`);
    expect(authorizedDashboard).toContain(`## Allowed Next Step\n\n- ${AUTHORIZED_EF0_A2_STEP}`);
    expect(dashboard).toContain("| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
  });

  test("keeps EF0-A2 active while authorizing the exact CBP-UI-001 work unit", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, applicationContractWorkUnit());
    writeClosedBetaRegistry(root, closedBetaUIWorkUnit());

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: true,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");
    const authorizedDashboard = renderDashboard(
      [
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
      ],
      result.foundationAuthorization,
      result.closedBetaAuthorization,
    );

    expect(result.foundationAuthorization).toBe(AUTHORIZED_EF0_A2_STEP);
    expect(result.closedBetaAuthorization).toBe(AUTHORIZED_CBP_UI_STEP);
    expect(authorizedDashboard).toContain(
      `## Allowed Next Step\n\n- ${AUTHORIZED_EF0_A2_STEP}\n- ${AUTHORIZED_CBP_UI_STEP}`,
    );
    expect(dashboard).toContain("| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
  });

  test("renders EF0-A2 as frozen and permits only an EF0-A3 authorization request", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, frozenApplicationContractWorkUnit());

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: true,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");
    const authorizedDashboard = renderDashboard(
      [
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
      ],
      result.foundationAuthorization,
    );

    expect(result.foundationAuthorization).toBe(FROZEN_EF0_A2_STATUS);
    expect(result.gate).toBe("LOCKED");
    expect(dashboard).toContain(`## Engineering Foundation\n\n- ${FROZEN_EF0_A2_STATUS}`);
    expect(authorizedDashboard).toContain(
      `## Allowed Next Step\n\n- ${EF0_A3_AUTHORIZATION_REQUEST_STEP}`,
    );
    expect(authorizedDashboard).not.toContain(`## Allowed Next Step\n\n- ${AUTHORIZED_EF0_A2_STEP}`);
  });

  test("fails closed when a frozen EF0-A2 record broadens Contract-only scope", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, frozenApplicationContractWorkUnit({ scope: "Contract and Runtime" }));

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.foundationAuthorization).toBe(NO_AUTHORIZED_FOUNDATION_STEP);
  });

  test("fails closed for a broadened CBP-UI-001 work unit", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, applicationContractWorkUnit());
    writeClosedBetaRegistry(root, closedBetaUIWorkUnit({ allowedStep: "All UI work" }));

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.closedBetaAuthorization).toBe("NO_AUTHORIZED_CLOSED_BETA_TASK");
  });

  test("fails closed when EF0-A2 is only a candidate and not approved", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, applicationContractWorkUnit({ authorizationStatus: "candidate" }));

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.foundationAuthorization).toBe(NO_AUTHORIZED_FOUNDATION_STEP);
    expect(result.gate).toBe("LOCKED");
  });

  test.each(["EF0-A3", "EF0-A4", "EF0-A5"])("fails closed for unauthorized successor %s", (id) => {
    const root = makeRepo();
    writeFoundationRegistry(root, applicationContractWorkUnit({ id }));

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.foundationAuthorization).toBe(NO_AUTHORIZED_FOUNDATION_STEP);
    expect(result.gate).toBe("LOCKED");
  });

  test("fails closed when EF0-A1 has no authorization", () => {
    const root = makeRepo();

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.foundationAuthorization).toBe(NO_AUTHORIZED_FOUNDATION_STEP);
  });

  test("fails closed when the Foundation baseline is wrong", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, foundationWorkUnit({ baseline: "wrong-baseline" }));

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.foundationAuthorization).toBe(NO_AUTHORIZED_FOUNDATION_STEP);
  });

  test("fails closed when the Foundation allowed step is wrong", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, foundationWorkUnit({ allowedStep: "Knowledge Library and Contract" }));

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.foundationAuthorization).toBe(NO_AUTHORIZED_FOUNDATION_STEP);
  });

  test("fails closed when multiple Foundation work units are active", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, [foundationWorkUnit(), foundationWorkUnit({ id: "EF0-B", name: "Foundation B" })]);

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.foundationAuthorization).toBe(NO_AUTHORIZED_FOUNDATION_STEP);
  });

  test("fails closed when a Foundation work unit declares an automatic successor", () => {
    const root = makeRepo();
    writeFoundationRegistry(root, foundationWorkUnit({ successorId: "EF0-A2" }));

    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });

    expect(result.foundationAuthorization).toBe(NO_AUTHORIZED_FOUNDATION_STEP);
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

  test("renders fail-closed Foundation authorization and frozen-module forbidden rule", () => {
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
    expect(dashboard).toContain(NO_AUTHORIZED_FOUNDATION_STEP);
    expect(dashboard).toContain("- Closed Beta Preparation (existing product track; M7 remains locked)");
    expect(dashboard).toContain("## Forbidden");
    expect(dashboard).toContain("修改 M1-M6 Frozen 模块，除非 Exception Rule。");
  });

  test("renders the fail-closed Gate 3 frozen state without opening MVP-T07", () => {
    const root = process.cwd();
    const result = checkMilestoneGate("M6", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });
    const dashboard = renderDashboard(
      [result],
      result.foundationAuthorization,
      result.closedBetaAuthorization,
      result.foundationPredecessor,
      "NO_AUTHORIZED_SUCCESSOR (MVP-T07 not authorized; Gate 4 inactive; M7 locked)",
      result.foundationFrozenFoundation,
      result.foundationFreezeCriteria,
      result.foundationHumanFreezeDecision,
    );

    expect(dashboard).toContain("- MVP-T06 Gate 3 Legacy Classification and Isolation: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- Gate 3 Freeze: FROZEN");
    expect(dashboard).toContain("- Gate 3 Four-Dimension Final Review: PASS");
    expect(dashboard).toContain("- Gate 3: COMPLETE");
    expect(dashboard).toContain("- Gate 4: NOT ACTIVE");
    expect(dashboard).toContain("- M7: LOCKED");
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- NO_AUTHORIZED_SUCCESSOR (MVP-T07 not authorized; Gate 4 inactive; M7 locked)",
    );
  });

  test("renders the historical MVP-T07 opening without weakening the M7 lock", () => {
    const root = process.cwd();
    const result = checkMilestoneGate("M6", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });
    const dashboard = renderDashboard(
      [result],
      result.foundationAuthorization,
      result.closedBetaAuthorization,
      result.foundationPredecessor,
      "MVP-T07 Gate 4 Governance Runtime Audit Trail only",
      result.foundationFrozenFoundation,
      result.foundationFreezeCriteria,
      result.foundationHumanFreezeDecision,
    );
    expect(dashboard).toContain("- Gate 3: COMPLETE / FROZEN");
    expect(dashboard).toContain("- Gate 4: AUTHORIZED / NOT STARTED");
    expect(dashboard).toContain("- MVP-T07 Exact Candidate Manifest: 57 PATHS");
    expect(dashboard).toContain("- M7: LOCKED");
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- MVP-T07 Gate 4 Governance Runtime Audit Trail only",
    );
    expect(dashboard).not.toContain("- Gate 4: COMPLETE / FROZEN");
  });

  test("records Gate 4 frozen without opening MVP-T08, MVP-T09, or Phase 0 Final Freeze", () => {
    const root = process.cwd();
    const result = checkMilestoneGate("M6", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });
    const historicalNextAction =
      "NO_AUTHORIZED_SUCCESSOR (MVP-T08/MVP-T09 not authorized; Phase 0 Final Freeze not authorized; M7 locked)";
    const dashboard = renderDashboard(
      [result],
      result.foundationAuthorization,
      result.closedBetaAuthorization,
      result.foundationPredecessor,
      historicalNextAction,
      result.foundationFrozenFoundation,
      result.foundationFreezeCriteria,
      result.foundationHumanFreezeDecision,
    );

    expect(historicalNextAction).toBe(
      "NO_AUTHORIZED_SUCCESSOR (MVP-T08/MVP-T09 not authorized; Phase 0 Final Freeze not authorized; M7 locked)",
    );
    expect(dashboard).toContain("- MVP-T07 Gate 4 Governance Runtime Audit Trail: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- Gate 4 Exact Candidate Paths: 57");
    expect(dashboard).toContain("- Gate 4 Four-Dimension Final Review: PASS");
    expect(dashboard).toContain("- Gate 4 Human Freeze Decision: OPTION A — APPROVED");
    expect(dashboard).toContain("- Gate 4: COMPLETE / FROZEN");
    expect(dashboard).toContain("- M7: LOCKED");
    expect(dashboard).toContain("- Phase 0 Final Freeze: NOT AUTHORIZED");
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- NO_AUTHORIZED_SUCCESSOR (MVP-T08/MVP-T09 not authorized; Phase 0 Final Freeze not authorized; M7 locked)",
    );
    expect(dashboard).not.toContain("MVP-T08 only");
    expect(dashboard).not.toContain("MVP-T09 only");
  });

  test("opens only MVP-T08 full engineering regression after all four Gates freeze", () => {
    const root = process.cwd();
    const result = checkMilestoneGate("M6", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });
    const historicalNextAction = "MVP-T08 Phase 0 Full Engineering Regression only";
    const dashboard = renderDashboard(
      [result],
      result.foundationAuthorization,
      result.closedBetaAuthorization,
      result.foundationPredecessor,
      historicalNextAction,
      result.foundationFrozenFoundation,
      result.foundationFreezeCriteria,
      result.foundationHumanFreezeDecision,
    );

    expect(historicalNextAction).toBe("MVP-T08 Phase 0 Full Engineering Regression only");
    expect(dashboard).toContain("- Gate 1–4: COMPLETE / FROZEN");
    expect(dashboard).toContain("- MVP-T01–T07: HUMAN ACCEPTED / EVIDENCE REACHABLE");
    expect(dashboard).toContain("- MVP-T08: AUTHORIZED / NOT STARTED");
    expect(dashboard).toContain("- M7: LOCKED");
    expect(dashboard).toContain("- Phase 0 Final Freeze: NOT AUTHORIZED");
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- MVP-T08 Phase 0 Full Engineering Regression only",
    );
    expect(dashboard).not.toContain("MVP-T09 only");
  });

  test("opens only MVP-T09 formal acceptance while keeping final freeze unexecuted", () => {
    const root = process.cwd();
    const result = checkMilestoneGate("M6", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });
    const historicalNextAction = "MVP-T09 Phase 0 Formal Acceptance and Final Freeze only";
    const dashboard = renderDashboard(
      [result],
      result.foundationAuthorization,
      result.closedBetaAuthorization,
      result.foundationPredecessor,
      historicalNextAction,
      result.foundationFrozenFoundation,
      result.foundationFreezeCriteria,
      result.foundationHumanFreezeDecision,
    );

    expect(historicalNextAction).toBe("MVP-T09 Phase 0 Formal Acceptance and Final Freeze only");
    expect(dashboard).toContain("- Gate 1–4: COMPLETE / FROZEN");
    expect(dashboard).toContain("- MVP-T01–T08: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE");
    expect(dashboard).toContain(
      "- MVP-T08 Candidate SHA: 56b196977867f3da0e82676c1e3e96aa07e209ab",
    );
    expect(dashboard).toContain("- MVP-T09: AUTHORIZED / NOT STARTED");
    expect(dashboard).toContain("- M7: LOCKED");
    expect(dashboard).toContain("- Phase 0 Final Freeze: NOT AUTHORIZED / NOT EXECUTED");
    expect(dashboard).toContain("- Phase 0.5: NOT AUTHORIZED");
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- MVP-T09 Phase 0 Formal Acceptance and Final Freeze only",
    );
  });

  test("records Phase 0 complete and frozen without opening a successor", () => {
    const root = process.cwd();
    const result = checkMilestoneGate("M6", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });
    const historicalNextAction =
      "NO_AUTHORIZED_SUCCESSOR (Phase 0 COMPLETE/FROZEN; Phase 0.5 and M7 locked)";
    const dashboard = renderDashboard(
      [result],
      result.foundationAuthorization,
      result.closedBetaAuthorization,
      result.foundationPredecessor,
      historicalNextAction,
      result.foundationFrozenFoundation,
      result.foundationFreezeCriteria,
      result.foundationHumanFreezeDecision,
    );

    expect(historicalNextAction).toBe(
      "NO_AUTHORIZED_SUCCESSOR (Phase 0 COMPLETE/FROZEN; Phase 0.5 and M7 locked)",
    );
    expect(dashboard).toContain("- Phase 0: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- MVP-T09: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T10: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T11: NOT AUTHORIZED");
    expect(dashboard).toContain("- Gate 1–4: COMPLETE / FROZEN");
    expect(dashboard).toContain("- M7: LOCKED");
    expect(dashboard).toContain("- Phase 0.5: NOT AUTHORIZED");
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- NO_AUTHORIZED_SUCCESSOR (Phase 0 COMPLETE/FROZEN; Phase 0.5 and M7 locked)",
    );
  });

  test("advances from the Human-authorized product integration closure to the consolidated read-only admission", () => {
    const root = process.cwd();
    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

    expect(result.foundationNextAction).toBe(
      "Product Integration and Necessary UI Closure — Consolidated Read-Only Admission Audit and Single Construction Package only",
    );
    expect(dashboard).toContain("- Phase 0: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- MVP-T01–T15: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE");
    expect(dashboard).toContain("- MVP-T13 Candidate SHA: 11ed99d82038917bea554b5dd4506234ce516037");
    expect(dashboard).toContain("- MVP-T13 Candidate Tree: d648a7a43b0b704e23a38bd93a28265c5da573a4");
    expect(dashboard).toContain("- MVP-T13 Exact 60 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T13 Local Acceptance: 6/6 PASS");
    expect(dashboard).toContain("- MVP-T13 Phase 0.5 Four-Dimension Pre-Review: PASS");
    expect(dashboard).toContain("- MVP-T13: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T14 Candidate SHA: dbe78144bc24a62584d651b9b4c72b02fca6cae2");
    expect(dashboard).toContain("- MVP-T14 Candidate Tree: 023582e26b061b4089c66518fe0bcaca6f109092");
    expect(dashboard).toContain("- MVP-T14 Exact 58 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T14 Local Acceptance: 6/6 PASS");
    expect(dashboard).toContain("- MVP-T14 Phase 0.5 Four-Dimension Pre-Review: PASS");
    expect(dashboard).toContain("- MVP-T14: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T15 Candidate SHA: 0bc6bce40247401e0089eb88c90907e9aa2d89a8");
    expect(dashboard).toContain("- MVP-T15 Candidate Tree: 4b4ea2ce91553bae95a6a7c821290c16b84de5a1");
    expect(dashboard).toContain("- MVP-T15 Exact 10 Evidence Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T15 Local Acceptance: 6/6 PASS");
    expect(dashboard).toContain("- MVP-T15: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- Phase 0.5 Formal Four-Dimension Acceptance: 4/4 PASS");
    expect(dashboard).toContain("- Phase 0.5 Final Freeze: COMPLETE / HUMAN APPROVED");
    expect(dashboard).toContain("- Phase 0.5: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- MVP-T16 Governance Opening: PASS");
    expect(dashboard).toContain("- MVP-T16: AUTHORIZED / NOT STARTED");
    expect(dashboard).toContain("- MVP-T16 Runtime Construction: NOT AUTHORIZED");
    expect(dashboard).toContain("- MVP-T17: NOT AUTHORIZED");
    expect(dashboard).toContain("- M7: LOCKED");
    expect(dashboard).toContain("- Phase 0.75: NOT COMPLETE");
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- Phase 0–0.5 Canonical Exact 73 Client Authentication、Client↔Relay E2E and Release Closure Consolidated Construction and Validation only",
    );
    expect(dashboard).not.toContain(
      "- CBP-UI-001 Problem Solver Action Home only (existing authorization preserved; not the current Allowed Next Step)",
    );
    expect(
      dashboard.split("## Allowed Next Step\n\n", 2)[1]?.split("\n\n## Forbidden", 1)[0],
    ).toBe(
      "- Phase 0–0.5 Canonical Exact 73 Client Authentication、Client↔Relay E2E and Release Closure Consolidated Construction and Validation only",
    );
  });

  test("fails closed when the MVP-T16 opening authority or frozen predecessor drifts", () => {
    const root = process.cwd();
    const registryPath = join(
      root,
      "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json",
    );
    const registry = JSON.parse(readFileSync(registryPath, "utf8")) as MvpT16RegistryFixture;

    const historicalMvpT16Registry = structuredClone(registry);
    historicalMvpT16Registry.phase0Closure.activeGate =
      "mvp_t16_phase_075_scope_reuse_baseline_construction_admission";
    historicalMvpT16Registry.phase0Closure.allowedStep =
      "MVP-T16 Phase 0.75 Scope, Reuse Baseline and Construction Admission only";
    expect(isMvpT16GovernanceOpenRegistry(historicalMvpT16Registry, root)).toBe(true);

    const driftedFreeze = structuredClone(historicalMvpT16Registry);
    driftedFreeze.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.exactManifestPathCount = 11;
    expect(isMvpT16GovernanceOpenRegistry(driftedFreeze, root)).toBe(false);

    const driftedCeiling = structuredClone(historicalMvpT16Registry);
    driftedCeiling.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.phase075 = "authorized";
    expect(isMvpT16GovernanceOpenRegistry(driftedCeiling, root)).toBe(false);

    const substitutedReference = structuredClone(historicalMvpT16Registry);
    substitutedReference.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.taskCard =
      "docs/EngineeringFoundation/MVP-T15-Formal-Task-Card.md";
    expect(isMvpT16GovernanceOpenRegistry(substitutedReference, root)).toBe(false);
  });

  test("separates Relay capability, product integration, and release readiness with 51/51 attribution", () => {
    const root = process.cwd();
    const registry = JSON.parse(
      readFileSync(
        join(root, "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
        "utf8",
      ),
    ) as {
      threeLayerFourSystemReconciliation: {
        layer1: { name: string; security: number; audit: number; evaluation: number; recovery: number };
        layer2: { overall: number; attributedFailures: number };
        layer3: { score: number; status: string };
        currentCandidate: { commit: string; status: string };
      };
    };
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

    expect(isThreeLayerFourSystemReconciliationRegistry(registry, root)).toBe(true);
    expect(registry.threeLayerFourSystemReconciliation.layer1).toEqual({
      name: "Relay Four-System Component Capability",
      security: 100,
      audit: 100,
      evaluation: 100,
      recovery: 100,
    });
    expect(registry.threeLayerFourSystemReconciliation.layer2).toEqual({
      name: "Phase 0–0.5 Product Integration Maturity",
      securityIntegration: 50,
      auditIntegration: 50,
      evaluationIntegration: 50,
      recoveryIntegration: 40,
      necessaryUiCoreCompletion: 40,
      endToEndIntegration: 20,
      overall: 42,
      attributedFailures: 51,
      f2: 45,
      f4: 6,
      unattributed: 0,
    });
    expect(registry.threeLayerFourSystemReconciliation.layer3).toEqual({
      name: "Release Readiness",
      score: 5,
      status: "blocked",
    });
    expect(registry.threeLayerFourSystemReconciliation.currentCandidate).toEqual({
      commit: "b1b22b7f2eb7d7f4bbbda52da00ccc1d910fbcd5",
      tree: "1a1222b118a4c211e72c8d592c84c525384f4ee3",
      status: "superseded_not_human_acceptable",
    });
    expect(dashboard).toContain(
      "- Relay Four-System Component Capability: PASS / Security 100 / Audit 100 / Evaluation 100 / Recovery 100",
    );
    expect(dashboard).toContain("- Phase 0–0.5 Product Integration Maturity: PARTIAL / 70/100");
    expect(dashboard).toContain("- Independent Release Readiness: BLOCKED / 5/100");
    expect(dashboard).toContain("- Full-suite Failure Attribution: 51/51 / F2 45 / F4 6");
    expect(dashboard).not.toContain("- Four-System Capability Maturity:");

    const ambiguousName = structuredClone(registry);
    ambiguousName.threeLayerFourSystemReconciliation.layer1.name = "Four-System Capability";
    expect(isThreeLayerFourSystemReconciliationRegistry(ambiguousName, root)).toBe(false);

    const missingFailure = structuredClone(registry);
    missingFailure.threeLayerFourSystemReconciliation.layer2.attributedFailures = 50;
    expect(isThreeLayerFourSystemReconciliationRegistry(missingFailure, root)).toBe(false);

    const inflatedProduct = structuredClone(registry);
    inflatedProduct.threeLayerFourSystemReconciliation.layer2.overall = 95;
    expect(isThreeLayerFourSystemReconciliationRegistry(inflatedProduct, root)).toBe(false);

    const acceptedOldCandidate = structuredClone(registry);
    acceptedOldCandidate.threeLayerFourSystemReconciliation.currentCandidate.status = "human_accepted";
    expect(isThreeLayerFourSystemReconciliationRegistry(acceptedOldCandidate, root)).toBe(false);
  });

  test("preserves the corrected Candidate authority while opening only the final read-only admission", () => {
    const root = process.cwd();
    const registry = JSON.parse(
      readFileSync(
        join(root, "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
        "utf8",
      ),
    ) as {
      threeLayerFourSystemReconciliation: {
        status: string;
        acceptedCandidate: Record<string, unknown>;
      };
      phase0Closure: {
        activeGate: string;
        allowedStep: string;
      };
    };
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

    expect(isThreeLayerFourSystemReconciliationRegistry(registry, root)).toBe(true);
    expect(registry.threeLayerFourSystemReconciliation.status).toBe("pass_human_accepted");
    expect(registry.threeLayerFourSystemReconciliation.acceptedCandidate).toEqual({
      commit: "37357a66ed58f208c90445a9f23add22fa77747c",
      tree: "5270475b4310321fca3d2edb8dc3a13085b549c3",
      parent: "7db0113da212bbbb17607fb4342ee94595b863a8",
      parentTree: "5f66700f9506e1331644461c026cec9dd003de8a",
      parentCount: 1,
      exactManifest: "19_paths_15_add_4_modify_0_delete",
      pathSha256: "34de62fd9250eeaf6fb6485b2273dbc3cedee23ffa6ea8a8a5250f90bb9734f4",
      decisionRecord:
        "docs/EngineeringFoundation/Corrected-Three-Layer-Scope-Scores-and-Governance-Candidate-Human-Acceptance-Decision-Record.md",
      decisionRecordSha256: "03e57b67663b9a706b1523477902f151ea7538ad56db81769e4a62f9fb1b5c69",
    });
    expect(registry.phase0Closure).toMatchObject({
      activeGate: "phase_0_05_product_integration_necessary_ui_four_system_joint_closure",
      allowedStep:
        "Product Integration and Necessary UI Closure — Consolidated Read-Only Admission Audit and Single Construction Package only",
    });
    expect(dashboard).toContain(
      "- Corrected Governance Candidate 37357a66ed58f208c90445a9f23add22fa77747c: PASS / HUMAN ACCEPTED",
    );
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- Phase 0–0.5 Canonical Exact 73 Client Authentication、Client↔Relay E2E and Release Closure Consolidated Construction and Validation only",
    );
    expect(dashboard).not.toContain(
      "## Allowed Next Step\n\n- MVP-T16 Phase 0.75 Scope, Reuse Baseline and Construction Admission only",
    );

    const driftedDecision = structuredClone(registry);
    driftedDecision.threeLayerFourSystemReconciliation.acceptedCandidate.decisionRecordSha256 =
      "0".repeat(64);
    expect(isThreeLayerFourSystemReconciliationRegistry(driftedDecision, root)).toBe(false);
  });

  test("projects the Human-accepted Exact 12 governance synchronization without reopening Gate 1", () => {
    const root = process.cwd();
    const registry = JSON.parse(
      readFileSync(
        join(root, "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
        "utf8",
      ),
    ) as {
      governanceSynchronization: {
        status: string;
        dashboard: string;
        allowedStep: string;
        exact: { pathCount: number; add: number; modify: number; delete: number; pathSha256: string };
      };
      phase0Closure: {
        activeGate: string;
        allowedStep: string;
        gate1: { readinessStatus: string; implementationStatus: string; freezeCriteria: string };
      };
    };
    const expectedStep =
      "Phase 0–0.5 Canonical Exact 73 Client Authentication、Client↔Relay E2E and Release Closure Consolidated Construction and Validation only";
    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: false,
    });
    const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

    expect(isExact12GovernanceSynchronizedRegistry(registry, root)).toBe(true);
    expect(registry.governanceSynchronization).toMatchObject({
      status: "pass_human_accepted",
      dashboard: "synchronized",
      allowedStep: expectedStep,
      exact: {
        pathCount: 12,
        add: 6,
        modify: 6,
        delete: 0,
        pathSha256: "e6b3dfafefc8328ebd371ffe4add51ee7e9e26f0c2096919edbbd24f46eab5c4",
      },
    });
    expect(registry.phase0Closure).toMatchObject({
      activeGate: "phase_0_05_product_integration_necessary_ui_four_system_joint_closure",
      allowedStep:
        "Product Integration and Necessary UI Closure — Consolidated Read-Only Admission Audit and Single Construction Package only",
      gate1: {
        readinessStatus: "frozen",
        implementationStatus: "frozen",
        freezeCriteria: "pass_human_accepted",
      },
    });
    expect(result.foundationNextAction).toBe(
      "Product Integration and Necessary UI Closure — Consolidated Read-Only Admission Audit and Single Construction Package only",
    );
    expect(dashboard).toContain("- Gate 1: COMPLETE / FROZEN / HUMAN ACCEPTED / NOT REEXECUTED");
    expect(dashboard).toContain("- Product Integration Candidate 891884b3443218ef8e1cbcbb631fbc8dddf3cbd6: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- Phase 0–0.5 Product Integration Maturity: PARTIAL / 70/100");
    expect(dashboard).toContain(`## Allowed Next Step\n\n- ${expectedStep}`);
    expect(dashboard).not.toContain("Gate 1 AI Boundary Asset Reconciliation Implementation only");

    const danglingRecord = structuredClone(registry);
    (danglingRecord.governanceSynchronization as Record<string, unknown>).records = {
      stateLineage: "docs/EngineeringFoundation/NOT-FOUND.md",
    };
    expect(isExact12GovernanceSynchronizedRegistry(danglingRecord, root)).toBe(false);

    const reopenedGate1 = structuredClone(registry);
    reopenedGate1.phase0Closure.gate1.implementationStatus = "not_started";
    expect(isExact12GovernanceSynchronizedRegistry(reopenedGate1, root)).toBe(false);

    const expandedManifest = structuredClone(registry);
    expandedManifest.governanceSynchronization.exact.pathCount = 13;
    expect(isExact12GovernanceSynchronizedRegistry(expandedManifest, root)).toBe(false);
  });
});
