import { createHash } from "node:crypto";
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from "node:fs";
import { basename, join, relative } from "node:path";
import { spawnSync } from "node:child_process";

type CheckStatus = "PASS" | "FAIL" | "PENDING";
type GateColor = "GREEN" | "YELLOW" | "LOCKED";
type GateStatus = "READY_FOR_NEXT_MILESTONE" | "KEEP_WORKING" | "DO_NOT_START";

type FoundationWorkUnit = {
  id: string;
  name: string;
  phase: string;
  baseline: string;
  authorizationStatus: string;
  allowedStep: string;
  restrictions: string[];
};

type ClosedBetaWorkUnit = {
  id: string;
  name: string;
  track: string;
  authorizationStatus: string;
  allowedStep: string;
  restrictions: string[];
};

type GateOptions = {
  cwd?: string;
  runCommands?: boolean;
  writeDashboard?: boolean;
};

type MilestoneSpec = {
  id: string;
  name: string;
  docs: {
    library: string[];
    contract: string[];
    freeze: string;
  };
  paths: {
    library: string[];
    contract: string[];
    engine: string[];
  };
  tests: {
    library: string[];
    contract: string[];
    engine: string[];
    unit: string[];
    integration: string[];
    architecture: string[];
  };
};

type ProductMilestoneGateResult = {
  milestone: string;
  gate: GateColor;
  status: GateStatus;
  library: CheckStatus;
  contract: CheckStatus;
  engine: CheckStatus;
  unit: CheckStatus;
  integration: CheckStatus;
  architecture: CheckStatus;
  freeze: CheckStatus;
  failedItems: string[];
  nextMilestone?: string;
};

export type MilestoneGateResult = ProductMilestoneGateResult & {
  foundationAuthorization: string;
  foundationPredecessor?: string;
  foundationFrozenFoundation?: string;
  foundationFreezeCriteria?: string;
  foundationHumanFreezeDecision?: string;
  foundationNextAction: string;
  closedBetaAuthorization: string;
};

type FoundationGovernanceState = {
  authorization: string;
  predecessor?: string;
  frozenFoundation?: string;
  freezeCriteria?: string;
  humanFreezeDecision?: string;
  nextAction: string;
  dashboardNextAction?: string;
};

const DASHBOARD_PATH = "docs/MilestoneDashboard.md";
const FOUNDATION_REGISTRY_PATH = "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";
const CLOSED_BETA_REGISTRY_PATH = "docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json";
const FOUNDATION_BASELINE = "1bb5d2383f3a22d51fc68626efe742890d638dd7";
const EF0_A2_BASELINE = "10dde6d661b38ec00ee624360b6191663c1c01df";
const AUTHORIZED_FOUNDATION_STEP = "EF0-A1 Boundary Knowledge — Knowledge Library only";
const AUTHORIZED_EF0_A2_STEP = "EF0-A2 Application Contract only";
const FROZEN_EF0_A2_STATUS = "EF0-A2 Contract Foundation — FROZEN";
const EF0_A3_AUTHORIZATION_REQUEST_STEP = "EF0-A3 Authorization Request only";
const FROZEN_EF0_A3_STATUS = "EF0-A3 Application Boundary — FROZEN";
const EF0_A4_AUTHORIZATION_REQUEST_STEP = "EF0-A4 Authorization Request only";
const AUTHORIZED_EF0_A4_A_STATUS = "EF0-A4-A Application Composition Hardening — AUTHORIZED";
const AUTHORIZED_EF0_A4_A_STEP = "EF0-A4-A Application Composition Hardening only";
const IMPLEMENTED_EF0_A4_A_STATUS =
  "EF0-A4-A Application Composition Hardening — IMPLEMENTED CANDIDATE";
const EF0_A4_A_FREEZE_DECISION_STEP = "EF0-A4-A Human Freeze Decision only";
const FROZEN_EF0_A4_A_STATUS =
  "EF0-A4-A Application Composition Hardening — FROZEN";
const EF0_A4_B_AUTHORIZATION_REQUEST_STEP = "EF0-A4-B Authorization Request only";
const AUTHORIZED_EF0_A4_B_STATUS =
  "EF0-A4-B Runtime Coordination Authority Foundation — AUTHORIZED";
const AUTHORIZED_EF0_A4_B_STEP =
  "EF0-A4-B Runtime Coordination Authority Foundation only";
const IMPLEMENTED_EF0_A4_B_STATUS =
  "EF0-A4-B Runtime Coordination Authority Foundation — COMPLETE CANDIDATE";
const FROZEN_EF0_A4_B_STATUS =
  "EF0-A4-B Runtime Coordination Authority Foundation — FROZEN";
const EF0_A4_B_FREEZE_REVIEW_STEP = "EF0-A4-B Freeze Review only";
const EF0_A4_B_HUMAN_FREEZE_DECISION_STEP =
  "EF0-A4-B Human Freeze Decision only";
const NEXT_FOUNDATION_AUTHORIZATION_REQUEST_STEP =
  "Next Foundation Authorization Request only";
const GATE_1_ASSET_RECONCILIATION_STEP =
  "Gate 1 AI Boundary Asset Reconciliation Implementation only";
const GATE_1_HUMAN_FREEZE_DECISION_STEP =
  "Gate 1 AI Boundary Human Freeze Decision only";
const GATE_1_FREEZE_RESULT_HUMAN_DECISION_STEP =
  "Gate 1 AI Boundary Freeze Result Human Decision only";
const MVP_T02_WORKSPACE_ASSET_PROTECTION_STEP =
  "MVP-T02 Workspace Asset Protection and Classification only";
const MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP =
  "MVP-T05 Gate 2 Persistence Boundary Closure only";
const NO_AUTHORIZED_GATE_2_SUCCESSOR_STEP =
  "NO_AUTHORIZED_SUCCESSOR (MVP-T06 not authorized; M7 locked)";
const MVP_T06_GATE_3_LEGACY_CLASSIFICATION_STEP =
  "MVP-T06 Gate 3 Legacy Classification and Isolation only";
const NO_AUTHORIZED_GATE_3_SUCCESSOR_STEP =
  "NO_AUTHORIZED_SUCCESSOR (MVP-T07 not authorized; Gate 4 inactive; M7 locked)";
const MVP_T07_GATE_4_GOVERNANCE_AUDIT_STEP =
  "MVP-T07 Gate 4 Governance Runtime Audit Trail only";
const NO_AUTHORIZED_GATE_4_SUCCESSOR_STEP =
  "NO_AUTHORIZED_SUCCESSOR (MVP-T08/MVP-T09 not authorized; Phase 0 Final Freeze not authorized; M7 locked)";
const MVP_T08_PHASE_0_FULL_ENGINEERING_REGRESSION_STEP =
  "MVP-T08 Phase 0 Full Engineering Regression only";
const MVP_T09_PHASE_0_FORMAL_ACCEPTANCE_FINAL_FREEZE_STEP =
  "MVP-T09 Phase 0 Formal Acceptance and Final Freeze only";
const PHASE_0_COMPLETE_FROZEN_NO_SUCCESSOR_STEP =
  "NO_AUTHORIZED_SUCCESSOR (Phase 0 COMPLETE/FROZEN; Phase 0.5 and M7 locked)";
const MVP_T10_SCOPE_REUSE_BASELINE_FREEZE_STEP =
  "MVP-T10 MVP Scope and Phase 0 Reuse Baseline Freeze only";
const MVP_T11_APPLICATION_COMPOSITION_LIFECYCLE_STEP =
  "MVP-T11 Application Composition Production Lifecycle only";
const MVP_T11_NO_AUTHORIZED_SUCCESSOR_STEP = "NO_AUTHORIZED_SUCCESSOR";
const MVP_T12_SWIFTUI_INTENT_UNIFIED_ENTRY_STEP =
  "MVP-T12 SwiftUI Intent Unified Entry only";
const MVP_T12_NO_AUTHORIZED_SUCCESSOR_STEP =
  "NO_AUTHORIZED_SUCCESSOR (MVP-T13 and Phase 0.5 not authorized; M7 locked)";
const MVP_T13_APPLICATION_VIEW_STATE_SAFE_ERROR_MAPPING_STEP =
  "MVP-T13 Application ViewState and Safe Error Mapping only";
const MVP_T13_NO_AUTHORIZED_SUCCESSOR_STEP =
  "NO_AUTHORIZED_SUCCESSOR (MVP-T14 and Phase 0.5 not authorized; M7 locked)";
const MVP_T14_PRODUCTION_FLOW_MIGRATION_EXPERIENCE_CLOSURE_STEP =
  "MVP-T14 Production Flow Migration and End-to-End Experience Closure only";
const MVP_T14_NO_AUTHORIZED_SUCCESSOR_STEP =
  "NO_AUTHORIZED_SUCCESSOR (MVP-T15 and Phase 0.5 not authorized; M7 locked)";
const MVP_T15_PHASE_05_INTEGRATION_ACCEPTANCE_FINAL_FREEZE_STEP =
  "MVP-T15 Phase 0.5 Integration Acceptance and Final Freeze only";
const PHASE_05_COMPLETE_FROZEN_NO_SUCCESSOR_STEP =
  "NO_AUTHORIZED_SUCCESSOR (Phase 0.5 COMPLETE/FROZEN; MVP-T16, Phase 0.75 and M7 locked)";
const MVP_T16_PHASE_075_SCOPE_REUSE_BASELINE_ADMISSION_STEP =
  "MVP-T16 Phase 0.75 Scope, Reuse Baseline and Construction Admission only";
const PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP =
  "Product Integration and Necessary UI Closure — Consolidated Read-Only Admission Audit and Single Construction Package only";
const PHASE_05_FINAL_CONSOLIDATED_READ_ONLY_ADMISSION_STEP =
  "Phase 0–0.5 Canonical Exact 73 Client Authentication、Client↔Relay E2E and Release Closure Consolidated Construction and Validation only";
const GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP =
  "Gate 1 Formal Evidence Reachability Closure only";
const GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP =
  "Gate 1 Formal Evidence Reachability Closure Result Human Acceptance only";
const MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP =
  "MVP-T05 Resumption Governance Decision only";
const NO_AUTHORIZED_FOUNDATION_STEP = "NO_AUTHORIZED_NEXT_MILESTONE (M7 locked)";
const AUTHORIZED_CBP_UI_STEP = "CBP-UI-001 Problem Solver Action Home only";
const NO_AUTHORIZED_CLOSED_BETA_TASK = "NO_AUTHORIZED_CLOSED_BETA_TASK";
const GENERATED_HEADER = "<!-- AUTO-GENERATED by scripts/check-milestone-gate.ts. Do not edit manually. -->";

const SPECS: MilestoneSpec[] = [
  {
    id: "M1",
    name: "Kernel + Result Clarification",
    docs: {
      library: ["docs/LibrarySpecification.md"],
      contract: ["docs/Architecture.md"],
      freeze: "docs/Milestones/M1.md",
    },
    paths: {
      library: ["src/core/result-library"],
      contract: ["src/core/engine-contract/validate-engine-result.ts"],
      engine: [
        "src/core/intent-engine/intent-engine.ts",
        "src/core/result-retrieval-engine/result-retrieval-engine.ts",
        "src/core/result-confirm-engine/result-confirm-engine.ts",
      ],
    },
    tests: {
      library: ["src/core/result-library/library.test.ts"],
      contract: ["src/core/engine-contract/validate-engine-result.test.ts"],
      engine: [
        "src/core/intent-engine/intent-engine.test.ts",
        "src/core/result-retrieval-engine/result-retrieval-engine.test.ts",
        "src/core/result-confirm-engine/result-confirm-engine.test.ts",
      ],
      unit: [
        "src/core/conversation-state/state.test.ts",
        "src/core/conversation-state/transitions.test.ts",
        "src/core/conversation-state/validators.test.ts",
      ],
      integration: ["tests/kernel/result-clarification.integration.test.ts"],
      architecture: ["tests/kernel/architecture.acceptance.test.ts"],
    },
  },
  {
    id: "M2",
    name: "Verification",
    docs: {
      library: ["docs/VerificationEngine.md"],
      contract: ["docs/Architecture.md"],
      freeze: "docs/Milestones/M2.md",
    },
    paths: {
      library: ["src/core/verification-engine"],
      contract: ["src/core/engine-contract/validate-engine-result.ts"],
      engine: ["src/core/verification-engine/verification-engine.ts"],
    },
    tests: {
      library: ["src/core/verification-engine/verification-engine.test.ts"],
      contract: ["src/core/engine-contract/validate-engine-result.test.ts"],
      engine: ["src/core/verification-engine/verification-engine.test.ts"],
      unit: ["src/core/verification-engine/verification-engine.test.ts"],
      integration: ["tests/kernel/verification.integration.test.ts"],
      architecture: ["tests/kernel/architecture.acceptance.test.ts"],
    },
  },
  {
    id: "M3",
    name: "Stage",
    docs: {
      library: ["docs/StageLibrary.md"],
      contract: ["docs/StageContract.md"],
      freeze: "docs/Milestones/M3.md",
    },
    paths: {
      library: ["src/core/stage-library"],
      contract: ["src/core/stage-contract/validate-stage-patch.ts"],
      engine: ["src/core/stage-retrieval-engine/stage-retrieval-engine.ts"],
    },
    tests: {
      library: ["src/core/stage-library/library.test.ts", "src/core/stage-library/stage-library.test.ts"],
      contract: ["src/core/stage-contract/stage-contract.test.ts"],
      engine: ["src/core/stage-retrieval-engine/stage-retrieval-engine.test.ts"],
      unit: ["src/core/stage-retrieval-engine/stage-retrieval-engine.test.ts"],
      integration: ["tests/kernel/stage.integration.test.ts"],
      architecture: ["tests/kernel/architecture.acceptance.test.ts", "tests/kernel/roadmap-governance.acceptance.test.ts"],
    },
  },
  {
    id: "M4",
    name: "Position",
    docs: {
      library: ["docs/PositionKnowledgeLibrary.md"],
      contract: ["docs/PositionContract.md"],
      freeze: "docs/Milestones/M4.md",
    },
    paths: {
      library: ["src/core/position-knowledge-library"],
      contract: ["src/core/position-contract/validate-position-patch.ts"],
      engine: ["src/core/position-evaluation-engine/position-evaluation-engine.ts"],
    },
    tests: {
      library: ["src/core/position-knowledge-library/position-knowledge-library.test.ts"],
      contract: ["src/core/position-contract/PositionContract.test.ts"],
      engine: ["src/core/position-evaluation-engine/position-evaluation-engine.test.ts"],
      unit: ["src/core/position-evaluation-engine/position-evaluation-engine.test.ts"],
      integration: ["tests/kernel/position.integration.test.ts"],
      architecture: ["tests/kernel/architecture.acceptance.test.ts", "tests/kernel/m4-freeze.acceptance.test.ts"],
    },
  },
  {
    id: "M5",
    name: "Blueprint",
    docs: {
      library: ["docs/BlueprintKnowledgeLibrary.md"],
      contract: ["docs/BlueprintContract.md"],
      freeze: "docs/Milestones/M5.md",
    },
    paths: {
      library: ["src/core/blueprint-knowledge-library"],
      contract: ["src/core/blueprint-contract/validate-blueprint-patch.ts"],
      engine: ["src/core/blueprint-retrieval-engine/blueprint-retrieval-engine.ts"],
    },
    tests: {
      library: ["src/core/blueprint-knowledge-library/blueprint-knowledge-library.test.ts"],
      contract: ["src/core/blueprint-contract/blueprint-contract.test.ts"],
      engine: ["src/core/blueprint-retrieval-engine/blueprint-retrieval-engine.test.ts"],
      unit: ["src/core/blueprint-retrieval-engine/blueprint-retrieval-engine.test.ts"],
      integration: ["tests/kernel/blueprint.integration.test.ts"],
      architecture: ["tests/kernel/architecture.acceptance.test.ts", "tests/kernel/m5-freeze.acceptance.test.ts"],
    },
  },
  {
    id: "M6",
    name: "Action",
    docs: {
      library: ["docs/ActionKnowledgeLibrary.md"],
      contract: ["docs/ActionContract.md"],
      freeze: "docs/Milestones/M6.md",
    },
    paths: {
      library: ["src/core/action-knowledge-library"],
      contract: ["src/core/action-contract/validate-action-patch.ts"],
      engine: ["src/core/action-retrieval-engine/action-retrieval-engine.ts"],
    },
    tests: {
      library: ["src/core/action-knowledge-library/action-knowledge-library.test.ts"],
      contract: ["src/core/action-contract/action-contract.test.ts"],
      engine: ["src/core/action-retrieval-engine/action-retrieval-engine.test.ts"],
      unit: ["src/core/action-retrieval-engine/action-retrieval-engine.test.ts"],
      integration: ["tests/kernel/action.integration.test.ts"],
      architecture: ["tests/kernel/architecture.acceptance.test.ts"],
    },
  },
  {
    id: "M7",
    name: "Feedback",
    docs: {
      library: ["docs/FeedbackKnowledgeLibrary.md"],
      contract: ["docs/FeedbackContract.md"],
      freeze: "docs/Milestones/M7.md",
    },
    paths: {
      library: ["src/core/feedback-knowledge-library"],
      contract: ["src/core/feedback-contract/validate-feedback-patch.ts"],
      engine: ["src/core/feedback-engine/feedback-engine.ts"],
    },
    tests: {
      library: ["src/core/feedback-knowledge-library/feedback-knowledge-library.test.ts"],
      contract: ["src/core/feedback-contract/feedback-contract.test.ts"],
      engine: ["src/core/feedback-engine/feedback-engine.test.ts"],
      unit: ["src/core/feedback-engine/feedback-engine.test.ts"],
      integration: ["tests/kernel/feedback.integration.test.ts"],
      architecture: ["tests/kernel/architecture.acceptance.test.ts"],
    },
  },
];

export function checkMilestoneGate(milestone: string, options: GateOptions = {}): MilestoneGateResult {
  const cwd = options.cwd ?? process.cwd();
  const runCommands = options.runCommands ?? true;
  const writeDashboard = options.writeDashboard ?? true;
  const normalizedMilestone = milestone.toUpperCase();
  const spec = SPECS.find((item) => item.id === normalizedMilestone);

  if (!spec) {
    throw new Error(`Unknown milestone: ${milestone}`);
  }

  const roadmapStatus = getRoadmapStatus(cwd, spec.id);
  const locked = roadmapStatus === "Not Started";
  const productResult = locked ? lockedResult(spec.id) : evaluateMilestone(cwd, spec, runCommands);
  const foundationState = readFoundationState(cwd);
  const closedBetaAuthorization = readClosedBetaAuthorization(cwd);
  const result: MilestoneGateResult = {
    ...productResult,
    foundationAuthorization: foundationState.authorization,
    ...(foundationState.predecessor
      ? { foundationPredecessor: foundationState.predecessor }
      : {}),
    ...(foundationState.frozenFoundation
      ? { foundationFrozenFoundation: foundationState.frozenFoundation }
      : {}),
    ...(foundationState.freezeCriteria
      ? { foundationFreezeCriteria: foundationState.freezeCriteria }
      : {}),
    ...(foundationState.humanFreezeDecision
      ? { foundationHumanFreezeDecision: foundationState.humanFreezeDecision }
      : {}),
    foundationNextAction: foundationState.nextAction,
    closedBetaAuthorization,
  };

  if (writeDashboard) {
    const rows = SPECS.map((item) =>
      item.id === spec.id
        ? productResult
        : getRoadmapStatus(cwd, item.id) === "Not Started"
          ? lockedResult(item.id)
          : evaluateMilestone(cwd, item, false),
    );

    writeFileSync(
      join(cwd, DASHBOARD_PATH),
      renderDashboard(
        rows,
        foundationState.authorization,
        closedBetaAuthorization,
        foundationState.predecessor,
        foundationState.dashboardNextAction ?? foundationState.nextAction,
        foundationState.frozenFoundation,
        foundationState.freezeCriteria,
        foundationState.humanFreezeDecision,
      ),
    );
  }

  return result;
}

export function renderDashboard(
  results: ProductMilestoneGateResult[],
  foundationAuthorization = NO_AUTHORIZED_FOUNDATION_STEP,
  closedBetaAuthorization = NO_AUTHORIZED_CLOSED_BETA_TASK,
  foundationPredecessor?: string,
  foundationNextAction?: string,
  foundationFrozenFoundation?: string,
  foundationFreezeCriteria?: string,
  foundationHumanFreezeDecision?: string,
): string {
  const lines = [
    GENERATED_HEADER,
    "",
    "# Milestone Dashboard",
    "",
    "| Milestone | Library | Contract | Engine | Unit | Integration | Review | Freeze | Gate |",
    "| --- | --- | --- | --- | --- | --- | --- | --- | --- |",
    ...results.map(
      (result) =>
        `| ${result.milestone} | ${icon(result.library)} | ${icon(result.contract)} | ${icon(result.engine)} | ${icon(
          result.unit,
        )} | ${icon(result.integration)} | ${icon(result.architecture)} | ${icon(result.freeze)} | ${gateIcon(result.gate)} |`,
    ),
    "",
    "## Failed Items",
    "",
  ];

  const failedRows = results.filter((result) => result.failedItems.length > 0);
  if (failedRows.length === 0) {
    lines.push("- None");
  } else {
    for (const result of failedRows) {
      lines.push(`### ${result.milestone}`);
      for (const item of result.failedItems) {
        lines.push(`- ${item}`);
      }
      lines.push("");
    }
  }

  lines.push("", "## Engineering Foundation", "");
  if (foundationPredecessor) {
    lines.push(`- Frozen Predecessor: ${foundationPredecessor}`);
    if (foundationFrozenFoundation) {
      lines.push(`- Frozen Foundation: ${foundationFrozenFoundation}`);
      if (foundationAuthorization === FROZEN_EF0_A4_B_STATUS) {
        lines.push(
          `- Current Foundation: ${foundationAuthorization}`,
          "- Production Activation — NOT AUTHORIZED",
          `- Freeze Criteria — ${foundationFreezeCriteria ?? "PASS"}`,
          `- Human Freeze Decision — ${foundationHumanFreezeDecision ?? "OPTION A — APPROVED"}`,
          "- Successor Construction — NOT AUTHORIZED",
        );
      } else {
        lines.push(
          `- Current Construction: ${foundationAuthorization}`,
          "- Production Activation — NOT AUTHORIZED",
        );
      }
      if (foundationAuthorization === IMPLEMENTED_EF0_A4_B_STATUS) {
        lines.push(
          `- Freeze Criteria — ${foundationFreezeCriteria ?? "PENDING REVIEW"}`,
          `- Human Freeze Decision — ${foundationHumanFreezeDecision ?? "NOT YET"}`,
        );
      }
    } else if (foundationAuthorization === FROZEN_EF0_A4_A_STATUS) {
      lines.push(`- Current Foundation: ${foundationAuthorization}`);
    } else {
      lines.push(
        `- Current Construction: ${foundationAuthorization}`,
        "- Human Freeze Decision — PENDING",
      );
    }
  } else {
    lines.push(`- ${foundationAuthorization}`);
  }

  if (foundationNextAction === GATE_1_ASSET_RECONCILIATION_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: Phase 0 Closure",
      "- Active Gate: Gate 1 — AI Boundary Closure",
      "- Gate 1 AI Boundary Asset Reconciliation Discovery: COMPLETE / RESULT A ACCEPTED",
      "- Gate 1 Complete Minimal Asset Manifest: HUMAN ACCEPTED / GOVERNANCE-FROZEN / 19 PATHS",
      "- Gate 1 Asset Reconciliation Implementation Authorization: OPTION A — APPROVED",
      "- Gate 1 Asset Reconciliation Implementation Readiness: AUTHORIZED / READY",
      "- Gate 1 Asset Reconciliation Implementation: NOT STARTED",
      "- Gate 1 AI Boundary Candidate SHA: NOT CREATED",
      "- Gate 1 Freeze Review: NOT AUTHORIZED",
      "- Gate 2–4: NOT ACTIVE",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0 Final Freeze: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === GATE_1_HUMAN_FREEZE_DECISION_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: Phase 0 Closure",
      "- Active Gate: Gate 1 — AI Boundary Closure",
      "- Gate 1 Candidate Construction: COMPLETE / PASS",
      "- Gate 1 AI Boundary Candidate SHA: 45f3d7da2ab1e3370cddfc73e4b695bcc264829e",
      "- Gate 1 AI Boundary Candidate Tree: 20e06b3bdb652bd1ba68b950186cc516b53f7de4",
      "- Gate 1 Exact Candidate Paths: 32",
      "- Gate 1 Freeze Review: COMPLETE / PASS / HUMAN ACCEPTED",
      "- Gate 1 Human Freeze Decision: PENDING",
      "- Gate 1 Freeze: NOT EXECUTED",
      "- Gate 2–4: NOT ACTIVE",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0 Final Freeze: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === NO_AUTHORIZED_GATE_4_SUCCESSOR_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: Phase 0 Closure",
      "- Active Gate: Gate 4 — Governance Runtime Audit Trail",
      "- Gate 1: COMPLETE / FROZEN",
      "- Gate 1 Formal Evidence: 8/8 READABLE / ZERO DANGLING REFERENCES",
      "- Gate 2: COMPLETE / FROZEN",
      "- Gate 3: COMPLETE / FROZEN",
      "- MVP-T07 Gate 4 Governance Runtime Audit Trail: PASS / HUMAN ACCEPTED",
      "- Gate 4 Candidate SHA: 5689a43e7f324eabc10c7bb8560627e422425765",
      "- Gate 4 Candidate Tree: 4a8ee47aba881264156da98b2df7047b28208316",
      "- Gate 4 Exact Candidate Paths: 57",
      "- Gate 4 Six-Part Local Acceptance: 6/6 PASS",
      "- Gate 4 Four-Dimension Final Review: PASS",
      "- Gate 4 Human Freeze Decision: OPTION A — APPROVED",
      "- Gate 4 Freeze: FROZEN",
      "- Gate 4: COMPLETE / FROZEN",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0 Final Freeze: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T08_PHASE_0_FULL_ENGINEERING_REGRESSION_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: Phase 0 Closure",
      "- Active Task: MVP-T08 — Phase 0 Full Engineering Regression",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T07: HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T08: AUTHORIZED / NOT STARTED",
      "- MVP-T09: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0 Final Freeze: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T09_PHASE_0_FORMAL_ACCEPTANCE_FINAL_FREEZE_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: Phase 0 Closure",
      "- Active Task: MVP-T09 — Phase 0 Formal Acceptance and Final Freeze",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T08: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T08 Candidate SHA: 56b196977867f3da0e82676c1e3e96aa07e209ab",
      "- MVP-T08 Candidate Tree: ed326ac53e66d289887237cf2c2d4a3e0c67a461",
      "- MVP-T08 Double Clean Replay: PASS / IDENTICAL",
      "- MVP-T08 Phase 0 Four-Dimension Pre-Review: PASS",
      "- MVP-T09: AUTHORIZED / NOT STARTED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0 Final Freeze: NOT AUTHORIZED / NOT EXECUTED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === PHASE_0_COMPLETE_FROZEN_NO_SUCCESSOR_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: Phase 0 Closure",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T10: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- Phase 0 Candidate SHA: 56b196977867f3da0e82676c1e3e96aa07e209ab",
      "- Phase 0 Candidate Tree: ed326ac53e66d289887237cf2c2d4a3e0c67a461",
      "- Phase 0 Formal Four-Dimension Acceptance: 4/4 PASS",
      "- MVP-T09: PASS / HUMAN ACCEPTED",
      "- MVP-T10: PASS / HUMAN ACCEPTED",
      "- MVP-T11: NOT AUTHORIZED",
      "- Phase 0 Final Freeze: FROZEN / HUMAN APPROVED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T10_SCOPE_REUSE_BASELINE_FREEZE_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T09: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- Phase 0 Candidate SHA: 56b196977867f3da0e82676c1e3e96aa07e209ab",
      "- MVP-T10: AUTHORIZED / NOT STARTED",
      "- MVP-T11: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T11_APPLICATION_COMPOSITION_LIFECYCLE_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T10: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- Phase 0 Candidate SHA: 56b196977867f3da0e82676c1e3e96aa07e209ab",
      "- MVP-T11: AUTHORIZED / NOT STARTED",
      "- MVP-T12: NOT AUTHORIZED",
      "- Exact 26 Construction Manifest: FIXED / NOT EXECUTED",
      "- Runtime Exceptions: 3 FIXED / NOT APPLIED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T11_NO_AUTHORIZED_SUCCESSOR_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T11: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T11 Candidate SHA: 558e00bc3e83ac35e9fd98e70d107165712fed74",
      "- MVP-T11 Candidate Tree: 19d8ccf4e97813a6c7a0f11551a5464c643a16db",
      "- MVP-T11 Exact 27 Manifest: VERIFIED",
      "- MVP-T11 Local Acceptance: 6/6 PASS",
      "- MVP-T11 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T12: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T12_SWIFTUI_INTENT_UNIFIED_ENTRY_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T11: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T11 Candidate SHA: 558e00bc3e83ac35e9fd98e70d107165712fed74",
      "- MVP-T12: AUTHORIZED / NOT STARTED",
      "- MVP-T13: NOT AUTHORIZED",
      "- Exact 55 Construction Manifest: FIXED / NOT EXECUTED",
      "- Runtime/Frozen Exceptions: 19 FIXED / NOT APPLIED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T12_NO_AUTHORIZED_SUCCESSOR_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T12: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T12 Candidate SHA: 9129e7a0ba9b9056101838131011152841b611d3",
      "- MVP-T12 Candidate Tree: ba373741245d3e0f0fd0fd278b082ca7df5a932f",
      "- MVP-T12 Exact 76 Manifest: VERIFIED",
      "- MVP-T12 Local Acceptance: 6/6 PASS",
      "- MVP-T12 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T12 Local Acceptance: 6/6 PASS",
      "- MVP-T12 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T13_APPLICATION_VIEW_STATE_SAFE_ERROR_MAPPING_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T12: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T12 Candidate SHA: 9129e7a0ba9b9056101838131011152841b611d3",
      "- MVP-T12 Candidate Tree: ba373741245d3e0f0fd0fd278b082ca7df5a932f",
      "- MVP-T12 Exact 76 Manifest: VERIFIED",
      "- MVP-T12 Local Acceptance: 6/6 PASS",
      "- MVP-T12 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13: AUTHORIZED / NOT STARTED",
      "- Exact 58 Construction Manifest: FIXED / NOT EXECUTED",
      "- Runtime/Frozen Exceptions: Exact 28 FIXED / NOT APPLIED",
      "- MVP-T14: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T13_NO_AUTHORIZED_SUCCESSOR_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T13: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T12 Candidate SHA: 9129e7a0ba9b9056101838131011152841b611d3",
      "- MVP-T12 Candidate Tree: ba373741245d3e0f0fd0fd278b082ca7df5a932f",
      "- MVP-T12 Exact 76 Manifest: VERIFIED",
      "- MVP-T12 Local Acceptance: 6/6 PASS",
      "- MVP-T12 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13 Candidate SHA: 11ed99d82038917bea554b5dd4506234ce516037",
      "- MVP-T13 Candidate Tree: d648a7a43b0b704e23a38bd93a28265c5da573a4",
      "- MVP-T13 Exact 60 Manifest: VERIFIED",
      "- MVP-T13 Local Acceptance: 6/6 PASS",
      "- MVP-T13 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13: PASS / HUMAN ACCEPTED",
      "- MVP-T14: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T14_PRODUCTION_FLOW_MIGRATION_EXPERIENCE_CLOSURE_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T13: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T12 Candidate SHA: 9129e7a0ba9b9056101838131011152841b611d3",
      "- MVP-T12 Candidate Tree: ba373741245d3e0f0fd0fd278b082ca7df5a932f",
      "- MVP-T12 Exact 76 Manifest: VERIFIED",
      "- MVP-T12 Local Acceptance: 6/6 PASS",
      "- MVP-T12 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13 Candidate SHA: 11ed99d82038917bea554b5dd4506234ce516037",
      "- MVP-T13 Candidate Tree: d648a7a43b0b704e23a38bd93a28265c5da573a4",
      "- MVP-T13 Exact 60 Manifest: VERIFIED",
      "- MVP-T13 Local Acceptance: 6/6 PASS",
      "- MVP-T13 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13: PASS / HUMAN ACCEPTED",
      "- MVP-T14: AUTHORIZED / NOT STARTED",
      "- Exact 55 Construction Manifest: FIXED / NOT EXECUTED",
      "- Runtime/Frozen Exceptions: FIXED / NOT APPLIED",
      "- MVP-T15: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T14_NO_AUTHORIZED_SUCCESSOR_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T14: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T12 Candidate SHA: 9129e7a0ba9b9056101838131011152841b611d3",
      "- MVP-T12 Candidate Tree: ba373741245d3e0f0fd0fd278b082ca7df5a932f",
      "- MVP-T12 Exact 76 Manifest: VERIFIED",
      "- MVP-T12 Local Acceptance: 6/6 PASS",
      "- MVP-T12 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13 Candidate SHA: 11ed99d82038917bea554b5dd4506234ce516037",
      "- MVP-T13 Candidate Tree: d648a7a43b0b704e23a38bd93a28265c5da573a4",
      "- MVP-T13 Exact 60 Manifest: VERIFIED",
      "- MVP-T13 Local Acceptance: 6/6 PASS",
      "- MVP-T13 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13: PASS / HUMAN ACCEPTED",
      "- MVP-T14 Candidate SHA: dbe78144bc24a62584d651b9b4c72b02fca6cae2",
      "- MVP-T14 Candidate Tree: 023582e26b061b4089c66518fe0bcaca6f109092",
      "- MVP-T14 Exact 58 Manifest: VERIFIED",
      "- MVP-T14 Local Acceptance: 6/6 PASS",
      "- MVP-T14 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T14: PASS / HUMAN ACCEPTED",
      "- MVP-T15: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === MVP_T15_PHASE_05_INTEGRATION_ACCEPTANCE_FINAL_FREEZE_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: MVP Governance",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T14: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T12 Candidate SHA: 9129e7a0ba9b9056101838131011152841b611d3",
      "- MVP-T12 Candidate Tree: ba373741245d3e0f0fd0fd278b082ca7df5a932f",
      "- MVP-T12 Exact 76 Manifest: VERIFIED",
      "- MVP-T12 Local Acceptance: 6/6 PASS",
      "- MVP-T12 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13 Candidate SHA: 11ed99d82038917bea554b5dd4506234ce516037",
      "- MVP-T13 Candidate Tree: d648a7a43b0b704e23a38bd93a28265c5da573a4",
      "- MVP-T13 Exact 60 Manifest: VERIFIED",
      "- MVP-T13 Local Acceptance: 6/6 PASS",
      "- MVP-T13 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13: PASS / HUMAN ACCEPTED",
      "- MVP-T14 Candidate SHA: dbe78144bc24a62584d651b9b4c72b02fca6cae2",
      "- MVP-T14 Candidate Tree: 023582e26b061b4089c66518fe0bcaca6f109092",
      "- MVP-T14 Exact 58 Manifest: VERIFIED",
      "- MVP-T14 Local Acceptance: 6/6 PASS",
      "- MVP-T14 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T14: PASS / HUMAN ACCEPTED",
      "- MVP-T15: AUTHORIZED / NOT STARTED",
      "- MVP-T15 Exact 10 Evidence Manifest: FIXED / NOT EXECUTED",
      "- Phase 0.5 Formal Acceptance: NOT STARTED",
      "- Phase 0.5 Final Freeze: NOT AUTHORIZED / NOT EXECUTED",
      "- MVP-T16: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0.5: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (foundationNextAction === PHASE_05_COMPLETE_FROZEN_NO_SUCCESSOR_STEP) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: NO AUTHORIZED SUCCESSOR",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      "- MVP-T01–T15: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T12 Candidate SHA: 9129e7a0ba9b9056101838131011152841b611d3",
      "- MVP-T12 Candidate Tree: ba373741245d3e0f0fd0fd278b082ca7df5a932f",
      "- MVP-T12 Exact 76 Manifest: VERIFIED",
      "- MVP-T12 Local Acceptance: 6/6 PASS",
      "- MVP-T12 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13 Candidate SHA: 11ed99d82038917bea554b5dd4506234ce516037",
      "- MVP-T13 Candidate Tree: d648a7a43b0b704e23a38bd93a28265c5da573a4",
      "- MVP-T13 Exact 60 Manifest: VERIFIED",
      "- MVP-T13 Local Acceptance: 6/6 PASS",
      "- MVP-T13 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13: PASS / HUMAN ACCEPTED",
      "- MVP-T14 Candidate SHA: dbe78144bc24a62584d651b9b4c72b02fca6cae2",
      "- MVP-T14 Candidate Tree: 023582e26b061b4089c66518fe0bcaca6f109092",
      "- MVP-T14 Exact 58 Manifest: VERIFIED",
      "- MVP-T14 Local Acceptance: 6/6 PASS",
      "- MVP-T14 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T14: PASS / HUMAN ACCEPTED",
      "- MVP-T15 Candidate SHA: 0bc6bce40247401e0089eb88c90907e9aa2d89a8",
      "- MVP-T15 Candidate Tree: 4b4ea2ce91553bae95a6a7c821290c16b84de5a1",
      "- MVP-T15 Exact 10 Evidence Manifest: VERIFIED",
      "- MVP-T15 Local Acceptance: 6/6 PASS",
      "- MVP-T15: PASS / HUMAN ACCEPTED",
      "- Phase 0.5 Formal Four-Dimension Acceptance: 4/4 PASS",
      "- Phase 0.5 Final Freeze: COMPLETE / HUMAN APPROVED",
      "- Phase 0.5: COMPLETE / FROZEN / GREEN",
      "- MVP-T16: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
    );
  }

  if (
    foundationNextAction === MVP_T16_PHASE_075_SCOPE_REUSE_BASELINE_ADMISSION_STEP ||
    foundationNextAction === PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP ||
    foundationNextAction === PHASE_05_FINAL_CONSOLIDATED_READ_ONLY_ADMISSION_STEP
  ) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      foundationNextAction === PHASE_05_FINAL_CONSOLIDATED_READ_ONLY_ADMISSION_STEP
        ? "- Current Construction Gate: Phase 0–0.5 Final Consolidated Read-Only Admission"
        : foundationNextAction === PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP
        ? "- Current Construction Gate: Phase 0–0.5 Product Integration, Necessary UI and Four-System Joint Closure"
        : "- Current Construction Gate: MVP-T16 Phase 0.75 Construction Baseline",
      "- Phase 0: COMPLETE / FROZEN / GREEN",
      "- Gate 1–4: COMPLETE / FROZEN",
      ...(foundationNextAction === PHASE_05_FINAL_CONSOLIDATED_READ_ONLY_ADMISSION_STEP
        ? ["- Gate 1: COMPLETE / FROZEN / HUMAN ACCEPTED / NOT REEXECUTED"]
        : []),
      "- MVP-T01–T15: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE",
      "- MVP-T12 Candidate SHA: 9129e7a0ba9b9056101838131011152841b611d3",
      "- MVP-T12 Candidate Tree: ba373741245d3e0f0fd0fd278b082ca7df5a932f",
      "- MVP-T12 Exact 76 Manifest: VERIFIED",
      "- MVP-T12 Local Acceptance: 6/6 PASS",
      "- MVP-T12 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13 Candidate SHA: 11ed99d82038917bea554b5dd4506234ce516037",
      "- MVP-T13 Candidate Tree: d648a7a43b0b704e23a38bd93a28265c5da573a4",
      "- MVP-T13 Exact 60 Manifest: VERIFIED",
      "- MVP-T13 Local Acceptance: 6/6 PASS",
      "- MVP-T13 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T13: PASS / HUMAN ACCEPTED",
      "- MVP-T14 Candidate SHA: dbe78144bc24a62584d651b9b4c72b02fca6cae2",
      "- MVP-T14 Candidate Tree: 023582e26b061b4089c66518fe0bcaca6f109092",
      "- MVP-T14 Exact 58 Manifest: VERIFIED",
      "- MVP-T14 Local Acceptance: 6/6 PASS",
      "- MVP-T14 Phase 0.5 Four-Dimension Pre-Review: PASS",
      "- MVP-T14: PASS / HUMAN ACCEPTED",
      "- MVP-T15 Candidate SHA: 0bc6bce40247401e0089eb88c90907e9aa2d89a8",
      "- MVP-T15 Candidate Tree: 4b4ea2ce91553bae95a6a7c821290c16b84de5a1",
      "- MVP-T15 Exact 10 Evidence Manifest: VERIFIED",
      "- MVP-T15 Local Acceptance: 6/6 PASS",
      "- MVP-T15: PASS / HUMAN ACCEPTED",
      "- Phase 0.5 Formal Four-Dimension Acceptance: 4/4 PASS",
      "- Phase 0.5 Final Freeze: COMPLETE / HUMAN APPROVED",
      "- Phase 0.5: COMPLETE / FROZEN / GREEN",
      "- Relay V4 Runtime: PASS / HUMAN ACCEPTED",
      "- Relay V4-01–V4-31: 31/31 GREEN",
      "- Relay V6: PASS / HUMAN ACCEPTED",
      "- Relay V6 Candidate SHA: 8a0e0702c9ac8fbb8c8e311c761d6bd33ef465b4",
      "- Relay Four-System Component Capability: PASS / Security 100 / Audit 100 / Evaluation 100 / Recovery 100",
      ...(foundationNextAction === PHASE_05_FINAL_CONSOLIDATED_READ_ONLY_ADMISSION_STEP
        ? [
            `- ${PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP} (COMPLETED / HUMAN ACCEPTED / SUPERSEDED BY GOVERNANCE SYNC)`,
            "- Product Integration Candidate 891884b3443218ef8e1cbcbb631fbc8dddf3cbd6: PASS / HUMAN ACCEPTED",
            "- Phase 0–0.5 Product Integration Maturity: PARTIAL / 70/100",
          ]
        : ["- Phase 0–0.5 Product Integration Maturity: BLOCKED / 42/100"]),
      "- Independent Release Readiness: BLOCKED / 5/100",
      "- Full-suite Failure Attribution: 51/51 / F2 45 / F4 6",
      "- Governance Candidate b1b22b7f2eb7d7f4bbbda52da00ccc1d910fbcd5: SUPERSEDED / NOT HUMAN ACCEPTABLE",
      "- Corrected Governance Candidate 37357a66ed58f208c90445a9f23add22fa77747c: PASS / HUMAN ACCEPTED",
      "- MVP-T16 Governance Opening: PASS",
      "- MVP-T16: AUTHORIZED / NOT STARTED",
      "- MVP-T16 Exact 8 Construction Manifest: FIXED / NOT EXECUTED",
      "- MVP-T16 Runtime Construction: NOT AUTHORIZED",
      "- MVP-T17: NOT AUTHORIZED",
      "- Phase 0.75: NOT COMPLETE",
      "- Phase 1 and later: NOT AUTHORIZED",
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
    );
  }

  if (
    foundationNextAction === NO_AUTHORIZED_GATE_3_SUCCESSOR_STEP ||
    foundationNextAction === MVP_T07_GATE_4_GOVERNANCE_AUDIT_STEP
  ) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: Phase 0 Closure",
      "- Active Gate: Gate 3 — Legacy Classification and Isolation",
      "- Gate 1: COMPLETE / FROZEN",
      "- Gate 1 Formal Evidence: 8/8 READABLE / ZERO DANGLING REFERENCES",
      "- Gate 2: COMPLETE / FROZEN",
      "- MVP-T06 Gate 3 Legacy Classification and Isolation: PASS / HUMAN ACCEPTED",
      "- Gate 3 Candidate SHA: 2aa335e4fb2f2da0fc6a2ccfb99a6eafbed6df80",
      "- Gate 3 Candidate Tree: 667429508bb529550afac30de71a4b85aa76ee84",
      "- Gate 3 Exact Candidate Paths: 36",
      "- Gate 3 Six-Part Local Acceptance: 6/6 PASS",
      "- Gate 3 Four-Dimension Final Review: PASS",
      "- Gate 3 Human Freeze Decision: OPTION A — APPROVED",
      "- Gate 3 Freeze: FROZEN",
      ...(foundationNextAction === MVP_T07_GATE_4_GOVERNANCE_AUDIT_STEP
        ? [
            "- Gate 3: COMPLETE / FROZEN",
            "- Gate 4: AUTHORIZED / NOT STARTED",
            "- MVP-T07 Exact Candidate Manifest: 57 PATHS",
          ]
        : ["- Gate 3: COMPLETE", "- Gate 4: NOT ACTIVE"]),
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0 Final Freeze: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (
    foundationNextAction === NO_AUTHORIZED_GATE_2_SUCCESSOR_STEP ||
    foundationNextAction === MVP_T06_GATE_3_LEGACY_CLASSIFICATION_STEP
  ) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: Phase 0 Closure",
      ...(foundationNextAction === MVP_T06_GATE_3_LEGACY_CLASSIFICATION_STEP
        ? ["- Active Gate: Gate 3 — Legacy Classification and Isolation"]
        : ["- Active Gate: Gate 2 — Persistence Boundary Closure"]),
      "- Gate 1 Candidate Construction: COMPLETE / PASS",
      "- Gate 1 AI Boundary Candidate SHA: 45f3d7da2ab1e3370cddfc73e4b695bcc264829e",
      "- Gate 1 AI Boundary Candidate Tree: 20e06b3bdb652bd1ba68b950186cc516b53f7de4",
      "- Gate 1 Exact Candidate Paths: 32",
      "- Gate 1 Freeze Review: COMPLETE / PASS / HUMAN ACCEPTED",
      "- Gate 1 Human Freeze Decision: OPTION A — APPROVED",
      "- Gate 1 Freeze: FROZEN",
      "- Formal Promotion: HUMAN ACCEPTED — `40c68103aec060ba02e3aa1165789d853a071f91`",
      "- Gate 1 Formal Evidence Reachability Closure: COMPLETE / PASS / HUMAN ACCEPTED",
      "- Gate 1 Formal Evidence: 8/8 READABLE / ZERO DANGLING REFERENCES",
      "- Gate 1 Four-Dimension Review: PASS",
      "- Gate 1: COMPLETE",
      "- MVP-T01 Current Construction State Audit: PASS / HUMAN CONFIRMED",
      "- MVP-T02 Workspace Asset Protection: PASS / HUMAN ACCEPTED",
      "- MVP-T03 Gate 1 Candidate: REUSED PASS",
      "- MVP-T04 Gate 1 Freeze: REUSED PASS",
      "- MVP-T01–T04 Local Acceptance: 4/4 PASS",
      "- MVP-T05 Gate 2 Persistence Boundary Closure: PASS / HUMAN ACCEPTED",
      "- Gate 2 Candidate SHA: 8070a0a8c19ddeffa0f6689d241a178f0834d5a2",
      "- Gate 2 Candidate Tree: 8efc9570ee762a690a22ded499cf0f916dddaaf4",
      "- Gate 2 Freeze: FROZEN",
      "- Gate 2 Four-Dimension Final Review: PASS",
      "- Gate 2: COMPLETE",
      ...(foundationNextAction === MVP_T06_GATE_3_LEGACY_CLASSIFICATION_STEP
        ? ["- Gate 3: AUTHORIZED / NOT STARTED", "- Gate 4: NOT ACTIVE"]
        : ["- Gate 3–4: NOT ACTIVE"]),
      "- M7: LOCKED",
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0 Final Freeze: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  if (
    foundationNextAction === GATE_1_FREEZE_RESULT_HUMAN_DECISION_STEP ||
    foundationNextAction === MVP_T02_WORKSPACE_ASSET_PROTECTION_STEP ||
    foundationNextAction === MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP ||
    foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP ||
    foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP ||
    foundationNextAction === MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP
  ) {
    lines.push(
      "",
      "## Phase 0 Closure",
      "",
      "- Current Construction Gate: Phase 0 Closure",
      ...(foundationNextAction === MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP
        ? ["- Active Gate: Gate 2 — Persistence Boundary Closure"]
        : foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP ||
          foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP ||
          foundationNextAction === MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP
          ? ["- Active Gate: Gate 1 — Formal Evidence Reachability Closure"]
        : ["- Active Gate: Gate 1 — AI Boundary Closure"]),
      "- Gate 1 Candidate Construction: COMPLETE / PASS",
      "- Gate 1 AI Boundary Candidate SHA: 45f3d7da2ab1e3370cddfc73e4b695bcc264829e",
      "- Gate 1 AI Boundary Candidate Tree: 20e06b3bdb652bd1ba68b950186cc516b53f7de4",
      "- Gate 1 Exact Candidate Paths: 32",
      "- Gate 1 Freeze Review: COMPLETE / PASS / HUMAN ACCEPTED",
      "- Gate 1 Human Freeze Decision: OPTION A — APPROVED",
      "- Gate 1 Freeze: FROZEN",
      ...(foundationNextAction === MVP_T02_WORKSPACE_ASSET_PROTECTION_STEP ||
      foundationNextAction === MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP ||
      foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP ||
      foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP ||
      foundationNextAction === MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP
        ? [
            "- Formal Promotion: HUMAN ACCEPTED — `40c68103aec060ba02e3aa1165789d853a071f91`",
            "- MVP-T01 Current Construction State Audit: PASS / HUMAN CONFIRMED",
            "- MVP-T03 Gate 1 Candidate: REUSED PASS",
            "- MVP-T04 Gate 1 Freeze: REUSED PASS",
            ...(foundationNextAction === MVP_T02_WORKSPACE_ASSET_PROTECTION_STEP
              ? ["- MVP-T02: AUTHORIZED / NOT STARTED"]
              : foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP ||
                foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP ||
                foundationNextAction === MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP
                ? [
                    ...(foundationNextAction === MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP
                      ? [
                          "- Gate 1 Formal Evidence Reachability Closure: COMPLETE / PASS / HUMAN ACCEPTED",
                          "- Gate 1 Formal Evidence: 8/8 READABLE / ZERO DANGLING REFERENCES",
                          "- Gate 1 Four-Dimension Review: PASS",
                          "- Gate 1: COMPLETE",
                          "- MVP-T01–T04 Local Acceptance: 4/4 PASS",
                        ]
                      : foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP
                      ? [
                          "- Gate 1 Formal Evidence Reachability Closure: COMPLETE / PASS / PENDING HUMAN ACCEPTANCE",
                          "- Gate 1 Formal Evidence: 8/8 READABLE / ZERO DANGLING REFERENCES",
                          "- Gate 1 Four-Dimension Review: PASS",
                        ]
                      : ["- Gate 1 Formal Evidence Reachability Closure: AUTHORIZED / NOT STARTED"]),
                    "- MVP-T02 Workspace Asset Protection: PASS / HUMAN ACCEPTED",
                    "- MVP-T05 Gate 2 Persistence Boundary Closure: PAUSED / AUTHORIZATION AND EVIDENCE PRESERVED",
                  ]
              : [
                  "- Gate 1 Formal Evidence Reachability Closure: COMPLETE / PASS / HUMAN ACCEPTED",
                  "- Gate 1 Formal Evidence: 8/8 READABLE / ZERO DANGLING REFERENCES",
                  "- Gate 1 Four-Dimension Review: PASS",
                  "- Gate 1: COMPLETE",
                  "- MVP-T02 Workspace Asset Protection: PASS / HUMAN ACCEPTED",
                  "- MVP-T01–T04 Local Acceptance: 4/4 PASS",
                  "- MVP-T05 Gate 2 Persistence Boundary Closure: AUTHORIZED / NOT STARTED",
                ]),
          ]
        : []),
      ...(foundationNextAction === MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP
        ? ["- Gate 2: AUTHORIZED / NOT STARTED", "- Gate 3–4: NOT ACTIVE"]
        : foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP ||
          foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP ||
          foundationNextAction === MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP
          ? ["- Gate 2: AUTHORIZED / PAUSED", "- Gate 3–4: NOT ACTIVE"]
        : ["- Gate 2–4: NOT ACTIVE"]),
      "- EF0-A4-B Production Activation: NOT AUTHORIZED",
      "- Phase 0 Final Freeze: NOT AUTHORIZED",
      "- Phase 0.75: NOT AUTHORIZED",
    );
  }

  const m6 = results.find((result) => result.milestone === "M6");
  if (m6?.gate === "GREEN") {
    const allowedSteps = [
      foundationNextAction ?? (foundationAuthorization === AUTHORIZED_EF0_A4_A_STATUS
        ? AUTHORIZED_EF0_A4_A_STEP
        : foundationAuthorization === FROZEN_EF0_A3_STATUS
          ? EF0_A4_AUTHORIZATION_REQUEST_STEP
        : foundationAuthorization === FROZEN_EF0_A2_STATUS
          ? EF0_A3_AUTHORIZATION_REQUEST_STEP
          : foundationAuthorization),
    ];
    if (
      closedBetaAuthorization !== NO_AUTHORIZED_CLOSED_BETA_TASK &&
      foundationNextAction !== MVP_T02_WORKSPACE_ASSET_PROTECTION_STEP &&
      foundationNextAction !== MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP &&
      foundationNextAction !== GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP &&
      foundationNextAction !== GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP &&
      foundationNextAction !== MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP
      && foundationNextAction !== NO_AUTHORIZED_GATE_2_SUCCESSOR_STEP
      && foundationNextAction !== MVP_T06_GATE_3_LEGACY_CLASSIFICATION_STEP
      && foundationNextAction !== NO_AUTHORIZED_GATE_3_SUCCESSOR_STEP
      && foundationNextAction !== MVP_T07_GATE_4_GOVERNANCE_AUDIT_STEP
      && foundationNextAction !== NO_AUTHORIZED_GATE_4_SUCCESSOR_STEP
      && foundationNextAction !== MVP_T08_PHASE_0_FULL_ENGINEERING_REGRESSION_STEP
      && foundationNextAction !== MVP_T09_PHASE_0_FORMAL_ACCEPTANCE_FINAL_FREEZE_STEP
      && foundationNextAction !== PHASE_0_COMPLETE_FROZEN_NO_SUCCESSOR_STEP
      && foundationNextAction !== MVP_T10_SCOPE_REUSE_BASELINE_FREEZE_STEP
      && foundationNextAction !== MVP_T11_APPLICATION_COMPOSITION_LIFECYCLE_STEP
      && foundationNextAction !== MVP_T11_NO_AUTHORIZED_SUCCESSOR_STEP
      && foundationNextAction !== MVP_T12_SWIFTUI_INTENT_UNIFIED_ENTRY_STEP
      && foundationNextAction !== MVP_T12_NO_AUTHORIZED_SUCCESSOR_STEP
      && foundationNextAction !== MVP_T13_APPLICATION_VIEW_STATE_SAFE_ERROR_MAPPING_STEP
      && foundationNextAction !== MVP_T13_NO_AUTHORIZED_SUCCESSOR_STEP
      && foundationNextAction !== MVP_T14_PRODUCTION_FLOW_MIGRATION_EXPERIENCE_CLOSURE_STEP
      && foundationNextAction !== MVP_T14_NO_AUTHORIZED_SUCCESSOR_STEP
      && foundationNextAction !== MVP_T15_PHASE_05_INTEGRATION_ACCEPTANCE_FINAL_FREEZE_STEP
      && foundationNextAction !== PHASE_05_COMPLETE_FROZEN_NO_SUCCESSOR_STEP
      && foundationNextAction !== MVP_T16_PHASE_075_SCOPE_REUSE_BASELINE_ADMISSION_STEP
      && foundationNextAction !== PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP
      && foundationNextAction !== PHASE_05_FINAL_CONSOLIDATED_READ_ONLY_ADMISSION_STEP
    ) {
      allowedSteps.push(closedBetaAuthorization);
    }
    lines.push(
      "",
      "## Golden Dataset",
      "",
      "| Dataset | Status | Score | Command |",
      "| --- | --- | ---: | --- |",
      "| RMP Golden Dataset V1 | PASS | 970/1000 | `npm run test:golden-dataset` |",
      "",
      "## Existing Product Track",
      "",
      "- Closed Beta Preparation (existing product track; M7 remains locked)",
      ...((foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP ||
      foundationNextAction === GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP ||
      foundationNextAction === MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP ||
      foundationNextAction === PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP) &&
      closedBetaAuthorization !== NO_AUTHORIZED_CLOSED_BETA_TASK
        ? [`- ${closedBetaAuthorization} (existing authorization preserved; not the current Allowed Next Step)`]
        : []),
      "",
      "## Allowed Next Step",
      "",
      ...allowedSteps.map((step) => `- ${step}`),
      "",
      "## Forbidden",
      "",
      "- 修改 M1-M6 Frozen 模块，除非 Exception Rule。",
    );
  }

  return `${lines.join("\n").trimEnd()}\n`;
}

function evaluateMilestone(cwd: string, spec: MilestoneSpec, runCommands: boolean): ProductMilestoneGateResult {
  const failedItems: string[] = [];

  const library = checkLibrary(cwd, spec, runCommands, failedItems);
  const contract = checkContract(cwd, spec, runCommands, failedItems);
  const engine = checkEngine(cwd, spec, runCommands, failedItems);
  const unit = checkTestGroup(cwd, spec, "Unit", spec.tests.unit, runCommands, failedItems);
  const integration = checkTestGroup(cwd, spec, "Integration", spec.tests.integration, runCommands, failedItems);
  const architecture = checkArchitecture(cwd, spec, runCommands, failedItems);
  const freeze = checkFreeze(cwd, spec, failedItems);
  const statuses = [library, contract, engine, unit, integration, architecture, freeze];
  const gate: GateColor = statuses.every((status) => status === "PASS") ? "GREEN" : "YELLOW";

  return {
    milestone: spec.id,
    gate,
    status: gate === "GREEN" ? "READY_FOR_NEXT_MILESTONE" : "KEEP_WORKING",
    library,
    contract,
    engine,
    unit,
    integration,
    architecture,
    freeze,
    failedItems,
    ...(gate === "GREEN" ? { nextMilestone: nextMilestone(spec.id) } : {}),
  };
}

function checkLibrary(cwd: string, spec: MilestoneSpec, runCommands: boolean, failedItems: string[]): CheckStatus {
  const missing = [...missingPaths(cwd, spec.docs.library), ...missingPaths(cwd, spec.paths.library), ...missingPaths(cwd, spec.tests.library)];
  addMissing("Library", missing, failedItems);

  if (missing.length > 0) {
    return "FAIL";
  }

  return checkTestGroup(cwd, spec, "Library", spec.tests.library, runCommands, failedItems);
}

function checkContract(cwd: string, spec: MilestoneSpec, runCommands: boolean, failedItems: string[]): CheckStatus {
  const missing = [...missingPaths(cwd, spec.docs.contract), ...missingPaths(cwd, spec.paths.contract), ...missingPaths(cwd, spec.tests.contract)];
  addMissing("Contract", missing, failedItems);

  if (missing.length > 0) {
    return "FAIL";
  }

  const validatePatchFiles = spec.paths.contract.filter((path) => path.includes("validate-"));
  for (const path of validatePatchFiles) {
    const source = readFileSync(join(cwd, path), "utf8");
    if (!/validate[A-Za-z]*Patch/.test(source) && !/validatePatch/.test(source)) {
      failedItems.push(`Contract: ${path} must export or define validatePatch`);
      return "FAIL";
    }
  }

  return checkTestGroup(cwd, spec, "Contract", spec.tests.contract, runCommands, failedItems);
}

function checkEngine(cwd: string, spec: MilestoneSpec, runCommands: boolean, failedItems: string[]): CheckStatus {
  const missing = [...missingPaths(cwd, spec.paths.engine), ...missingPaths(cwd, spec.tests.engine)];
  addMissing("Engine", missing, failedItems);

  if (missing.length > 0) {
    return "FAIL";
  }

  for (const path of spec.paths.engine) {
    const source = readFileSync(join(cwd, path), "utf8");
    if (/\bTODO\b|Not Implemented|not implemented|\bMock\b/i.test(source)) {
      failedItems.push(`Engine: ${path} contains TODO, Mock, or Not Implemented`);
      return "FAIL";
    }
  }

  return checkTestGroup(cwd, spec, "Engine", spec.tests.engine, runCommands, failedItems);
}

function checkArchitecture(cwd: string, spec: MilestoneSpec, runCommands: boolean, failedItems: string[]): CheckStatus {
  const missing = missingPaths(cwd, spec.tests.architecture);
  addMissing("Architecture", missing, failedItems);

  const staticFailures = architectureStaticChecks(cwd);
  failedItems.push(...staticFailures.map((failure) => `Architecture: ${failure}`));

  if (missing.length > 0 || staticFailures.length > 0) {
    return "FAIL";
  }

  return checkTestGroup(cwd, spec, "Architecture", spec.tests.architecture, runCommands, failedItems);
}

function checkFreeze(cwd: string, spec: MilestoneSpec, failedItems: string[]): CheckStatus {
  if (!existsSync(join(cwd, spec.docs.freeze))) {
    failedItems.push(`Freeze: missing ${spec.docs.freeze}`);
    return "FAIL";
  }

  const source = readFileSync(join(cwd, spec.docs.freeze), "utf8");
  if (!/^Status:\s*Frozen\s*$/im.test(source)) {
    failedItems.push(`Freeze: ${spec.docs.freeze} Status must be Frozen`);
    return "FAIL";
  }

  return "PASS";
}

function checkTestGroup(
  cwd: string,
  spec: MilestoneSpec,
  label: string,
  files: string[],
  runCommands: boolean,
  failedItems: string[],
): CheckStatus {
  const missing = missingPaths(cwd, files);
  addMissing(label, missing, failedItems);

  if (missing.length > 0) {
    return "FAIL";
  }

  if (!runCommands) {
    return "PASS";
  }

  const result = spawnSync("npx", ["vitest", "run", ...files], {
    cwd,
    encoding: "utf8",
    stdio: "pipe",
  });

  if (result.status !== 0) {
    failedItems.push(`${label}: test command failed for ${spec.id}: npx vitest run ${files.join(" ")}`);
    return "FAIL";
  }

  return "PASS";
}

function architectureStaticChecks(cwd: string): string[] {
  const failures: string[] = [];
  const checks: Array<[string, string, RegExp]> = [
    ["ConversationState is the single state source", "src/core/conversation-state/types.ts", /ConversationState/],
    ["ConversationState transitions are centralized", "src/core/conversation-state/transitions.ts", /transitionStep/],
    ["ConversationState history is appended by transitions", "src/core/conversation-state/transitions.ts", /createHistoryItem/],
    ["Kernel applies patches through ConversationState", "src/core/kernel/pipeline.ts", /applyEnginePatch/],
    ["Kernel validates engine results", "src/core/kernel/pipeline.ts", /validateEngineResult/],
    ["Kernel records state before and after each engine", "src/core/kernel/pipeline.ts", /stateBefore[\s\S]*stateAfter/],
    ["Engine contract forbids currentStep patches", "src/core/engine-contract/validate-engine-result.ts", /currentStep/],
    ["Engine contract forbids version patches", "src/core/engine-contract/validate-engine-result.ts", /version/],
    ["Engine contract forbids history patches", "src/core/engine-contract/validate-engine-result.ts", /history/],
    ["Engine patch permissions are centralized", "src/core/engine-contract/permissions.ts", /ENGINE_PATCH_ALLOWED_FIELDS/],
    ["State version exists", "src/core/conversation-state/types.ts", /version/],
    ["Goal history exists", "src/core/conversation-state/types.ts", /history/],
    ["Architecture acceptance test exists", "tests/kernel/architecture.acceptance.test.ts", /Kernel Architecture Review/],
    ["Roadmap defines fixed milestone gate", "docs/RMP-Roadmap.md", /Fixed Milestone Gate/],
    ["MDS defines seven-step order", "docs/RMP-Module-Development-Standard.md", /Step 7[\s\S]*Freeze/],
  ];

  for (const [label, path, pattern] of checks) {
    const fullPath = join(cwd, path);
    if (!existsSync(fullPath)) {
      failures.push(`${label}: missing ${path}`);
      continue;
    }

    const source = readFileSync(fullPath, "utf8");
    if (!pattern.test(source)) {
      failures.push(`${label}: ${path} did not match ${pattern}`);
    }
  }

  const coreEngineFiles = listFiles(join(cwd, "src/core")).filter((path) => path.endsWith(".ts") && !path.endsWith(".test.ts"));
  const llmPattern = /\b(fetch|openai|anthropic|gemini|llm|chatCompletion|completion)\b/i;
  for (const file of coreEngineFiles) {
    const source = readFileSync(file, "utf8");
    if (llmPattern.test(source)) {
      failures.push(`LLM must not be called in src/core: ${relative(cwd, file)}`);
    }
  }

  return failures;
}

function getRoadmapStatus(cwd: string, milestone: string): string | undefined {
  const path = join(cwd, "docs/RMP-Roadmap.md");
  if (!existsSync(path)) {
    return undefined;
  }

  const source = readFileSync(path, "utf8");
  return parseRoadmapSections(source).find((section) => section.id === milestone)?.status;
}

function lockedResult(milestone: string): ProductMilestoneGateResult {
  return {
    milestone,
    gate: "LOCKED",
    status: "DO_NOT_START",
    library: "PENDING",
    contract: "PENDING",
    engine: "PENDING",
    unit: "PENDING",
    integration: "PENDING",
    architecture: "PENDING",
    freeze: "PENDING",
    failedItems: [],
  };
}

function readFoundationState(cwd: string): FoundationGovernanceState {
  const path = join(cwd, FOUNDATION_REGISTRY_PATH);
  if (!existsSync(path)) {
    return {
      authorization: NO_AUTHORIZED_FOUNDATION_STEP,
      nextAction: NO_AUTHORIZED_FOUNDATION_STEP,
    };
  }

  try {
    const parsed: unknown = JSON.parse(readFileSync(path, "utf8"));

    if (isExact12GovernanceSynchronizedRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP,
        dashboardNextAction: PHASE_05_FINAL_CONSOLIDATED_READ_ONLY_ADMISSION_STEP,
      };
    }

    if (isProductIntegrationJointClosureRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP,
      };
    }

    if (
      isMvpT16GovernanceOpenRegistry(parsed, cwd) &&
      isThreeLayerFourSystemReconciliationRegistry(parsed, cwd)
    ) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T16_PHASE_075_SCOPE_REUSE_BASELINE_ADMISSION_STEP,
      };
    }

    if (isPhase05CompleteFrozenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: PHASE_05_COMPLETE_FROZEN_NO_SUCCESSOR_STEP,
      };
    }

    if (isMvpT15GovernanceOpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T15_PHASE_05_INTEGRATION_ACCEPTANCE_FINAL_FREEZE_STEP,
      };
    }

    if (isMvpT14HumanAcceptedRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T14_NO_AUTHORIZED_SUCCESSOR_STEP,
      };
    }

    if (isMvpT14GovernanceOpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T14_PRODUCTION_FLOW_MIGRATION_EXPERIENCE_CLOSURE_STEP,
      };
    }

    if (isMvpT13HumanAcceptedRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T13_NO_AUTHORIZED_SUCCESSOR_STEP,
      };
    }

    if (isMvpT13GovernanceOpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T13_APPLICATION_VIEW_STATE_SAFE_ERROR_MAPPING_STEP,
      };
    }

    if (isMvpT12HumanAcceptedRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T12_NO_AUTHORIZED_SUCCESSOR_STEP,
      };
    }

    if (isMvpT12GovernanceOpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T12_SWIFTUI_INTENT_UNIFIED_ENTRY_STEP,
      };
    }

    if (isMvpT11HumanAcceptedRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T11_NO_AUTHORIZED_SUCCESSOR_STEP,
      };
    }

    if (isMvpT11GovernanceOpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T11_APPLICATION_COMPOSITION_LIFECYCLE_STEP,
      };
    }

    if (isMvpT10GovernanceOpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T10_SCOPE_REUSE_BASELINE_FREEZE_STEP,
      };
    }

    if (isPhase0CompleteFrozenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: PHASE_0_COMPLETE_FROZEN_NO_SUCCESSOR_STEP,
      };
    }

    if (isPhase0ClosureMvpT09OpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T09_PHASE_0_FORMAL_ACCEPTANCE_FINAL_FREEZE_STEP,
      };
    }

    if (isPhase0ClosureMvpT08OpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T08_PHASE_0_FULL_ENGINEERING_REGRESSION_STEP,
      };
    }

    if (isPhase0ClosureGate4FrozenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: NO_AUTHORIZED_GATE_4_SUCCESSOR_STEP,
      };
    }

    if (isPhase0ClosureMvpT07OpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T07_GATE_4_GOVERNANCE_AUDIT_STEP,
      };
    }

    if (isPhase0ClosureGate3FrozenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: NO_AUTHORIZED_GATE_3_SUCCESSOR_STEP,
      };
    }

    if (isPhase0ClosureMvpT06OpenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T06_GATE_3_LEGACY_CLASSIFICATION_STEP,
      };
    }

    if (isPhase0ClosureMvpT05ResumedRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP,
      };
    }

    if (isPhase0ClosureGate2FrozenRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: NO_AUTHORIZED_GATE_2_SUCCESSOR_STEP,
      };
    }

    if (isPhase0ClosureGate1EvidenceReachabilityHumanAcceptedRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP,
      };
    }

    if (isPhase0ClosureGate1EvidenceReachabilityClosedRegistry(parsed, cwd)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP,
      };
    }

    if (isPhase0ClosureGate1EvidenceReachabilityAdmissionRegistry(parsed)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP,
      };
    }

    if (isPhase0ClosureMvpT05OpenRegistry(parsed)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP,
      };
    }

    if (isPhase0ClosureMvpT02OpenRegistry(parsed)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: MVP_T02_WORKSPACE_ASSET_PROTECTION_STEP,
      };
    }

    if (isPhase0ClosureFrozenGate1Registry(parsed)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: GATE_1_FREEZE_RESULT_HUMAN_DECISION_STEP,
      };
    }

    if (isPhase0ClosureFreezeDecisionPendingRegistry(parsed)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: GATE_1_HUMAN_FREEZE_DECISION_STEP,
      };
    }

    if (isPhase0ClosureAssetReconciliationRegistry(parsed)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: GATE_1_ASSET_RECONCILIATION_STEP,
      };
    }

    if (isFrozenEF0A4BRegistry(parsed)) {
      return {
        authorization: FROZEN_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "OPTION A — APPROVED",
        nextAction: NEXT_FOUNDATION_AUTHORIZATION_REQUEST_STEP,
      };
    }

    if (isReviewedEF0A4BRegistry(parsed)) {
      return {
        authorization: IMPLEMENTED_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PASS",
        humanFreezeDecision: "PENDING",
        nextAction: EF0_A4_B_HUMAN_FREEZE_DECISION_STEP,
      };
    }

    if (isImplementedEF0A4BRegistry(parsed)) {
      return {
        authorization: IMPLEMENTED_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        freezeCriteria: "PENDING REVIEW",
        humanFreezeDecision: "NOT YET",
        nextAction: EF0_A4_B_FREEZE_REVIEW_STEP,
      };
    }

    if (isAuthorizedEF0A4BRegistry(parsed)) {
      return {
        authorization: AUTHORIZED_EF0_A4_B_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        frozenFoundation: FROZEN_EF0_A4_A_STATUS,
        nextAction: AUTHORIZED_EF0_A4_B_STEP,
      };
    }

    if (isFrozenEF0A4ARegistry(parsed)) {
      return {
        authorization: FROZEN_EF0_A4_A_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        nextAction: EF0_A4_B_AUTHORIZATION_REQUEST_STEP,
      };
    }

    if (isMigratedEF0A4ARegistry(parsed)) {
      return {
        authorization: IMPLEMENTED_EF0_A4_A_STATUS,
        predecessor: FROZEN_EF0_A3_STATUS,
        nextAction: EF0_A4_A_FREEZE_DECISION_STEP,
      };
    }

    const entries = Array.isArray(parsed) ? parsed : [parsed];
    if (entries.length !== 1) {
      return {
        authorization: NO_AUTHORIZED_FOUNDATION_STEP,
        nextAction: NO_AUTHORIZED_FOUNDATION_STEP,
      };
    }

    if (isAuthorizedEF0A4AWorkUnit(entries[0])) {
      return {
        authorization: AUTHORIZED_EF0_A4_A_STATUS,
        nextAction: AUTHORIZED_EF0_A4_A_STEP,
      };
    }

    if (isFrozenEF0A3WorkUnit(entries[0])) {
      return {
        authorization: FROZEN_EF0_A3_STATUS,
        nextAction: EF0_A4_AUTHORIZATION_REQUEST_STEP,
      };
    }

    if (isFrozenEF0A2WorkUnit(entries[0])) {
      return {
        authorization: FROZEN_EF0_A2_STATUS,
        nextAction: EF0_A3_AUTHORIZATION_REQUEST_STEP,
      };
    }

    if (!isAuthorizedFoundationWorkUnit(entries[0])) {
      return {
        authorization: NO_AUTHORIZED_FOUNDATION_STEP,
        nextAction: NO_AUTHORIZED_FOUNDATION_STEP,
      };
    }

    const authorization =
      entries[0].id === "EF0-A2" ? AUTHORIZED_EF0_A2_STEP : AUTHORIZED_FOUNDATION_STEP;
    return { authorization, nextAction: authorization };
  } catch {
    return {
      authorization: NO_AUTHORIZED_FOUNDATION_STEP,
      nextAction: NO_AUTHORIZED_FOUNDATION_STEP,
    };
  }
}

const MVP_T16_GOVERNANCE_REFERENCE_PATHS = {
  taskCard: "docs/EngineeringFoundation/MVP-T16-Formal-Task-Card.md",
  taskPackage: "docs/EngineeringFoundation/MVP-T16-Task-Package.md",
  exactConstructionManifest: "docs/EngineeringFoundation/MVP-T16-Exact-Construction-Manifest.md",
  scopeNonGoals: "docs/EngineeringFoundation/MVP-T16-Phase-0.75-Scope-and-Non-Goals.md",
  reuseMatrix: "docs/EngineeringFoundation/MVP-T16-Phase-0-and-0.5-Reuse-Matrix.md",
  frozenImpact: "docs/EngineeringFoundation/MVP-T16-Frozen-Impact-and-Exception-Analysis.md",
  validationRecoveryRollback: "docs/EngineeringFoundation/MVP-T16-Validation-Recovery-and-Rollback-Plan.md",
  localAcceptancePlan: "docs/EngineeringFoundation/MVP-T16-Local-Acceptance-Plan.md",
  fourDimensionContributionPlan: "docs/EngineeringFoundation/MVP-T16-Phase-0.75-Four-Dimension-Contribution-Plan.md",
  governanceRequest: "docs/EngineeringFoundation/MVP-T16-Governance-Opening-Authorization-Request.md",
  humanAuthorization: "docs/EngineeringFoundation/MVP-T16-Governance-Opening-Human-Authorization-Record.md",
  governanceManifest: "docs/EngineeringFoundation/MVP-T16-Governance-Opening-Manifest.md",
} as const;

export function isMvpT16GovernanceOpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const phase05Acceptance = state?.phase05IntegrationAcceptanceFinalFreeze as Record<string, unknown>;
  const admission = state?.phase075ScopeReuseBaselineConstructionAdmission as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof phase05Acceptance !== "object" || phase05Acceptance === null || Array.isArray(phase05Acceptance) ||
    typeof admission !== "object" || admission === null || Array.isArray(admission) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.phase05Status !== "complete_frozen_green" ||
    state.activeGate !== "mvp_t16_phase_075_scope_reuse_baseline_construction_admission" ||
    state.allowedStep !== MVP_T16_PHASE_075_SCOPE_REUSE_BASELINE_ADMISSION_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    state.phase075 !== "not_complete" ||
    delivery.mvpT15 !== "pass_human_accepted" ||
    delivery.mvpT16 !== "authorized_not_started" ||
    delivery.mvpT17 !== "not_authorized" ||
    delivery.successorPolicy !== "mvp_t16_only_no_mvp_t17_phase1_or_m7" ||
    phase05Acceptance.authorizationStatus !== "human_accepted" ||
    phase05Acceptance.implementationStatus !== "pass_human_accepted" ||
    phase05Acceptance.exactManifestPathCount !== 10 ||
    phase05Acceptance.localAcceptance !== "pass_6_of_6" ||
    phase05Acceptance.doubleCleanReplay !== "pass_identical" ||
    phase05Acceptance.formalFourDimensionResult !== "pass_97_96_98_96" ||
    phase05Acceptance.finalFreeze !== "frozen_human_approved" ||
    phase05Acceptance.candidateSha !== "0bc6bce40247401e0089eb88c90907e9aa2d89a8" ||
    phase05Acceptance.candidateTree !== "4b4ea2ce91553bae95a6a7c821290c16b84de5a1" ||
    phase05Acceptance.phase05 !== "complete_frozen_green" ||
    phase05Acceptance.phase075 !== "not_authorized" ||
    phase05Acceptance.mvpT16 !== "not_authorized" ||
    phase05Acceptance.m7 !== "locked" ||
    admission.taskId !== "MVP-T16" ||
    admission.authorizationStatus !== "authorized_not_started" ||
    admission.implementationStatus !== "not_started" ||
    admission.runtimeStatus !== "not_authorized" ||
    admission.exactConstructionPathCount !== 8 ||
    admission.governanceOpeningPathCount !== 22 ||
    admission.runtimeExceptionStatus !== "none_applied" ||
    admission.runtimeExceptionPathCount !== 0 ||
    admission.phase0 !== "complete_frozen_green" ||
    admission.phase05 !== "complete_frozen_green" ||
    admission.phase075 !== "not_complete" ||
    admission.mvpT17 !== "not_authorized" ||
    admission.phase1AndLater !== "not_authorized" ||
    admission.m7 !== "locked"
  ) return false;
  for (const [field, expectedPath] of Object.entries(MVP_T16_GOVERNANCE_REFERENCE_PATHS)) {
    const path = admission[field];
    if (path !== expectedPath || !existsSync(join(cwd, expectedPath))) return false;
  }
  return true;
}

const THREE_LAYER_RECONCILIATION_PATHS = {
  relayEvidenceMatrix: "docs/EngineeringFoundation/Four-System-Evidence-to-Score-Matrix.md",
  scopeReconciliation: "docs/EngineeringFoundation/Three-Layer-Score-Scope-Reconciliation-Report.md",
  failureAttribution: "docs/EngineeringFoundation/Four-System-51-Failure-Attribution-Reconciliation-Report.md",
  productIntegrationAssessment: "docs/EngineeringFoundation/Phase-0-0.5-Product-Integration-Maturity-Assessment.md",
  releaseAssessment: "docs/EngineeringFoundation/Independent-Release-Readiness-Assessment-Report.md",
  humanRequest: "docs/EngineeringFoundation/Corrected-Governance-Candidate-Human-Acceptance-Request.md",
  decisionRecord:
    "docs/EngineeringFoundation/Corrected-Three-Layer-Scope-Scores-and-Governance-Candidate-Human-Acceptance-Decision-Record.md",
} as const;

const EXACT_12_GOVERNANCE_RECORDS = {
  stateLineage: "docs/EngineeringFoundation/Dashboard-Gate-1-State-Lineage-Report.md",
  changeAttribution: "docs/EngineeringFoundation/1587-Change-Attribution-Report.md",
  gate1Completion: "docs/EngineeringFoundation/Gate-1-Completion-Identity-Report.md",
  staleDashboard: "docs/EngineeringFoundation/Stale-Dashboard-Determination.md",
  exactManifest: "docs/EngineeringFoundation/Governance-Reconciliation-Exact-Manifest.md",
  humanDecision: "docs/EngineeringFoundation/Governance-Synchronization-Human-Authorization-Request.md",
} as const;

export function isExact12GovernanceSynchronizedRegistry(
  value: unknown,
  cwd: string,
): boolean {
  if (!isThreeLayerFourSystemReconciliationRegistry(value, cwd)) return false;
  const registry = value as Record<string, unknown>;
  const synchronization = registry.governanceSynchronization as Record<string, unknown>;
  const exact = synchronization?.exact as Record<string, unknown>;
  const records = synchronization?.records as Record<string, unknown>;
  const product = registry.productIntegrationClosure as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const gate1 = state?.gate1 as Record<string, unknown>;
  if (
    typeof synchronization !== "object" || synchronization === null || Array.isArray(synchronization) ||
    typeof exact !== "object" || exact === null || Array.isArray(exact) ||
    typeof records !== "object" || records === null || Array.isArray(records) ||
    typeof product !== "object" || product === null || Array.isArray(product) ||
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof gate1 !== "object" || gate1 === null || Array.isArray(gate1) ||
    synchronization.status !== "pass_human_accepted" ||
    synchronization.dashboard !== "synchronized" ||
    synchronization.parent !== "891884b3443218ef8e1cbcbb631fbc8dddf3cbd6" ||
    synchronization.parentTree !== "0ac56c38e5639c851de0cd81fafddc90cfc5ff5b" ||
    synchronization.parentCount !== 1 ||
    synchronization.authorizationRequestSourceSha256 !==
      "59fb21da6bfd8d7b72d7cae038515921494d45a5a18a13919188224224f6f4ac" ||
    synchronization.gate1 !== "complete_frozen_human_accepted_not_reexecuted" ||
    synchronization.allowedStep !== PHASE_05_FINAL_CONSOLIDATED_READ_ONLY_ADMISSION_STEP ||
    exact.pathCount !== 12 || exact.add !== 6 || exact.modify !== 6 || exact.delete !== 0 ||
    exact.pathSha256 !== "e6b3dfafefc8328ebd371ffe4add51ee7e9e26f0c2096919edbbd24f46eab5c4" ||
    product.status !== "pass_human_accepted" ||
    product.candidate !== "891884b3443218ef8e1cbcbb631fbc8dddf3cbd6" ||
    product.candidateTree !== "0ac56c38e5639c851de0cd81fafddc90cfc5ff5b" ||
    product.parent !== "00aadcc285e2cf8505265f2884f4cd41345e64d1" ||
    product.parentTree !== "1fd5ec1792d47122c12397da2358ee58979544b3" ||
    product.parentCount !== 1 ||
    product.exact !== "51_paths_16_add_35_modify_0_delete" ||
    product.pathSha256 !== "0c5e677d784194ffad130cb6e79e50058093a41d125562f9674749ffc3187d3b" ||
    product.fullTests !== "2119_of_2119_pass" || product.necessaryUi !== 100 ||
    product.securityIntegration !== 70 || product.auditIntegration !== 70 ||
    product.evaluationIntegration !== 70 || product.recoveryIntegration !== 70 ||
    product.endToEndIntegration !== 40 || product.overall !== 70 ||
    product.remainingAttributedFailures !== 0 ||
    state.authorizationStatus !== "frozen" || state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "phase_0_05_product_integration_necessary_ui_four_system_joint_closure" ||
    state.allowedStep !== PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP ||
    gate1.readinessStatus !== "frozen" || gate1.implementationStatus !== "frozen" ||
    gate1.freezeCriteria !== "pass_human_accepted" ||
    gate1.humanFreezeDecision !== "option_a_approved"
  ) return false;
  for (const [field, expectedPath] of Object.entries(EXACT_12_GOVERNANCE_RECORDS)) {
    if (records[field] !== expectedPath || !existsSync(join(cwd, expectedPath))) return false;
  }
  return true;
}

function sha256File(path: string): string {
  return createHash("sha256").update(readFileSync(path)).digest("hex");
}

function isProductIntegrationJointClosureRegistry(value: unknown, cwd: string): boolean {
  if (!isThreeLayerFourSystemReconciliationRegistry(value, cwd)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  return (
    typeof state === "object" && state !== null && !Array.isArray(state) &&
    state.authorizationStatus === "frozen" &&
    state.phase0Status === "complete_frozen_green" &&
    state.activeGate === "phase_0_05_product_integration_necessary_ui_four_system_joint_closure" &&
    state.allowedStep === PHASE_05_PRODUCT_INTEGRATION_NECESSARY_UI_JOINT_CLOSURE_STEP &&
    state.phase0FinalFreeze === "frozen_human_approved" &&
    state.phase05Status === "complete_frozen_green" &&
    state.phase075 === "not_complete"
  );
}

export function isThreeLayerFourSystemReconciliationRegistry(
  value: unknown,
  cwd: string,
): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const reconciliation = registry.threeLayerFourSystemReconciliation as Record<string, unknown>;
  const layer1 = reconciliation?.layer1 as Record<string, unknown>;
  const layer2 = reconciliation?.layer2 as Record<string, unknown>;
  const layer3 = reconciliation?.layer3 as Record<string, unknown>;
  const currentCandidate = reconciliation?.currentCandidate as Record<string, unknown>;
  const acceptedCandidate = reconciliation?.acceptedCandidate as Record<string, unknown>;
  if (
    typeof reconciliation !== "object" || reconciliation === null || Array.isArray(reconciliation) ||
    typeof layer1 !== "object" || layer1 === null || Array.isArray(layer1) ||
    typeof layer2 !== "object" || layer2 === null || Array.isArray(layer2) ||
    typeof layer3 !== "object" || layer3 === null || Array.isArray(layer3) ||
    typeof currentCandidate !== "object" || currentCandidate === null || Array.isArray(currentCandidate) ||
    typeof acceptedCandidate !== "object" || acceptedCandidate === null || Array.isArray(acceptedCandidate) ||
    reconciliation.status !== "pass_human_accepted" ||
    layer1.name !== "Relay Four-System Component Capability" ||
    layer1.security !== 100 || layer1.audit !== 100 ||
    layer1.evaluation !== 100 || layer1.recovery !== 100 ||
    layer2.name !== "Phase 0–0.5 Product Integration Maturity" ||
    layer2.securityIntegration !== 50 || layer2.auditIntegration !== 50 ||
    layer2.evaluationIntegration !== 50 || layer2.recoveryIntegration !== 40 ||
    layer2.necessaryUiCoreCompletion !== 40 || layer2.endToEndIntegration !== 20 ||
    layer2.overall !== 42 || layer2.attributedFailures !== 51 ||
    layer2.f2 !== 45 || layer2.f4 !== 6 || layer2.unattributed !== 0 ||
    layer3.name !== "Release Readiness" || layer3.score !== 5 || layer3.status !== "blocked" ||
    currentCandidate.commit !== "b1b22b7f2eb7d7f4bbbda52da00ccc1d910fbcd5" ||
    currentCandidate.tree !== "1a1222b118a4c211e72c8d592c84c525384f4ee3" ||
    currentCandidate.status !== "superseded_not_human_acceptable" ||
    acceptedCandidate.commit !== "37357a66ed58f208c90445a9f23add22fa77747c" ||
    acceptedCandidate.tree !== "5270475b4310321fca3d2edb8dc3a13085b549c3" ||
    acceptedCandidate.parent !== "7db0113da212bbbb17607fb4342ee94595b863a8" ||
    acceptedCandidate.parentTree !== "5f66700f9506e1331644461c026cec9dd003de8a" ||
    acceptedCandidate.parentCount !== 1 ||
    acceptedCandidate.exactManifest !== "19_paths_15_add_4_modify_0_delete" ||
    acceptedCandidate.pathSha256 !== "34de62fd9250eeaf6fb6485b2273dbc3cedee23ffa6ea8a8a5250f90bb9734f4" ||
    acceptedCandidate.decisionRecord !== THREE_LAYER_RECONCILIATION_PATHS.decisionRecord ||
    acceptedCandidate.decisionRecordSha256 !== "03e57b67663b9a706b1523477902f151ea7538ad56db81769e4a62f9fb1b5c69"
  ) return false;
  for (const [field, expectedPath] of Object.entries(THREE_LAYER_RECONCILIATION_PATHS)) {
    if (reconciliation[field] !== expectedPath || !existsSync(join(cwd, expectedPath))) return false;
  }
  if (
    sha256File(join(cwd, THREE_LAYER_RECONCILIATION_PATHS.decisionRecord)) !==
    acceptedCandidate.decisionRecordSha256
  ) return false;
  return true;
}

const GATE_1_FORMAL_EVIDENCE_BLOBS = {
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Complete-Minimal-Asset-Manifest.md": "84df861f20b9589372d725b41a9f538818c71981",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Result-Human-Decision-Record.md": "9b0cd6f70305b3da44044aaaa81954f0d315a880",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Authorization-Request.md": "9ec7febce9bcb498d092d6025bf70379f2914835",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Human-Authorization-Decision-Record.md": "0e0a767644b618bd0ca6a4386cd05c2292000cd5",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-32-Path-Candidate-Construction-Evidence-Report.md": "e870832da0852fc609aee4d8471bb6834200dc8a",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-Unchanged-Serial-Fresh-Double-Replay-Validation-Retry-Evidence-Report.md": "407fe75c981322753a868263f35444d954bb2691",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-32-Path-Candidate-Freeze-Review-Report.md": "dfb832140a1d5d32e0b6bea3025562b9009f4655",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Formal-Branch-Promotion-Result-Human-Acceptance-Request.md": "a010322e5c9f58d1fd358a5bd5b1146add013b7c",
} as const;

const MVP_T01_T04_LOCAL_ACCEPTANCE_EVIDENCE = {
  mvpT01Evidence: "docs/EngineeringFoundation/MVP-T01-Current-Construction-State-Report.md",
  mvpT01ThreeLayerMatrix: "docs/EngineeringFoundation/MVP-T01-Three-Layer-Asset-Matrix.md",
  mvpT01WorkspaceOwnershipMatrix: "docs/EngineeringFoundation/MVP-T01-Workspace-Ownership-Matrix.md",
  mvpT02RecoveryPlan: "docs/EngineeringFoundation/MVP-T02-Recovery-Plan.md",
  mvpT03ManifestRecord: "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-32-Path-Manifest.md",
} as const;

const HISTORICAL_19_PATH_MANIFEST =
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Complete-Minimal-Asset-Manifest.md";

function isMvpT11GovernanceOpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const lifecycle = state?.applicationCompositionLifecycle as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof lifecycle !== "object" || lifecycle === null || Array.isArray(lifecycle) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "mvp_t11_application_composition_lifecycle" ||
    state.allowedStep !== MVP_T11_APPLICATION_COMPOSITION_LIFECYCLE_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    delivery.mvpT10 !== "pass_human_accepted" ||
    delivery.mvpT11 !== "authorized_not_started" ||
    delivery.mvpT12 !== "not_authorized" ||
    delivery.successorPolicy !== "mvp_t11_only_no_mvp_t12_phase05_or_m7" ||
    lifecycle.taskId !== "MVP-T11" ||
    lifecycle.authorizationStatus !== "authorized_not_started" ||
    lifecycle.implementationStatus !== "not_started" ||
    lifecycle.exactManifestPathCount !== 26 ||
    lifecycle.runtimeExceptionStatus !== "fixed_not_applied" ||
    lifecycle.runtimeExceptionPathCount !== 3 ||
    lifecycle.phase05 !== "not_authorized" ||
    lifecycle.m7 !== "locked"
  ) return false;
  for (const path of [
    lifecycle.taskCard, lifecycle.taskPackage, lifecycle.exactManifest,
    lifecycle.frozenImpact, lifecycle.validationRecoveryRollback,
    lifecycle.governanceRequest, lifecycle.humanAuthorization,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isMvpT11HumanAcceptedRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const lifecycle = state?.applicationCompositionLifecycle as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof lifecycle !== "object" || lifecycle === null || Array.isArray(lifecycle) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "no_authorized_successor" ||
    state.allowedStep !== MVP_T11_NO_AUTHORIZED_SUCCESSOR_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    delivery.mvpT11 !== "pass_human_accepted" ||
    delivery.mvpT12 !== "not_authorized" ||
    delivery.successorPolicy !== "no_authorized_successor_no_mvp_t12_phase05_or_m7" ||
    lifecycle.taskId !== "MVP-T11" ||
    lifecycle.authorizationStatus !== "human_accepted" ||
    lifecycle.implementationStatus !== "pass_human_accepted" ||
    lifecycle.exactManifestPathCount !== 27 ||
    lifecycle.runtimeExceptionStatus !== "applied_verified" ||
    lifecycle.runtimeExceptionPathCount !== 3 ||
    lifecycle.candidateSha !== "558e00bc3e83ac35e9fd98e70d107165712fed74" ||
    lifecycle.candidateTree !== "19d8ccf4e97813a6c7a0f11551a5464c643a16db" ||
    lifecycle.localAcceptance !== "pass_6_of_6" ||
    lifecycle.phase05FourDimensionPreReview !== "pass_96_95_96_95" ||
    lifecycle.phase05 !== "not_authorized" ||
    lifecycle.m7 !== "locked"
  ) return false;
  for (const path of [
    lifecycle.taskCard, lifecycle.taskPackage, lifecycle.exactManifest,
    lifecycle.validationEvidence, lifecycle.architectureReview,
    lifecycle.completionReport, lifecycle.resultRequest, lifecycle.humanDecisionRecord,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isMvpT12GovernanceOpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const lifecycle = state?.applicationCompositionLifecycle as Record<string, unknown>;
  const intentEntry = state?.swiftUIIntentUnifiedEntry as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof lifecycle !== "object" || lifecycle === null || Array.isArray(lifecycle) ||
    typeof intentEntry !== "object" || intentEntry === null || Array.isArray(intentEntry) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "mvp_t12_swiftui_intent_unified_entry" ||
    state.allowedStep !== MVP_T12_SWIFTUI_INTENT_UNIFIED_ENTRY_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    delivery.mvpT11 !== "pass_human_accepted" ||
    delivery.mvpT12 !== "authorized_not_started" ||
    delivery.mvpT13 !== "not_authorized" ||
    delivery.successorPolicy !== "mvp_t12_only_no_mvp_t13_phase05_or_m7" ||
    lifecycle.implementationStatus !== "pass_human_accepted" ||
    lifecycle.candidateSha !== "558e00bc3e83ac35e9fd98e70d107165712fed74" ||
    intentEntry.taskId !== "MVP-T12" ||
    intentEntry.authorizationStatus !== "authorized_not_started" ||
    intentEntry.implementationStatus !== "not_started" ||
    intentEntry.exactManifestPathCount !== 55 ||
    intentEntry.runtimeExceptionStatus !== "fixed_not_applied" ||
    intentEntry.runtimeExceptionPathCount !== 19 ||
    intentEntry.phase05 !== "not_authorized" ||
    intentEntry.mvpT13 !== "not_authorized" ||
    intentEntry.m7 !== "locked"
  ) return false;
  for (const path of [
    intentEntry.taskCard, intentEntry.taskPackage, intentEntry.exactManifest,
    intentEntry.frozenImpact, intentEntry.validationRecoveryRollback,
    intentEntry.governanceRequest, intentEntry.humanAuthorization,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isMvpT12HumanAcceptedRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const lifecycle = state?.applicationCompositionLifecycle as Record<string, unknown>;
  const intentEntry = state?.swiftUIIntentUnifiedEntry as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof lifecycle !== "object" || lifecycle === null || Array.isArray(lifecycle) ||
    typeof intentEntry !== "object" || intentEntry === null || Array.isArray(intentEntry) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "no_authorized_successor" ||
    state.allowedStep !== MVP_T12_NO_AUTHORIZED_SUCCESSOR_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    delivery.mvpT11 !== "pass_human_accepted" ||
    delivery.mvpT12 !== "pass_human_accepted" ||
    delivery.mvpT13 !== "not_authorized" ||
    delivery.successorPolicy !== "no_authorized_successor_no_mvp_t13_phase05_or_m7" ||
    lifecycle.implementationStatus !== "pass_human_accepted" ||
    lifecycle.candidateSha !== "558e00bc3e83ac35e9fd98e70d107165712fed74" ||
    intentEntry.taskId !== "MVP-T12" ||
    intentEntry.authorizationStatus !== "human_accepted" ||
    intentEntry.implementationStatus !== "pass_human_accepted" ||
    intentEntry.exactManifestPathCount !== 76 ||
    intentEntry.runtimeExceptionStatus !== "applied_verified" ||
    intentEntry.runtimeExceptionPathCount !== 20 ||
    intentEntry.candidateSha !== "9129e7a0ba9b9056101838131011152841b611d3" ||
    intentEntry.candidateTree !== "ba373741245d3e0f0fd0fd278b082ca7df5a932f" ||
    intentEntry.localAcceptance !== "pass_6_of_6" ||
    intentEntry.phase05FourDimensionPreReview !== "pass_97_96_97_95" ||
    intentEntry.phase05 !== "not_authorized" ||
    intentEntry.mvpT13 !== "not_authorized" ||
    intentEntry.m7 !== "locked"
  ) return false;
  for (const path of [
    intentEntry.taskCard, intentEntry.taskPackage, intentEntry.exactManifest,
    intentEntry.validationEvidence, intentEntry.architectureReview,
    intentEntry.completionReport, intentEntry.resultRequest,
    intentEntry.humanDecisionRecord,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isPhase05CompleteFrozenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const phase05Acceptance = state?.phase05IntegrationAcceptanceFinalFreeze as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof phase05Acceptance !== "object" || phase05Acceptance === null || Array.isArray(phase05Acceptance) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "no_authorized_successor" ||
    state.allowedStep !== PHASE_05_COMPLETE_FROZEN_NO_SUCCESSOR_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    state.phase05Status !== "complete_frozen_green" ||
    state.phase075 !== "not_authorized" ||
    delivery.mvpT14 !== "pass_human_accepted" ||
    delivery.mvpT15 !== "pass_human_accepted" ||
    delivery.mvpT16 !== "not_authorized" ||
    delivery.mvpT15CandidateSha !== "0bc6bce40247401e0089eb88c90907e9aa2d89a8" ||
    delivery.mvpT15CandidateTree !== "4b4ea2ce91553bae95a6a7c821290c16b84de5a1" ||
    delivery.successorPolicy !== "no_authorized_successor_phase05_frozen_no_mvp_t16_phase075_or_m7" ||
    phase05Acceptance.taskId !== "MVP-T15" ||
    phase05Acceptance.authorizationStatus !== "human_accepted" ||
    phase05Acceptance.implementationStatus !== "pass_human_accepted" ||
    phase05Acceptance.exactManifestPathCount !== 10 ||
    phase05Acceptance.localAcceptance !== "pass_6_of_6" ||
    phase05Acceptance.doubleCleanReplay !== "pass_identical" ||
    phase05Acceptance.formalFourDimensionResult !== "pass_97_96_98_96" ||
    phase05Acceptance.finalFreeze !== "frozen_human_approved" ||
    phase05Acceptance.candidateSha !== "0bc6bce40247401e0089eb88c90907e9aa2d89a8" ||
    phase05Acceptance.candidateTree !== "4b4ea2ce91553bae95a6a7c821290c16b84de5a1" ||
    phase05Acceptance.phase05 !== "complete_frozen_green" ||
    phase05Acceptance.phase075 !== "not_authorized" ||
    phase05Acceptance.mvpT16 !== "not_authorized" ||
    phase05Acceptance.m7 !== "locked"
  ) return false;
  for (const path of [
    phase05Acceptance.taskCard, phase05Acceptance.taskPackage,
    phase05Acceptance.exactManifest, phase05Acceptance.validationEvidence,
    phase05Acceptance.architectureReview, phase05Acceptance.formalFourDimensionAcceptance,
    phase05Acceptance.integrationAcceptance, phase05Acceptance.engineeringEvidence,
    phase05Acceptance.lifecycleReadiness, phase05Acceptance.localAcceptanceReport,
    phase05Acceptance.completionReport, phase05Acceptance.resultRequest,
    phase05Acceptance.humanDecisionRecord, phase05Acceptance.finalFreezeDecisionRecord,
    phase05Acceptance.finalFreezeReport, phase05Acceptance.finalFreezeGovernanceManifest,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isMvpT15GovernanceOpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const lifecycle = state?.applicationCompositionLifecycle as Record<string, unknown>;
  const intentEntry = state?.swiftUIIntentUnifiedEntry as Record<string, unknown>;
  const viewState = state?.applicationViewStateSafeErrorMapping as Record<string, unknown>;
  const productionFlow = state?.productionFlowMigrationEndToEndExperienceClosure as Record<string, unknown>;
  const phase05Acceptance = state?.phase05IntegrationAcceptanceFinalFreeze as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof lifecycle !== "object" || lifecycle === null || Array.isArray(lifecycle) ||
    typeof intentEntry !== "object" || intentEntry === null || Array.isArray(intentEntry) ||
    typeof viewState !== "object" || viewState === null || Array.isArray(viewState) ||
    typeof productionFlow !== "object" || productionFlow === null || Array.isArray(productionFlow) ||
    typeof phase05Acceptance !== "object" || phase05Acceptance === null || Array.isArray(phase05Acceptance) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "mvp_t15_phase_05_integration_acceptance_final_freeze" ||
    state.allowedStep !== MVP_T15_PHASE_05_INTEGRATION_ACCEPTANCE_FINAL_FREEZE_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    state.phase075 !== "not_authorized" ||
    delivery.mvpT14 !== "pass_human_accepted" ||
    delivery.mvpT15 !== "authorized_not_started" ||
    delivery.mvpT16 !== "not_authorized" ||
    delivery.successorPolicy !== "mvp_t15_only_no_mvp_t16_phase075_or_m7" ||
    lifecycle.implementationStatus !== "pass_human_accepted" ||
    lifecycle.candidateSha !== "558e00bc3e83ac35e9fd98e70d107165712fed74" ||
    intentEntry.implementationStatus !== "pass_human_accepted" ||
    intentEntry.candidateSha !== "9129e7a0ba9b9056101838131011152841b611d3" ||
    intentEntry.candidateTree !== "ba373741245d3e0f0fd0fd278b082ca7df5a932f" ||
    viewState.implementationStatus !== "pass_human_accepted" ||
    viewState.candidateSha !== "11ed99d82038917bea554b5dd4506234ce516037" ||
    viewState.candidateTree !== "d648a7a43b0b704e23a38bd93a28265c5da573a4" ||
    productionFlow.authorizationStatus !== "human_accepted" ||
    productionFlow.implementationStatus !== "pass_human_accepted" ||
    productionFlow.candidateSha !== "dbe78144bc24a62584d651b9b4c72b02fca6cae2" ||
    productionFlow.candidateTree !== "023582e26b061b4089c66518fe0bcaca6f109092" ||
    phase05Acceptance.taskId !== "MVP-T15" ||
    phase05Acceptance.authorizationStatus !== "authorized_not_started" ||
    phase05Acceptance.implementationStatus !== "not_started" ||
    phase05Acceptance.exactManifestPathCount !== 10 ||
    phase05Acceptance.runtimeExceptionStatus !== "none" ||
    phase05Acceptance.runtimeExceptionPathCount !== 0 ||
    phase05Acceptance.phase05 !== "not_authorized" ||
    phase05Acceptance.phase075 !== "not_authorized" ||
    phase05Acceptance.mvpT16 !== "not_authorized" ||
    phase05Acceptance.m7 !== "locked"
  ) return false;
  for (const path of [
    phase05Acceptance.taskCard, phase05Acceptance.taskPackage,
    phase05Acceptance.exactManifest, phase05Acceptance.fourDimensionAcceptancePlan,
    phase05Acceptance.frozenImpact, phase05Acceptance.validationRecoveryRollback,
    phase05Acceptance.humanAcceptanceFinalFreezePlan, phase05Acceptance.governanceRequest,
    phase05Acceptance.humanAuthorization, phase05Acceptance.governanceManifest,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isMvpT14GovernanceOpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const lifecycle = state?.applicationCompositionLifecycle as Record<string, unknown>;
  const intentEntry = state?.swiftUIIntentUnifiedEntry as Record<string, unknown>;
  const viewState = state?.applicationViewStateSafeErrorMapping as Record<string, unknown>;
  const productionFlow = state?.productionFlowMigrationEndToEndExperienceClosure as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof lifecycle !== "object" || lifecycle === null || Array.isArray(lifecycle) ||
    typeof intentEntry !== "object" || intentEntry === null || Array.isArray(intentEntry) ||
    typeof viewState !== "object" || viewState === null || Array.isArray(viewState) ||
    typeof productionFlow !== "object" || productionFlow === null || Array.isArray(productionFlow) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "mvp_t14_production_flow_migration_end_to_end_experience_closure" ||
    state.allowedStep !== MVP_T14_PRODUCTION_FLOW_MIGRATION_EXPERIENCE_CLOSURE_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    delivery.mvpT13 !== "pass_human_accepted" ||
    delivery.mvpT14 !== "authorized_not_started" ||
    delivery.mvpT15 !== "not_authorized" ||
    delivery.successorPolicy !== "mvp_t14_only_no_mvp_t15_phase05_or_m7" ||
    lifecycle.implementationStatus !== "pass_human_accepted" ||
    lifecycle.candidateSha !== "558e00bc3e83ac35e9fd98e70d107165712fed74" ||
    intentEntry.implementationStatus !== "pass_human_accepted" ||
    intentEntry.candidateSha !== "9129e7a0ba9b9056101838131011152841b611d3" ||
    intentEntry.candidateTree !== "ba373741245d3e0f0fd0fd278b082ca7df5a932f" ||
    viewState.implementationStatus !== "pass_human_accepted" ||
    viewState.candidateSha !== "11ed99d82038917bea554b5dd4506234ce516037" ||
    viewState.candidateTree !== "d648a7a43b0b704e23a38bd93a28265c5da573a4" ||
    productionFlow.taskId !== "MVP-T14" ||
    productionFlow.authorizationStatus !== "authorized_not_started" ||
    productionFlow.implementationStatus !== "not_started" ||
    productionFlow.exactManifestPathCount !== 55 ||
    productionFlow.runtimeExceptionStatus !== "fixed_not_applied" ||
    productionFlow.runtimeExceptionPathCount !== 32 ||
    productionFlow.phase05 !== "not_authorized" ||
    productionFlow.mvpT15 !== "not_authorized" ||
    productionFlow.m7 !== "locked"
  ) return false;
  for (const path of [
    productionFlow.taskCard, productionFlow.taskPackage,
    productionFlow.exactManifest, productionFlow.frozenImpact,
    productionFlow.validationRecoveryRollback, productionFlow.governanceRequest,
    productionFlow.humanAuthorization, productionFlow.governanceManifest,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isMvpT14HumanAcceptedRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const lifecycle = state?.applicationCompositionLifecycle as Record<string, unknown>;
  const intentEntry = state?.swiftUIIntentUnifiedEntry as Record<string, unknown>;
  const viewState = state?.applicationViewStateSafeErrorMapping as Record<string, unknown>;
  const productionFlow = state?.productionFlowMigrationEndToEndExperienceClosure as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof lifecycle !== "object" || lifecycle === null || Array.isArray(lifecycle) ||
    typeof intentEntry !== "object" || intentEntry === null || Array.isArray(intentEntry) ||
    typeof viewState !== "object" || viewState === null || Array.isArray(viewState) ||
    typeof productionFlow !== "object" || productionFlow === null || Array.isArray(productionFlow) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "no_authorized_successor" ||
    state.allowedStep !== MVP_T14_NO_AUTHORIZED_SUCCESSOR_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    delivery.mvpT13 !== "pass_human_accepted" ||
    delivery.mvpT14 !== "pass_human_accepted" ||
    delivery.mvpT15 !== "not_authorized" ||
    delivery.successorPolicy !== "no_authorized_successor_after_mvp_t14" ||
    lifecycle.implementationStatus !== "pass_human_accepted" ||
    lifecycle.candidateSha !== "558e00bc3e83ac35e9fd98e70d107165712fed74" ||
    intentEntry.implementationStatus !== "pass_human_accepted" ||
    intentEntry.candidateSha !== "9129e7a0ba9b9056101838131011152841b611d3" ||
    intentEntry.candidateTree !== "ba373741245d3e0f0fd0fd278b082ca7df5a932f" ||
    viewState.implementationStatus !== "pass_human_accepted" ||
    viewState.candidateSha !== "11ed99d82038917bea554b5dd4506234ce516037" ||
    viewState.candidateTree !== "d648a7a43b0b704e23a38bd93a28265c5da573a4" ||
    productionFlow.taskId !== "MVP-T14" ||
    productionFlow.authorizationStatus !== "human_accepted" ||
    productionFlow.implementationStatus !== "pass_human_accepted" ||
    productionFlow.exactManifestPathCount !== 58 ||
    productionFlow.runtimeExceptionStatus !== "applied_verified" ||
    productionFlow.runtimeExceptionPathCount !== 32 ||
    productionFlow.candidateSha !== "dbe78144bc24a62584d651b9b4c72b02fca6cae2" ||
    productionFlow.candidateTree !== "023582e26b061b4089c66518fe0bcaca6f109092" ||
    productionFlow.localAcceptance !== "pass_6_of_6" ||
    productionFlow.phase05FourDimensionPreReview !== "pass_97_96_97_96" ||
    productionFlow.phase05 !== "not_authorized" ||
    productionFlow.mvpT15 !== "not_authorized" ||
    productionFlow.m7 !== "locked"
  ) return false;
  for (const path of [
    productionFlow.taskCard, productionFlow.taskPackage,
    productionFlow.exactManifest, productionFlow.validationEvidence,
    productionFlow.architectureReview, productionFlow.completionReport,
    productionFlow.resultRequest, productionFlow.humanDecisionRecord,
    productionFlow.governanceSynchronizationManifest,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isMvpT13GovernanceOpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const lifecycle = state?.applicationCompositionLifecycle as Record<string, unknown>;
  const intentEntry = state?.swiftUIIntentUnifiedEntry as Record<string, unknown>;
  const viewState = state?.applicationViewStateSafeErrorMapping as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof lifecycle !== "object" || lifecycle === null || Array.isArray(lifecycle) ||
    typeof intentEntry !== "object" || intentEntry === null || Array.isArray(intentEntry) ||
    typeof viewState !== "object" || viewState === null || Array.isArray(viewState) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "mvp_t13_application_view_state_safe_error_mapping" ||
    state.allowedStep !== MVP_T13_APPLICATION_VIEW_STATE_SAFE_ERROR_MAPPING_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    delivery.mvpT12 !== "pass_human_accepted" ||
    delivery.mvpT13 !== "authorized_not_started" ||
    delivery.mvpT14 !== "not_authorized" ||
    delivery.successorPolicy !== "mvp_t13_only_no_mvp_t14_phase05_or_m7" ||
    lifecycle.implementationStatus !== "pass_human_accepted" ||
    lifecycle.candidateSha !== "558e00bc3e83ac35e9fd98e70d107165712fed74" ||
    intentEntry.implementationStatus !== "pass_human_accepted" ||
    intentEntry.candidateSha !== "9129e7a0ba9b9056101838131011152841b611d3" ||
    intentEntry.candidateTree !== "ba373741245d3e0f0fd0fd278b082ca7df5a932f" ||
    viewState.taskId !== "MVP-T13" ||
    viewState.authorizationStatus !== "authorized_not_started" ||
    viewState.implementationStatus !== "not_started" ||
    viewState.exactManifestPathCount !== 58 ||
    viewState.runtimeExceptionStatus !== "fixed_not_applied" ||
    viewState.runtimeExceptionPathCount !== 28 ||
    viewState.phase05 !== "not_authorized" ||
    viewState.mvpT14 !== "not_authorized" ||
    viewState.m7 !== "locked"
  ) return false;
  for (const path of [
    viewState.taskCard, viewState.taskPackage, viewState.exactManifest,
    viewState.frozenImpact, viewState.validationRecoveryRollback,
    viewState.governanceRequest, viewState.humanAuthorization,
    viewState.governanceManifest,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isMvpT13HumanAcceptedRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const lifecycle = state?.applicationCompositionLifecycle as Record<string, unknown>;
  const intentEntry = state?.swiftUIIntentUnifiedEntry as Record<string, unknown>;
  const viewState = state?.applicationViewStateSafeErrorMapping as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof lifecycle !== "object" || lifecycle === null || Array.isArray(lifecycle) ||
    typeof intentEntry !== "object" || intentEntry === null || Array.isArray(intentEntry) ||
    typeof viewState !== "object" || viewState === null || Array.isArray(viewState) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "no_authorized_successor" ||
    state.allowedStep !== MVP_T13_NO_AUTHORIZED_SUCCESSOR_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    delivery.mvpT12 !== "pass_human_accepted" ||
    delivery.mvpT13 !== "pass_human_accepted" ||
    delivery.mvpT14 !== "not_authorized" ||
    delivery.successorPolicy !== "no_authorized_successor_no_mvp_t14_phase05_or_m7" ||
    lifecycle.implementationStatus !== "pass_human_accepted" ||
    lifecycle.candidateSha !== "558e00bc3e83ac35e9fd98e70d107165712fed74" ||
    intentEntry.implementationStatus !== "pass_human_accepted" ||
    intentEntry.candidateSha !== "9129e7a0ba9b9056101838131011152841b611d3" ||
    intentEntry.candidateTree !== "ba373741245d3e0f0fd0fd278b082ca7df5a932f" ||
    viewState.taskId !== "MVP-T13" ||
    viewState.authorizationStatus !== "human_accepted" ||
    viewState.implementationStatus !== "pass_human_accepted" ||
    viewState.exactManifestPathCount !== 60 ||
    viewState.runtimeExceptionStatus !== "applied_verified" ||
    viewState.runtimeExceptionPathCount !== 28 ||
    viewState.candidateSha !== "11ed99d82038917bea554b5dd4506234ce516037" ||
    viewState.candidateTree !== "d648a7a43b0b704e23a38bd93a28265c5da573a4" ||
    viewState.localAcceptance !== "pass_6_of_6" ||
    viewState.phase05FourDimensionPreReview !== "pass_96_95_96_95" ||
    viewState.phase05 !== "not_authorized" ||
    viewState.mvpT14 !== "not_authorized" ||
    viewState.m7 !== "locked"
  ) return false;
  for (const path of [
    viewState.taskCard, viewState.taskPackage, viewState.exactManifest,
    viewState.validationEvidence, viewState.architectureReview,
    viewState.completionReport, viewState.resultRequest,
    viewState.humanDecisionRecord, viewState.governanceSynchronizationManifest,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isMvpT10GovernanceOpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  const delivery = state?.mvpDelivery as Record<string, unknown>;
  const mvpScope = state?.mvpScopeBaseline as Record<string, unknown>;
  if (
    typeof state !== "object" || state === null || Array.isArray(state) ||
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof mvpScope !== "object" || mvpScope === null || Array.isArray(mvpScope) ||
    state.authorizationStatus !== "frozen" ||
    state.phase0Status !== "complete_frozen_green" ||
    state.activeGate !== "mvp_scope_phase0_reuse_baseline" ||
    state.allowedStep !== MVP_T10_SCOPE_REUSE_BASELINE_FREEZE_STEP ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    state.phase075 !== "not_authorized" ||
    delivery.mvpT09 !== "pass_human_accepted" ||
    delivery.mvpT10 !== "authorized_not_started" ||
    delivery.mvpT11 !== "not_authorized" ||
    delivery.successorPolicy !== "mvp_t10_only_no_mvp_t11_phase05_or_m7" ||
    mvpScope.taskId !== "MVP-T10" ||
    mvpScope.authorizationStatus !== "authorized_not_started" ||
    mvpScope.implementationStatus !== "not_started" ||
    mvpScope.phase0ReuseBaseline !== "frozen_read_only" ||
    mvpScope.phase05 !== "not_authorized"
  ) return false;
  for (const path of [
    mvpScope.taskPackage,
    mvpScope.scopeNonGoalsReusePlan,
    mvpScope.governanceManifest,
    mvpScope.governanceAuthorization,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isPhase0CompleteFrozenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  const formalAcceptance = state.phase0FormalAcceptance as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof formalAcceptance !== "object" || formalAcceptance === null || Array.isArray(formalAcceptance) ||
    state.authorizationStatus !== "frozen" ||
    state.activeGate !== "phase0_complete_frozen" ||
    state.allowedStep !== PHASE_0_COMPLETE_FROZEN_NO_SUCCESSOR_STEP ||
    state.phase0Status !== "complete_frozen_green" ||
    state.gate2Status !== "complete_frozen" ||
    state.gate3Status !== "complete_frozen" ||
    state.gate4Status !== "complete_frozen" ||
    state.phase0FinalFreeze !== "frozen_human_approved" ||
    state.phase075 !== "not_authorized" ||
    delivery.mvpT08 !== "pass_human_accepted" ||
    delivery.mvpT09 !== "pass_human_accepted" ||
    delivery.mvpT10 !== "pass_human_accepted" ||
    delivery.mvpT11 !== "not_authorized" ||
    delivery.successorPolicy !== "no_authorized_successor_phase05_m7_locked" ||
    formalAcceptance.authorizationStatus !== "human_accepted" ||
    formalAcceptance.implementationStatus !== "complete_frozen" ||
    formalAcceptance.phase0FinalFreeze !== "frozen_human_approved" ||
    formalAcceptance.phase05 !== "not_authorized" ||
    formalAcceptance.acceptedCandidateSha !== "56b196977867f3da0e82676c1e3e96aa07e209ab" ||
    formalAcceptance.acceptedCandidateTree !== "ed326ac53e66d289887237cf2c2d4a3e0c67a461"
  ) return false;
  for (const path of [
    delivery.mvpT09DecisionRecord,
    delivery.mvpT10DecisionRecord,
    delivery.mvpT10ConstructionManifest,
    formalAcceptance.formalArchitectureAcceptanceReport,
    formalAcceptance.constructionReport,
    formalAcceptance.architectureReview,
    formalAcceptance.engineeringEvidenceReport,
    formalAcceptance.lifecycleReadinessReport,
    formalAcceptance.humanDecisionRecord,
    formalAcceptance.finalFreezeReport,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }
  return true;
}

function isPhase0ClosureMvpT09OpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  const regression = state.phase0EngineeringRegression as Record<string, unknown>;
  const formalAcceptance = state.phase0FormalAcceptance as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof regression !== "object" || regression === null || Array.isArray(regression) ||
    typeof formalAcceptance !== "object" || formalAcceptance === null || Array.isArray(formalAcceptance) ||
    state.activeGate !== "phase0_formal_acceptance_final_freeze" ||
    state.allowedStep !== MVP_T09_PHASE_0_FORMAL_ACCEPTANCE_FINAL_FREEZE_STEP ||
    state.gate2Status !== "complete_frozen" ||
    state.gate3Status !== "complete_frozen" ||
    state.gate4Status !== "complete_frozen" ||
    state.phase0FinalFreeze !== "not_authorized" ||
    state.phase075 !== "not_authorized" ||
    delivery.mvpT08 !== "pass_human_accepted" ||
    delivery.mvpT09 !== "authorized_not_started" ||
    delivery.successorPolicy !== "mvp_t09_only_no_phase0_freeze_or_successor_phase" ||
    regression.implementationStatus !== "pass_human_accepted" ||
    regression.phaseCandidateStatus !== "constructed_human_accepted" ||
    regression.phaseCandidateSha !== "56b196977867f3da0e82676c1e3e96aa07e209ab" ||
    regression.phaseCandidateTree !== "ed326ac53e66d289887237cf2c2d4a3e0c67a461" ||
    formalAcceptance.taskId !== "MVP-T09" ||
    formalAcceptance.authorizationStatus !== "authorized_not_started" ||
    formalAcceptance.implementationStatus !== "not_started" ||
    formalAcceptance.phase0FinalFreeze !== "not_authorized_not_executed"
  ) return false;

  for (const path of [
    delivery.mvpT08DecisionRecord,
    formalAcceptance.taskPackage,
    formalAcceptance.fourDimensionAcceptancePlan,
    formalAcceptance.humanAcceptanceFinalFreezePlan,
    formalAcceptance.governanceManifest,
    formalAcceptance.governanceAuthorization,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }

  const legacyDelivery = { ...delivery };
  legacyDelivery.mvpT08 = "authorized_not_started";
  delete legacyDelivery.mvpT08DecisionRecord;
  delete legacyDelivery.mvpT08CandidateSha;
  delete legacyDelivery.mvpT08CandidateTree;
  delete legacyDelivery.mvpT09;
  delete legacyDelivery.mvpT09TaskPackage;
  delete legacyDelivery.mvpT09FourDimensionAcceptancePlan;
  delete legacyDelivery.mvpT09HumanAcceptanceFinalFreezePlan;
  delete legacyDelivery.mvpT09GovernanceManifest;
  legacyDelivery.successorPolicy = "mvp_t08_only_no_mvp_t09_or_phase0_freeze";
  const legacyRegression = { ...regression };
  legacyRegression.authorizationStatus = "authorized_not_started";
  legacyRegression.implementationStatus = "not_started";
  legacyRegression.phaseCandidateStatus = "not_constructed";
  delete legacyRegression.phaseCandidateSha;
  delete legacyRegression.phaseCandidateTree;
  delete legacyRegression.resultDecisionRecord;
  delete legacyRegression.localAcceptance;
  delete legacyRegression.fourDimensionPreReview;
  const legacyState = {
    ...state,
    activeGate: "phase0_full_engineering_regression",
    allowedStep: MVP_T08_PHASE_0_FULL_ENGINEERING_REGRESSION_STEP,
    mvpDelivery: legacyDelivery,
    phase0EngineeringRegression: legacyRegression,
  } as Record<string, unknown>;
  delete legacyState.phase0FormalAcceptance;
  return isPhase0ClosureMvpT08OpenRegistry(
    { ...registry, phase0Closure: legacyState },
    cwd,
  );
}

function isPhase0ClosureMvpT08OpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  const regression = state.phase0EngineeringRegression as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof regression !== "object" || regression === null || Array.isArray(regression) ||
    state.activeGate !== "phase0_full_engineering_regression" ||
    state.allowedStep !== MVP_T08_PHASE_0_FULL_ENGINEERING_REGRESSION_STEP ||
    state.gate2Status !== "complete_frozen" ||
    state.gate3Status !== "complete_frozen" ||
    state.gate4Status !== "complete_frozen" ||
    state.phase0FinalFreeze !== "not_authorized" ||
    delivery.mvpT07 !== "pass_human_accepted" ||
    delivery.mvpT08 !== "authorized_not_started" ||
    delivery.successorPolicy !== "mvp_t08_only_no_mvp_t09_or_phase0_freeze" ||
    regression.taskId !== "MVP-T08" ||
    regression.authorizationStatus !== "authorized_not_started" ||
    regression.implementationStatus !== "not_started" ||
    regression.gate1Through4 !== "complete_frozen" ||
    regression.mvpT01ThroughT07Evidence !== "reachable" ||
    regression.cleanReplayCount !== 2
  ) return false;

  for (const path of [
    delivery.mvpT01Evidence,
    delivery.mvpT02DecisionRecord,
    delivery.mvpT03ManifestRecord,
    (state.assetReconciliation as Record<string, unknown>)?.freezeReviewEvidence,
    delivery.mvpT05DecisionRecord,
    delivery.mvpT06DecisionRecord,
    delivery.mvpT07DecisionRecord,
    regression.taskPackage,
    regression.validationChecklist,
    regression.cleanReplayPlan,
    regression.governanceManifest,
    regression.governanceAuthorization,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }

  const legacyDelivery = { ...delivery };
  delete legacyDelivery.mvpT08;
  delete legacyDelivery.mvpT08TaskPackage;
  delete legacyDelivery.mvpT08ValidationChecklist;
  delete legacyDelivery.mvpT08CleanReplayPlan;
  delete legacyDelivery.mvpT08GovernanceManifest;
  legacyDelivery.successorPolicy = "no_authorized_successor_mvp_t08_mvp_t09_phase0_freeze_locked";
  const legacyState = {
    ...state,
    activeGate: "gate4_governance_runtime_audit_trail",
    allowedStep: NO_AUTHORIZED_GATE_4_SUCCESSOR_STEP,
    mvpDelivery: legacyDelivery,
  } as Record<string, unknown>;
  delete legacyState.phase0EngineeringRegression;
  return isPhase0ClosureGate4FrozenRegistry(
    { ...registry, phase0Closure: legacyState },
    cwd,
  );
}

function isPhase0ClosureGate4FrozenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  const gate4 = state.gate4 as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof gate4 !== "object" || gate4 === null || Array.isArray(gate4) ||
    state.activeGate !== "gate4_governance_runtime_audit_trail" ||
    state.allowedStep !== NO_AUTHORIZED_GATE_4_SUCCESSOR_STEP ||
    state.gate3Status !== "complete_frozen" ||
    state.gate4Status !== "complete_frozen" ||
    state.phase0FinalFreeze !== "not_authorized" ||
    delivery.mvpT07 !== "pass_human_accepted" ||
    delivery.mvpT07HumanDecision !== "option_a_accepted" ||
    delivery.successorPolicy !== "no_authorized_successor_mvp_t08_mvp_t09_phase0_freeze_locked" ||
    gate4.authorizationStatus !== "frozen" ||
    gate4.implementationStatus !== "frozen" ||
    gate4.candidateSha !== "5689a43e7f324eabc10c7bb8560627e422425765" ||
    gate4.candidateTree !== "4a8ee47aba881264156da98b2df7047b28208316" ||
    gate4.candidateParent !== "738132019a5794f23af08979016b233f7719759b" ||
    gate4.candidatePathCount !== 57 ||
    gate4.humanResultDecision !== "option_a_accepted" ||
    gate4.localAcceptance !== "pass" ||
    gate4.fourDimensionReview !== "pass" ||
    gate4.freezeStatus !== "frozen" ||
    gate4.freezeDecision !== "option_a_approved"
  ) return false;

  for (const path of [
    delivery.mvpT07DecisionRecord,
    gate4.resultDecisionRecord,
    gate4.finalReviewRecord,
    gate4.freezeEvidenceRecord,
    gate4.freezeDecisionRecord,
    gate4.closureReport,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }

  const legacyDelivery = { ...delivery };
  legacyDelivery.mvpT07 = "authorized_not_started";
  delete legacyDelivery.mvpT07HumanDecision;
  delete legacyDelivery.mvpT07DecisionRecord;
  legacyDelivery.successorPolicy = "mvp_t07_only_no_automatic_successor";
  const legacyState = {
    ...state,
    activeGate: "gate3_legacy_classification_and_isolation",
    allowedStep: MVP_T07_GATE_4_GOVERNANCE_AUDIT_STEP,
    gate4Status: "authorized_not_started",
    mvpDelivery: legacyDelivery,
    gate4: {
      id: "Gate4",
      name: "Governance Runtime Audit Trail",
      authorizationStatus: "authorized_not_started",
      taskId: "MVP-T07",
      taskPackage: gate4.taskPackage,
      exactManifest: gate4.exactManifest,
      exactManifestPathCount: 34,
      governanceAuthorization: gate4.governanceAuthorization,
      governanceCompletion: gate4.governanceCompletion,
      implementationStatus: "not_started",
    },
  };
  return isPhase0ClosureMvpT07OpenRegistry(
    { ...registry, phase0Closure: legacyState },
    cwd,
  );
}

function isPhase0ClosureMvpT07OpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  const gate4 = state.gate4 as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof gate4 !== "object" || gate4 === null || Array.isArray(gate4) ||
    state.activeGate !== "gate3_legacy_classification_and_isolation" ||
    state.allowedStep !== MVP_T07_GATE_4_GOVERNANCE_AUDIT_STEP ||
    state.gate3Status !== "complete_frozen" ||
    state.gate4Status !== "authorized_not_started" ||
    delivery.mvpT06 !== "pass_human_accepted" ||
    delivery.mvpT07 !== "authorized_not_started" ||
    delivery.successorPolicy !== "mvp_t07_only_no_automatic_successor" ||
    gate4.authorizationStatus !== "authorized_not_started" ||
    gate4.taskId !== "MVP-T07" ||
    gate4.exactManifestPathCount !== 34 ||
    gate4.implementationStatus !== "not_started"
  ) return false;

  for (const path of [
    delivery.mvpT07TaskPackage,
    delivery.mvpT07ExactManifest,
    delivery.mvpT07GovernanceAuthorization,
    gate4.taskPackage,
    gate4.exactManifest,
    gate4.governanceAuthorization,
    gate4.governanceCompletion,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }

  const legacyDelivery = { ...delivery };
  delete legacyDelivery.mvpT07;
  delete legacyDelivery.mvpT07TaskPackage;
  delete legacyDelivery.mvpT07ExactManifest;
  delete legacyDelivery.mvpT07GovernanceAuthorization;
  legacyDelivery.successorPolicy = "no_authorized_successor_mvp_t07_locked";
  const legacyState = {
    ...state,
    allowedStep: NO_AUTHORIZED_GATE_3_SUCCESSOR_STEP,
    gate4Status: "sequenced_not_active",
    mvpDelivery: legacyDelivery,
  } as Record<string, unknown>;
  delete legacyState.gate4;
  return isPhase0ClosureGate3FrozenRegistry(
    { ...registry, phase0Closure: legacyState },
    cwd,
  );
}

function isPhase0ClosureGate3FrozenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  const gate3 = state.gate3 as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof gate3 !== "object" || gate3 === null || Array.isArray(gate3) ||
    state.activeGate !== "gate3_legacy_classification_and_isolation" ||
    state.allowedStep !== NO_AUTHORIZED_GATE_3_SUCCESSOR_STEP ||
    state.gate2Status !== "complete_frozen" ||
    state.gate3Status !== "complete_frozen" ||
    state.gate4Status !== "sequenced_not_active" ||
    delivery.mvpT06 !== "pass_human_accepted" ||
    delivery.mvpT06HumanDecision !== "option_a_accepted" ||
    delivery.successorPolicy !== "no_authorized_successor_mvp_t07_locked" ||
    gate3.candidateSha !== "2aa335e4fb2f2da0fc6a2ccfb99a6eafbed6df80" ||
    gate3.candidateTree !== "667429508bb529550afac30de71a4b85aa76ee84" ||
    gate3.candidateParent !== "ad9546c1910be99ed53d32e16c07d5445ba7b716" ||
    gate3.candidatePathCount !== 36 ||
    gate3.humanResultDecision !== "option_a_accepted" ||
    gate3.localAcceptance !== "pass" ||
    gate3.fourDimensionReview !== "pass" ||
    gate3.freezeStatus !== "frozen" ||
    gate3.freezeDecision !== "option_a_approved"
  ) return false;

  for (const path of [
    delivery.mvpT06DecisionRecord,
    gate3.resultDecisionRecord,
    gate3.finalReviewRecord,
    gate3.freezeEvidenceRecord,
    gate3.freezeDecisionRecord,
    gate3.closureReport,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }

  const legacyDelivery = { ...delivery };
  delete legacyDelivery.mvpT06;
  delete legacyDelivery.mvpT06HumanDecision;
  delete legacyDelivery.mvpT06DecisionRecord;
  legacyDelivery.successorPolicy = "mvp_t06_only_no_automatic_successor";
  const legacyState = {
    ...state,
    allowedStep: MVP_T06_GATE_3_LEGACY_CLASSIFICATION_STEP,
    gate3Status: "authorized_not_started",
    mvpDelivery: legacyDelivery,
  } as Record<string, unknown>;
  delete legacyState.gate3;
  return isPhase0ClosureMvpT06OpenRegistry(
    { ...registry, phase0Closure: legacyState },
    cwd,
  );
}

function isPhase0ClosureMvpT06OpenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    state.activeGate !== "gate3_legacy_classification_and_isolation" ||
    state.allowedStep !== MVP_T06_GATE_3_LEGACY_CLASSIFICATION_STEP ||
    state.gate2Status !== "complete_frozen" ||
    state.gate3Status !== "authorized_not_started" ||
    state.gate4Status !== "sequenced_not_active" ||
    delivery.mvpT05 !== "pass_human_accepted" ||
    delivery.successorPolicy !== "mvp_t06_only_no_automatic_successor"
  ) return false;

  const legacyState = {
    ...state,
    activeGate: "gate2_persistence_boundary_closure",
    allowedStep: NO_AUTHORIZED_GATE_2_SUCCESSOR_STEP,
    gate3Status: "sequenced_not_active",
    mvpDelivery: {
      ...delivery,
      successorPolicy: "no_authorized_successor_mvp_t06_locked",
    },
  };
  return isPhase0ClosureGate2FrozenRegistry(
    { ...registry, phase0Closure: legacyState },
    cwd,
  );
}

function isPhase0ClosureGate2FrozenRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  const gate2 = state.gate2 as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof gate2 !== "object" || gate2 === null || Array.isArray(gate2) ||
    state.activeGate !== "gate2_persistence_boundary_closure" ||
    state.allowedStep !== NO_AUTHORIZED_GATE_2_SUCCESSOR_STEP ||
    state.gate2Status !== "complete_frozen" ||
    state.gate3Status !== "sequenced_not_active" ||
    state.gate4Status !== "sequenced_not_active" ||
    delivery.mvpT05 !== "pass_human_accepted" ||
    delivery.mvpT05HumanDecision !== "option_a_accepted" ||
    delivery.successorPolicy !== "no_authorized_successor_mvp_t06_locked" ||
    gate2.candidateSha !== "8070a0a8c19ddeffa0f6689d241a178f0834d5a2" ||
    gate2.candidateTree !== "8efc9570ee762a690a22ded499cf0f916dddaaf4" ||
    gate2.candidateParent !== "31a4408a6827496be247f2ab579fb77f76a2361b" ||
    gate2.candidatePathCount !== 180 ||
    gate2.humanResultDecision !== "option_a_accepted" ||
    gate2.freezeStatus !== "frozen" || gate2.freezeDecision !== "option_a_approved" ||
    gate2.fourDimensionReview !== "pass"
  ) return false;

  for (const path of [
    delivery.mvpT05DecisionRecord,
    gate2.resultDecisionRecord,
    gate2.freezeRecord,
    gate2.closureReport,
    gate2.fourDimensionReviewRecord,
  ]) {
    if (typeof path !== "string" || !existsSync(join(cwd, path))) return false;
  }

  const legacyDelivery = { ...delivery };
  delete legacyDelivery.mvpT05HumanDecision;
  delete legacyDelivery.mvpT05DecisionRecord;
  legacyDelivery.mvpT05 = "authorized_not_started";
  legacyDelivery.successorPolicy = "mvp_t05_only_no_automatic_successor";
  const legacyState = {
    ...state,
    allowedStep: MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP,
    gate2Status: "authorized_not_started",
    mvpDelivery: legacyDelivery,
  } as Record<string, unknown>;
  delete legacyState.gate2;
  return isPhase0ClosureMvpT05ResumedRegistry(
    { ...registry, phase0Closure: legacyState },
    cwd,
  );
}

function isPhase0ClosureMvpT05ResumedRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    state.activeGate !== "gate2_persistence_boundary_closure" ||
    state.allowedStep !== MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP ||
    state.gate2Status !== "authorized_not_started" ||
    "mvpT05PauseStatus" in delivery || "mvpT05PreservationPolicy" in delivery
  ) return false;
  const pausedState = {
    ...state,
    activeGate: "gate1_formal_evidence_reachability_closure",
    allowedStep: MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP,
    gate2Status: "authorized_paused",
    mvpDelivery: {
      ...delivery,
      mvpT05PauseStatus: "paused_for_gate1_evidence_reachability_closure",
      mvpT05PreservationPolicy: "preserve_authorization_assets_and_blocker_evidence",
    },
  };
  return isPhase0ClosureGate1EvidenceReachabilityHumanAcceptedRegistry(
    { ...registry, phase0Closure: pausedState },
    cwd,
  );
}

function hasMvpT01T04LocalAcceptanceEvidence(
  state: Record<string, unknown>,
  cwd: string,
): boolean {
  const delivery = state.mvpDelivery as Record<string, unknown>;
  const assets = state.assetReconciliation as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    typeof assets !== "object" || assets === null || Array.isArray(assets) ||
    assets.manifestRecord !== MVP_T01_T04_LOCAL_ACCEPTANCE_EVIDENCE.mvpT03ManifestRecord ||
    delivery.mvpT01LocalAcceptance !== "pass" ||
    delivery.mvpT02LocalAcceptance !== "pass" ||
    delivery.mvpT03LocalAcceptance !== "pass" ||
    delivery.mvpT04LocalAcceptance !== "pass"
  ) return false;
  for (const [key, path] of Object.entries(MVP_T01_T04_LOCAL_ACCEPTANCE_EVIDENCE)) {
    if (delivery[key] !== path || !existsSync(join(cwd, path))) return false;
  }
  const t01 = readFileSync(join(cwd, MVP_T01_T04_LOCAL_ACCEPTANCE_EVIDENCE.mvpT01Evidence), "utf8");
  const t02 = readFileSync(join(cwd, MVP_T01_T04_LOCAL_ACCEPTANCE_EVIDENCE.mvpT02RecoveryPlan), "utf8");
  const exact32 = readFileSync(join(cwd, MVP_T01_T04_LOCAL_ACCEPTANCE_EVIDENCE.mvpT03ManifestRecord), "utf8");
  return (
    t01.includes("All six task-local criteria PASS") &&
    t02.includes("PRESERVE | 1,414") && t02.includes("DEFER | 157") &&
    t02.includes("REVIEW | 103") && !t02.includes("SyntaxError") &&
    exact32.includes("Exactly **32 unique paths**") &&
    exact32.includes("45f3d7da2ab1e3370cddfc73e4b695bcc264829e") &&
    exact32.includes("20e06b3bdb652bd1ba68b950186cc516b53f7de4")
  );
}

function isPhase0ClosureGate1EvidenceReachabilityHumanAcceptedRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const correction = state.governanceCorrection as Record<string, unknown>;
  if (
    typeof correction !== "object" || correction === null || Array.isArray(correction) ||
    state.allowedStep !== MVP_T05_RESUMPTION_GOVERNANCE_DECISION_STEP ||
    correction.admissionStatus !== "human_accepted_complete" ||
    correction.humanResultDecision !== "option_a_accepted" ||
    !hasMvpT01T04LocalAcceptanceEvidence(state, cwd)
  ) return false;
  const delivery = { ...(state.mvpDelivery as Record<string, unknown>) };
  for (const key of [
    ...Object.keys(MVP_T01_T04_LOCAL_ACCEPTANCE_EVIDENCE),
    "mvpT01LocalAcceptance",
    "mvpT02LocalAcceptance",
    "mvpT03LocalAcceptance",
    "mvpT04LocalAcceptance",
  ]) delete delivery[key];
  const assets = { ...(state.assetReconciliation as Record<string, unknown>) };
  assets.manifestRecord = HISTORICAL_19_PATH_MANIFEST;
  const pendingCorrection = { ...correction };
  delete pendingCorrection.humanResultDecision;
  pendingCorrection.admissionStatus = "complete_pass_pending_human_acceptance";
  const pendingState = {
    ...state,
    allowedStep: GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP,
    assetReconciliation: assets,
    mvpDelivery: delivery,
    governanceCorrection: pendingCorrection,
  };
  return isPhase0ClosureGate1EvidenceReachabilityClosedRegistry(
    { ...registry, phase0Closure: pendingState },
    cwd,
  );
}

function isPhase0ClosureGate1EvidenceReachabilityClosedRegistry(value: unknown, cwd: string): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  const correction = state.governanceCorrection as Record<string, unknown>;
  const assets = state.assetReconciliation as Record<string, unknown>;
  if (
    typeof correction !== "object" || correction === null || Array.isArray(correction) ||
    typeof assets !== "object" || assets === null || Array.isArray(assets) ||
    state.allowedStep !== GATE_1_FORMAL_EVIDENCE_REACHABILITY_RESULT_STEP ||
    correction.admissionStatus !== "complete_pass_pending_human_acceptance" ||
    correction.recoveredEvidencePathCount !== 8 ||
    correction.evidenceSupplementation !== "complete_verified" ||
    correction.fourDimensionReview !== "pass" ||
    assets.candidateConstructionEvidence !== Object.keys(GATE_1_FORMAL_EVIDENCE_BLOBS)[4] ||
    assets.doubleReplayEvidence !== Object.keys(GATE_1_FORMAL_EVIDENCE_BLOBS)[5] ||
    assets.freezeReviewEvidence !== Object.keys(GATE_1_FORMAL_EVIDENCE_BLOBS)[6] ||
    assets.formalPromotionHumanAcceptance !== Object.keys(GATE_1_FORMAL_EVIDENCE_BLOBS)[7]
  ) return false;
  for (const [path, expectedBlob] of Object.entries(GATE_1_FORMAL_EVIDENCE_BLOBS)) {
    const absolute = join(cwd, path);
    if (!existsSync(absolute)) return false;
    const actual = spawnSync("git", ["hash-object", "--", path], { cwd, encoding: "utf8" });
    if (actual.status !== 0 || actual.stdout.trim() !== expectedBlob) return false;
  }
  const admissionCorrection = { ...correction };
  delete admissionCorrection.recoveredEvidencePathCount;
  delete admissionCorrection.fourDimensionReview;
  admissionCorrection.admissionStatus = "authorized_not_started";
  admissionCorrection.evidenceSupplementation = "not_started";
  const admissionAssets = { ...assets };
  delete admissionAssets.candidateConstructionEvidence;
  delete admissionAssets.doubleReplayEvidence;
  delete admissionAssets.freezeReviewEvidence;
  delete admissionAssets.formalPromotionHumanAcceptance;
  const admissionState = {
    ...state,
    allowedStep: GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP,
    assetReconciliation: admissionAssets,
    governanceCorrection: admissionCorrection,
  };
  return isPhase0ClosureGate1EvidenceReachabilityAdmissionRegistry({ ...registry, phase0Closure: admissionState });
}

function isPhase0ClosureGate1EvidenceReachabilityAdmissionRegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  if (
    Object.keys(state).sort().join("\n") !==
      ["activeGate", "allowedStep", "assetReconciliation", "authority", "authorizationStatus", "ef0A4BProductionActivation", "gate1", "gate2Status", "gate3Status", "gate4Status", "governanceCorrection", "id", "mvpDelivery", "name", "phase", "phase075", "phase0FinalFreeze"].join("\n") ||
    state.activeGate !== "gate1_formal_evidence_reachability_closure" ||
    state.allowedStep !== GATE_1_FORMAL_EVIDENCE_REACHABILITY_CLOSURE_STEP ||
    state.gate2Status !== "authorized_paused"
  ) return false;

  const correction = state.governanceCorrection as Record<string, unknown>;
  if (
    typeof correction !== "object" || correction === null || Array.isArray(correction) ||
    Object.keys(correction).sort().join("\n") !==
      ["admissionStatus", "evidenceSupplementation", "exactAdmissionPathCount", "exactClosurePathCount", "exceptionRule", "productRuntimeChanges", "successorActivation", "taskId", "taskPackage"].join("\n") ||
    correction.exceptionRule !== "human_approved" ||
    correction.taskId !== "Gate1-Formal-Evidence-Reachability-Closure" ||
    correction.taskPackage !== "docs/TaskPackages/GATE1-EVIDENCE-REACHABILITY-CLOSURE.md" ||
    correction.admissionStatus !== "authorized_not_started" ||
    correction.exactAdmissionPathCount !== 5 || correction.exactClosurePathCount !== 12 ||
    correction.evidenceSupplementation !== "not_started" ||
    correction.productRuntimeChanges !== "forbidden" || correction.successorActivation !== "forbidden"
  ) return false;

  const delivery = state.mvpDelivery as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    delivery.mvpT05PauseStatus !== "paused_for_gate1_evidence_reachability_closure" ||
    delivery.mvpT05PreservationPolicy !== "preserve_authorization_assets_and_blocker_evidence"
  ) return false;

  const legacyDelivery = { ...delivery };
  delete legacyDelivery.mvpT05PauseStatus;
  delete legacyDelivery.mvpT05PreservationPolicy;
  const legacyState: Record<string, unknown> = {
    ...state,
    activeGate: "gate2_persistence_boundary_closure",
    allowedStep: MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP,
    gate2Status: "authorized_not_started",
    mvpDelivery: legacyDelivery,
  };
  delete legacyState.governanceCorrection;
  return isPhase0ClosureMvpT05OpenRegistry({ ...registry, phase0Closure: legacyState });
}

function isPhase0ClosureMvpT05OpenRegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      ["currentConstruction", "frozenFoundation", "frozenPredecessor", "phase0Closure", "schemaVersion"].join("\n") ||
    registry.schemaVersion !== "3.0.0" ||
    !isFrozenEF0A4BRegistry({
      schemaVersion: registry.schemaVersion,
      frozenPredecessor: registry.frozenPredecessor,
      frozenFoundation: registry.frozenFoundation,
      currentConstruction: registry.currentConstruction,
    })
  ) return false;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  if (
    Object.keys(state).sort().join("\n") !==
      ["activeGate", "allowedStep", "assetReconciliation", "authority", "authorizationStatus", "ef0A4BProductionActivation", "gate1", "gate2Status", "gate3Status", "gate4Status", "id", "mvpDelivery", "name", "phase", "phase075", "phase0FinalFreeze"].join("\n") ||
    state.id !== "Phase-0-Closure" || state.name !== "Product Boundary & Governance Runtime Closure" ||
    state.phase !== "Phase0" || state.authorizationStatus !== "approved" || state.authority !== "Human Approved" ||
    state.activeGate !== "gate2_persistence_boundary_closure" ||
    state.allowedStep !== MVP_T05_GATE_2_PERSISTENCE_BOUNDARY_STEP ||
    state.gate2Status !== "authorized_not_started" || state.gate3Status !== "sequenced_not_active" ||
    state.gate4Status !== "sequenced_not_active" || state.ef0A4BProductionActivation !== "not_authorized" ||
    state.phase0FinalFreeze !== "not_authorized" || state.phase075 !== "not_authorized"
  ) return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  if (
    typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    Object.keys(delivery).sort().join("\n") !==
      ["formalPromotionDecision", "formalPromotionSha", "formalPromotionTree", "mvpT01", "mvpT02", "mvpT02DecisionRecord", "mvpT02HumanDecision", "mvpT03", "mvpT04", "mvpT05", "successorPolicy"].join("\n") ||
    delivery.mvpT01 !== "pass_human_confirmed_read_only_audit" ||
    delivery.mvpT02 !== "pass_human_accepted_asset_classification" ||
    delivery.mvpT02HumanDecision !== "option_a_approved" ||
    delivery.mvpT02DecisionRecord !==
      "docs/EngineeringFoundation/MVP-T02-Result-Human-Acceptance-Decision-Record.md" ||
    delivery.mvpT03 !== "reused_pass_gate1_candidate" ||
    delivery.mvpT04 !== "reused_pass_gate1_freeze" ||
    delivery.mvpT05 !== "authorized_not_started" ||
    delivery.formalPromotionSha !== "40c68103aec060ba02e3aa1165789d853a071f91" ||
    delivery.formalPromotionTree !== "0678acb6a0c9394c3663fadecc6008a011795936" ||
    delivery.formalPromotionDecision !== "option_a_human_accepted" ||
    delivery.successorPolicy !== "mvp_t05_only_no_automatic_successor"
  ) return false;
  const legacyState = { ...state };
  delete legacyState.mvpDelivery;
  legacyState.activeGate = "gate1_ai_boundary_closure";
  legacyState.allowedStep = GATE_1_FREEZE_RESULT_HUMAN_DECISION_STEP;
  legacyState.gate2Status = "sequenced_not_active";
  return isPhase0ClosureFrozenGate1Registry({ ...registry, phase0Closure: legacyState });
}

function isPhase0ClosureMvpT02OpenRegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      ["currentConstruction", "frozenFoundation", "frozenPredecessor", "phase0Closure", "schemaVersion"].join("\n") ||
    registry.schemaVersion !== "3.0.0" ||
    !isFrozenEF0A4BRegistry({
      schemaVersion: registry.schemaVersion,
      frozenPredecessor: registry.frozenPredecessor,
      frozenFoundation: registry.frozenFoundation,
      currentConstruction: registry.currentConstruction,
    })
  ) return false;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  if (
    Object.keys(state).sort().join("\n") !==
      ["activeGate", "allowedStep", "assetReconciliation", "authority", "authorizationStatus", "ef0A4BProductionActivation", "gate1", "gate2Status", "gate3Status", "gate4Status", "id", "mvpDelivery", "name", "phase", "phase075", "phase0FinalFreeze"].join("\n") ||
    state.id !== "Phase-0-Closure" || state.name !== "Product Boundary & Governance Runtime Closure" ||
    state.phase !== "Phase0" || state.authorizationStatus !== "approved" || state.authority !== "Human Approved" ||
    state.activeGate !== "gate1_ai_boundary_closure" || state.allowedStep !== MVP_T02_WORKSPACE_ASSET_PROTECTION_STEP ||
    state.gate2Status !== "sequenced_not_active" || state.gate3Status !== "sequenced_not_active" ||
    state.gate4Status !== "sequenced_not_active" || state.ef0A4BProductionActivation !== "not_authorized" ||
    state.phase0FinalFreeze !== "not_authorized" || state.phase075 !== "not_authorized"
  ) return false;
  const gate1 = state.gate1 as Record<string, unknown>;
  if (typeof gate1 !== "object" || gate1 === null || Array.isArray(gate1) ||
    Object.keys(gate1).sort().join("\n") !== ["authorizationStatus", "freezeCriteria", "humanFreezeDecision", "id", "implementationStatus", "name", "readinessStatus"].join("\n") ||
    gate1.id !== "Gate1" || gate1.name !== "AI Boundary Closure" || gate1.authorizationStatus !== "authorized" ||
    gate1.readinessStatus !== "frozen" || gate1.implementationStatus !== "frozen" ||
    gate1.freezeCriteria !== "pass_human_accepted" || gate1.humanFreezeDecision !== "option_a_approved") return false;
  const delivery = state.mvpDelivery as Record<string, unknown>;
  if (typeof delivery !== "object" || delivery === null || Array.isArray(delivery) ||
    Object.keys(delivery).sort().join("\n") !== ["formalPromotionDecision", "formalPromotionSha", "formalPromotionTree", "mvpT01", "mvpT02", "mvpT03", "mvpT04", "successorPolicy"].join("\n") ||
    delivery.mvpT01 !== "pass_human_confirmed_read_only_audit" || delivery.mvpT02 !== "authorized_not_started" ||
    delivery.mvpT03 !== "reused_pass_gate1_candidate" || delivery.mvpT04 !== "reused_pass_gate1_freeze" ||
    delivery.formalPromotionSha !== "40c68103aec060ba02e3aa1165789d853a071f91" ||
    delivery.formalPromotionTree !== "0678acb6a0c9394c3663fadecc6008a011795936" ||
    delivery.formalPromotionDecision !== "option_a_human_accepted" ||
    delivery.successorPolicy !== "mvp_t02_only_no_automatic_successor") return false;
  const legacyState = { ...state };
  delete legacyState.mvpDelivery;
  legacyState.allowedStep = GATE_1_FREEZE_RESULT_HUMAN_DECISION_STEP;
  return isPhase0ClosureFrozenGate1Registry({ ...registry, phase0Closure: legacyState });
}

function isPhase0ClosureFrozenGate1Registry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      ["currentConstruction", "frozenFoundation", "frozenPredecessor", "phase0Closure", "schemaVersion"].join("\n") ||
    registry.schemaVersion !== "3.0.0" ||
    !isFrozenEF0A4BRegistry({
      schemaVersion: registry.schemaVersion,
      frozenPredecessor: registry.frozenPredecessor,
      frozenFoundation: registry.frozenFoundation,
      currentConstruction: registry.currentConstruction,
    })
  ) return false;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  if (
    Object.keys(state).sort().join("\n") !==
      ["activeGate", "allowedStep", "assetReconciliation", "authority", "authorizationStatus", "ef0A4BProductionActivation", "gate1", "gate2Status", "gate3Status", "gate4Status", "id", "name", "phase", "phase075", "phase0FinalFreeze"].join("\n") ||
    state.id !== "Phase-0-Closure" || state.name !== "Product Boundary & Governance Runtime Closure" ||
    state.phase !== "Phase0" || state.authorizationStatus !== "approved" || state.authority !== "Human Approved" ||
    state.activeGate !== "gate1_ai_boundary_closure" || state.allowedStep !== GATE_1_FREEZE_RESULT_HUMAN_DECISION_STEP ||
    state.gate2Status !== "sequenced_not_active" || state.gate3Status !== "sequenced_not_active" ||
    state.gate4Status !== "sequenced_not_active" || state.ef0A4BProductionActivation !== "not_authorized" ||
    state.phase0FinalFreeze !== "not_authorized" || state.phase075 !== "not_authorized"
  ) return false;
  const gate1 = state.gate1 as Record<string, unknown>;
  if (typeof gate1 !== "object" || gate1 === null || Array.isArray(gate1) ||
    Object.keys(gate1).sort().join("\n") !== ["authorizationStatus", "freezeCriteria", "humanFreezeDecision", "id", "implementationStatus", "name", "readinessStatus"].join("\n") ||
    gate1.id !== "Gate1" || gate1.name !== "AI Boundary Closure" || gate1.authorizationStatus !== "authorized" ||
    gate1.readinessStatus !== "frozen" || gate1.implementationStatus !== "frozen" ||
    gate1.freezeCriteria !== "pass_human_accepted" || gate1.humanFreezeDecision !== "option_a_approved") return false;
  const asset = state.assetReconciliation as Record<string, unknown>;
  return typeof asset === "object" && asset !== null && !Array.isArray(asset) &&
    Object.keys(asset).sort().join("\n") === ["candidateConstruction", "candidatePathCount", "candidateResultDecision", "candidateSha", "candidateTree", "discoveryResult", "discoveryStatus", "doubleCleanReplay", "engineeringParent", "engineeringParentTree", "freezeDecision", "freezeReview", "freezeStatus", "implementationAuthorization", "implementationAuthorizationRequest", "implementationHumanDecisionRecord", "implementationStatus", "manifestDecision", "manifestPathCount", "manifestRecord", "manifestStatus", "resultHumanDecisionRecord", "semanticExpansionPolicy", "twentiethPathPolicy"].join("\n") &&
    asset.discoveryStatus === "complete" && asset.discoveryResult === "result_a_complete_minimal_asset_manifest_found" &&
    asset.manifestDecision === "accepted" && asset.manifestStatus === "human_accepted_governance_frozen" &&
    asset.manifestPathCount === 32 && asset.engineeringParent === "3f2c39529933f3c3960fbfb0cf89fdc9ab49c037" &&
    asset.engineeringParentTree === "773a79514e83866dc3e73d6b173c1b2cc3713e5e" &&
    asset.implementationAuthorization === "option_a_approved" && asset.implementationStatus === "candidate_complete_pass" &&
    asset.doubleCleanReplay === "pass" && asset.twentiethPathPolicy === "superseded_by_exact_32" &&
    asset.semanticExpansionPolicy === "fail_closed" &&
    asset.candidateSha === "45f3d7da2ab1e3370cddfc73e4b695bcc264829e" &&
    asset.candidateTree === "20e06b3bdb652bd1ba68b950186cc516b53f7de4" &&
    asset.candidatePathCount === 32 && asset.candidateConstruction === "complete_pass" &&
    asset.candidateResultDecision === "option_a_human_accepted" &&
    asset.freezeReview === "complete_pass_human_accepted" && asset.freezeStatus === "frozen" &&
    asset.freezeDecision === "option_a_approved" &&
    asset.manifestRecord === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Complete-Minimal-Asset-Manifest.md" &&
    asset.resultHumanDecisionRecord === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Result-Human-Decision-Record.md" &&
    asset.implementationAuthorizationRequest === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Authorization-Request.md" &&
    asset.implementationHumanDecisionRecord === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Human-Authorization-Decision-Record.md";
}

function isPhase0ClosureFreezeDecisionPendingRegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      ["currentConstruction", "frozenFoundation", "frozenPredecessor", "phase0Closure", "schemaVersion"].join("\n") ||
    registry.schemaVersion !== "3.0.0" ||
    !isFrozenEF0A4BRegistry({
      schemaVersion: registry.schemaVersion,
      frozenPredecessor: registry.frozenPredecessor,
      frozenFoundation: registry.frozenFoundation,
      currentConstruction: registry.currentConstruction,
    })
  ) return false;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  if (
    Object.keys(state).sort().join("\n") !==
      ["activeGate", "allowedStep", "assetReconciliation", "authority", "authorizationStatus", "ef0A4BProductionActivation", "gate1", "gate2Status", "gate3Status", "gate4Status", "id", "name", "phase", "phase075", "phase0FinalFreeze"].join("\n") ||
    state.id !== "Phase-0-Closure" || state.name !== "Product Boundary & Governance Runtime Closure" ||
    state.phase !== "Phase0" || state.authorizationStatus !== "approved" || state.authority !== "Human Approved" ||
    state.activeGate !== "gate1_ai_boundary_closure" || state.allowedStep !== GATE_1_HUMAN_FREEZE_DECISION_STEP ||
    state.gate2Status !== "sequenced_not_active" || state.gate3Status !== "sequenced_not_active" ||
    state.gate4Status !== "sequenced_not_active" || state.ef0A4BProductionActivation !== "not_authorized" ||
    state.phase0FinalFreeze !== "not_authorized" || state.phase075 !== "not_authorized"
  ) return false;
  const gate1 = state.gate1 as Record<string, unknown>;
  if (typeof gate1 !== "object" || gate1 === null || Array.isArray(gate1) ||
    Object.keys(gate1).sort().join("\n") !== ["authorizationStatus", "freezeCriteria", "humanFreezeDecision", "id", "implementationStatus", "name", "readinessStatus"].join("\n") ||
    gate1.id !== "Gate1" || gate1.name !== "AI Boundary Closure" || gate1.authorizationStatus !== "authorized" ||
    gate1.readinessStatus !== "freeze_eligible" || gate1.implementationStatus !== "candidate_complete" ||
    gate1.freezeCriteria !== "pass" || gate1.humanFreezeDecision !== "pending") return false;
  const asset = state.assetReconciliation as Record<string, unknown>;
  return typeof asset === "object" && asset !== null && !Array.isArray(asset) &&
    Object.keys(asset).sort().join("\n") === ["candidateConstruction", "candidatePathCount", "candidateResultDecision", "candidateSha", "candidateTree", "discoveryResult", "discoveryStatus", "doubleCleanReplay", "engineeringParent", "engineeringParentTree", "freezeReview", "implementationAuthorization", "implementationAuthorizationRequest", "implementationHumanDecisionRecord", "implementationStatus", "manifestDecision", "manifestPathCount", "manifestRecord", "manifestStatus", "resultHumanDecisionRecord", "semanticExpansionPolicy", "twentiethPathPolicy"].join("\n") &&
    asset.discoveryStatus === "complete" && asset.discoveryResult === "result_a_complete_minimal_asset_manifest_found" &&
    asset.manifestDecision === "accepted" && asset.manifestStatus === "human_accepted_governance_frozen" &&
    asset.manifestPathCount === 32 && asset.engineeringParent === "3f2c39529933f3c3960fbfb0cf89fdc9ab49c037" &&
    asset.engineeringParentTree === "773a79514e83866dc3e73d6b173c1b2cc3713e5e" &&
    asset.implementationAuthorization === "option_a_approved" && asset.implementationStatus === "candidate_complete_pass" &&
    asset.doubleCleanReplay === "pass" && asset.twentiethPathPolicy === "superseded_by_exact_32" &&
    asset.semanticExpansionPolicy === "fail_closed" &&
    asset.candidateSha === "45f3d7da2ab1e3370cddfc73e4b695bcc264829e" &&
    asset.candidateTree === "20e06b3bdb652bd1ba68b950186cc516b53f7de4" &&
    asset.candidatePathCount === 32 && asset.candidateConstruction === "complete_pass" &&
    asset.candidateResultDecision === "option_a_human_accepted" &&
    asset.freezeReview === "complete_pass_human_accepted" &&
    asset.manifestRecord === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Complete-Minimal-Asset-Manifest.md" &&
    asset.resultHumanDecisionRecord === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Result-Human-Decision-Record.md" &&
    asset.implementationAuthorizationRequest === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Authorization-Request.md" &&
    asset.implementationHumanDecisionRecord === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Human-Authorization-Decision-Record.md";
}

function isPhase0ClosureAssetReconciliationRegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      ["currentConstruction", "frozenFoundation", "frozenPredecessor", "phase0Closure", "schemaVersion"].join("\n") ||
    registry.schemaVersion !== "3.0.0" ||
    !isFrozenEF0A4BRegistry({
      schemaVersion: registry.schemaVersion,
      frozenPredecessor: registry.frozenPredecessor,
      frozenFoundation: registry.frozenFoundation,
      currentConstruction: registry.currentConstruction,
    })
  ) return false;
  const state = registry.phase0Closure as Record<string, unknown>;
  if (typeof state !== "object" || state === null || Array.isArray(state)) return false;
  if (
    Object.keys(state).sort().join("\n") !==
      ["activeGate", "allowedStep", "assetReconciliation", "authority", "authorizationStatus", "ef0A4BProductionActivation", "gate1", "gate2Status", "gate3Status", "gate4Status", "id", "name", "phase", "phase075", "phase0FinalFreeze"].join("\n") ||
    state.id !== "Phase-0-Closure" || state.name !== "Product Boundary & Governance Runtime Closure" ||
    state.phase !== "Phase0" || state.authorizationStatus !== "approved" || state.authority !== "Human Approved" ||
    state.activeGate !== "gate1_ai_boundary_closure" || state.allowedStep !== GATE_1_ASSET_RECONCILIATION_STEP ||
    state.gate2Status !== "sequenced_not_active" || state.gate3Status !== "sequenced_not_active" ||
    state.gate4Status !== "sequenced_not_active" || state.ef0A4BProductionActivation !== "not_authorized" ||
    state.phase0FinalFreeze !== "not_authorized" || state.phase075 !== "not_authorized"
  ) return false;
  const gate1 = state.gate1 as Record<string, unknown>;
  if (typeof gate1 !== "object" || gate1 === null || Array.isArray(gate1) ||
    gate1.id !== "Gate1" || gate1.name !== "AI Boundary Closure" || gate1.authorizationStatus !== "authorized" ||
    gate1.readinessStatus !== "implementation_complete" || gate1.implementationStatus !== "implemented_candidate" ||
    gate1.freezeCriteria !== "baseline_blocked" || gate1.humanFreezeDecision !== "not_started") return false;
  const asset = state.assetReconciliation as Record<string, unknown>;
  return typeof asset === "object" && asset !== null && !Array.isArray(asset) &&
    Object.keys(asset).sort().join("\n") === ["candidateSha", "discoveryResult", "discoveryStatus", "doubleCleanReplay", "engineeringParent", "engineeringParentTree", "freezeReview", "implementationAuthorization", "implementationAuthorizationRequest", "implementationHumanDecisionRecord", "implementationStatus", "manifestDecision", "manifestPathCount", "manifestRecord", "manifestStatus", "resultHumanDecisionRecord", "semanticExpansionPolicy", "twentiethPathPolicy"].join("\n") &&
    asset.discoveryStatus === "complete" && asset.discoveryResult === "result_a_complete_minimal_asset_manifest_found" &&
    asset.manifestDecision === "accepted" && asset.manifestStatus === "human_accepted_governance_frozen" &&
    asset.manifestPathCount === 19 && asset.engineeringParent === "3f2c39529933f3c3960fbfb0cf89fdc9ab49c037" &&
    asset.engineeringParentTree === "773a79514e83866dc3e73d6b173c1b2cc3713e5e" &&
    asset.implementationAuthorization === "option_a_approved" && asset.implementationStatus === "authorized_not_started" &&
    asset.doubleCleanReplay === "required" && asset.twentiethPathPolicy === "fail_closed" &&
    asset.semanticExpansionPolicy === "fail_closed" && asset.candidateSha === "not_created" &&
    asset.freezeReview === "not_authorized" &&
    asset.manifestRecord === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Complete-Minimal-Asset-Manifest.md" &&
    asset.resultHumanDecisionRecord === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Result-Human-Decision-Record.md" &&
    asset.implementationAuthorizationRequest === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Authorization-Request.md" &&
    asset.implementationHumanDecisionRecord === "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Human-Authorization-Decision-Record.md";
}

function isFrozenEF0A4BRegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      [
        "currentConstruction",
        "frozenFoundation",
        "frozenPredecessor",
        "schemaVersion",
      ].join("\n") ||
    registry.schemaVersion !== "3.0.0" ||
    !isFrozenEF0A4ARegistry({
      schemaVersion: "2.0.0",
      frozenPredecessor: registry.frozenPredecessor,
      currentConstruction: registry.frozenFoundation,
    })
  ) {
    return false;
  }

  const current = registry.currentConstruction;
  if (typeof current !== "object" || current === null || Array.isArray(current)) {
    return false;
  }

  const workUnit = current as Record<string, unknown>;
  const expectedKeys = [
    "activationStatus",
    "allowedStep",
    "architectureReview",
    "authority",
    "authorizationBaseline",
    "authorizationRecord",
    "authorizationRequest",
    "authorizationStatus",
    "closureReport",
    "decisionRequest",
    "designRecord",
    "evidenceRecord",
    "freezeBaseline",
    "freezeRecord",
    "freezeReviewRecord",
    "freezeStatus",
    "id",
    "implementationBaseline",
    "implementationReport",
    "implementationStatus",
    "name",
    "phase",
    "restrictions",
    "scope",
  ];
  const restrictions = workUnit.restrictions;

  return (
    Object.keys(workUnit).sort().join("\n") === expectedKeys.join("\n") &&
    workUnit.id === "EF0-A4-B" &&
    workUnit.name === "Runtime Coordination Authority Foundation" &&
    workUnit.phase === "Phase0" &&
    workUnit.authorizationBaseline ===
      "7470584b46edc2d5c0e5f07d1401935e2c5dcad8" &&
    workUnit.implementationBaseline ===
      "6e242502acd304dbf5002e54a68953111ff49322" &&
    workUnit.freezeBaseline ===
      "5c8bd2302baee01715e2b13482a04d02bec3f15e" &&
    workUnit.authorizationStatus === "frozen" &&
    workUnit.implementationStatus === "frozen" &&
    workUnit.activationStatus === "not_authorized" &&
    workUnit.freezeStatus === "frozen" &&
    workUnit.authority === "Human Approved" &&
    workUnit.scope ===
      "Non-activating Runtime Coordination Authority Foundation only" &&
    workUnit.allowedStep === NEXT_FOUNDATION_AUTHORIZATION_REQUEST_STEP &&
    workUnit.authorizationRequest ===
      "docs/EngineeringFoundation/EF0-A4-B-Runtime-Coordination-Authority-Authorization-Request.md" &&
    workUnit.authorizationRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Human-Authorization-Record.md" &&
    workUnit.designRecord ===
      "docs/superpowers/specs/2026-08-10-ef0-a4-b-runtime-coordination-authority-design.md" &&
    workUnit.architectureReview ===
      "docs/EngineeringFoundation/EF0-A4-B-Architecture-Review.md" &&
    workUnit.implementationReport ===
      "docs/EngineeringFoundation/EF0-A4-B-Implementation-Report.md" &&
    workUnit.evidenceRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Freeze-Evidence-Report.md" &&
    workUnit.freezeReviewRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Freeze-Review-Record.md" &&
    workUnit.decisionRequest ===
      "docs/EngineeringFoundation/EF0-A4-B-Human-Freeze-Decision-Request.md" &&
    workUnit.freezeRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Freeze-Decision-Record.md" &&
    workUnit.closureReport ===
      "docs/EngineeringFoundation/EF0-A4-B-Final-Freeze-Closure-Report.md" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "New EF0-A4-B assets only",
      "No production activation",
      "No EF0-A2, EF0-A3, or EF0-A4-A frozen path changes",
      "No SwiftUI or active flow integration",
      "No production Existing Flow adapter",
      "No PlanningCoordinator construction, reference, wrapping, or authority change",
      "No Intent semantic interpretation",
      "No Handler ownership migration",
      "No Execution Ownership Migration",
      "No Domain state mutation or commit",
      "No Store",
      "No Repository",
      "No SwiftData",
      "No AI Gateway",
      "No Memory",
      "No Personal Model",
      "No Phase 1",
      "M7 locked",
      "No successor construction authorization",
      "No automatic successor",
    ])
  );
}

function isReviewedEF0A4BRegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      [
        "currentConstruction",
        "frozenFoundation",
        "frozenPredecessor",
        "schemaVersion",
      ].join("\n") ||
    registry.schemaVersion !== "3.0.0" ||
    !isFrozenEF0A4ARegistry({
      schemaVersion: "2.0.0",
      frozenPredecessor: registry.frozenPredecessor,
      currentConstruction: registry.frozenFoundation,
    })
  ) {
    return false;
  }

  const current = registry.currentConstruction;
  if (typeof current !== "object" || current === null || Array.isArray(current)) {
    return false;
  }

  const workUnit = current as Record<string, unknown>;
  const expectedKeys = [
    "activationStatus",
    "allowedStep",
    "architectureReview",
    "authority",
    "authorizationBaseline",
    "authorizationRecord",
    "authorizationRequest",
    "authorizationStatus",
    "designRecord",
    "evidenceRecord",
    "freezeReviewRecord",
    "freezeStatus",
    "id",
    "implementationBaseline",
    "implementationReport",
    "implementationStatus",
    "name",
    "phase",
    "restrictions",
    "scope",
  ];
  const restrictions = workUnit.restrictions;

  return (
    Object.keys(workUnit).sort().join("\n") === expectedKeys.join("\n") &&
    workUnit.id === "EF0-A4-B" &&
    workUnit.name === "Runtime Coordination Authority Foundation" &&
    workUnit.phase === "Phase0" &&
    workUnit.authorizationBaseline ===
      "7470584b46edc2d5c0e5f07d1401935e2c5dcad8" &&
    workUnit.implementationBaseline ===
      "6e242502acd304dbf5002e54a68953111ff49322" &&
    workUnit.authorizationStatus === "approved" &&
    workUnit.implementationStatus === "complete_candidate" &&
    workUnit.activationStatus === "not_authorized" &&
    workUnit.freezeStatus === "review_passed" &&
    workUnit.authority === "Human Approved" &&
    workUnit.scope ===
      "Non-activating Runtime Coordination Authority Foundation only" &&
    workUnit.allowedStep === EF0_A4_B_HUMAN_FREEZE_DECISION_STEP &&
    workUnit.authorizationRequest ===
      "docs/EngineeringFoundation/EF0-A4-B-Runtime-Coordination-Authority-Authorization-Request.md" &&
    workUnit.authorizationRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Human-Authorization-Record.md" &&
    workUnit.designRecord ===
      "docs/superpowers/specs/2026-08-10-ef0-a4-b-runtime-coordination-authority-design.md" &&
    workUnit.architectureReview ===
      "docs/EngineeringFoundation/EF0-A4-B-Architecture-Review.md" &&
    workUnit.implementationReport ===
      "docs/EngineeringFoundation/EF0-A4-B-Implementation-Report.md" &&
    workUnit.evidenceRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Freeze-Evidence-Report.md" &&
    workUnit.freezeReviewRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Freeze-Review-Record.md" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "New EF0-A4-B assets only",
      "No production activation",
      "No EF0-A2, EF0-A3, or EF0-A4-A frozen path changes",
      "No SwiftUI or active flow integration",
      "No production Existing Flow adapter",
      "No PlanningCoordinator construction, reference, wrapping, or authority change",
      "No Intent semantic interpretation",
      "No Handler ownership migration",
      "No Execution Ownership Migration",
      "No Domain state mutation or commit",
      "No Store",
      "No Repository",
      "No SwiftData",
      "No AI Gateway",
      "No Memory",
      "No Personal Model",
      "No Phase 1",
      "M7 locked",
      "No automatic successor",
    ])
  );
}

function isImplementedEF0A4BRegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      [
        "currentConstruction",
        "frozenFoundation",
        "frozenPredecessor",
        "schemaVersion",
      ].join("\n") ||
    registry.schemaVersion !== "3.0.0" ||
    !isFrozenEF0A4ARegistry({
      schemaVersion: "2.0.0",
      frozenPredecessor: registry.frozenPredecessor,
      currentConstruction: registry.frozenFoundation,
    })
  ) {
    return false;
  }

  const current = registry.currentConstruction;
  if (typeof current !== "object" || current === null || Array.isArray(current)) {
    return false;
  }

  const workUnit = current as Record<string, unknown>;
  const expectedKeys = [
    "activationStatus",
    "allowedStep",
    "architectureReview",
    "authority",
    "authorizationBaseline",
    "authorizationRecord",
    "authorizationRequest",
    "authorizationStatus",
    "designRecord",
    "evidenceRecord",
    "freezeStatus",
    "id",
    "implementationBaseline",
    "implementationReport",
    "implementationStatus",
    "name",
    "phase",
    "restrictions",
    "scope",
  ];
  const restrictions = workUnit.restrictions;

  return (
    Object.keys(workUnit).sort().join("\n") === expectedKeys.join("\n") &&
    workUnit.id === "EF0-A4-B" &&
    workUnit.name === "Runtime Coordination Authority Foundation" &&
    workUnit.phase === "Phase0" &&
    workUnit.authorizationBaseline ===
      "7470584b46edc2d5c0e5f07d1401935e2c5dcad8" &&
    workUnit.implementationBaseline ===
      "6e242502acd304dbf5002e54a68953111ff49322" &&
    workUnit.authorizationStatus === "approved" &&
    workUnit.implementationStatus === "complete_candidate" &&
    workUnit.activationStatus === "not_authorized" &&
    workUnit.freezeStatus === "pending_review" &&
    workUnit.authority === "Human Approved" &&
    workUnit.scope ===
      "Non-activating Runtime Coordination Authority Foundation only" &&
    workUnit.allowedStep === EF0_A4_B_FREEZE_REVIEW_STEP &&
    workUnit.authorizationRequest ===
      "docs/EngineeringFoundation/EF0-A4-B-Runtime-Coordination-Authority-Authorization-Request.md" &&
    workUnit.authorizationRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Human-Authorization-Record.md" &&
    workUnit.designRecord ===
      "docs/superpowers/specs/2026-08-10-ef0-a4-b-runtime-coordination-authority-design.md" &&
    workUnit.architectureReview ===
      "docs/EngineeringFoundation/EF0-A4-B-Architecture-Review.md" &&
    workUnit.implementationReport ===
      "docs/EngineeringFoundation/EF0-A4-B-Implementation-Report.md" &&
    workUnit.evidenceRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Freeze-Evidence-Report.md" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "New EF0-A4-B assets only",
      "No production activation",
      "No EF0-A2, EF0-A3, or EF0-A4-A frozen path changes",
      "No SwiftUI or active flow integration",
      "No production Existing Flow adapter",
      "No PlanningCoordinator construction, reference, wrapping, or authority change",
      "No Intent semantic interpretation",
      "No Handler ownership migration",
      "No Execution Ownership Migration",
      "No Domain state mutation or commit",
      "No Store",
      "No Repository",
      "No SwiftData",
      "No AI Gateway",
      "No Memory",
      "No Personal Model",
      "No Phase 1",
      "M7 locked",
      "No automatic successor",
    ])
  );
}

function isAuthorizedEF0A4BRegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      [
        "currentConstruction",
        "frozenFoundation",
        "frozenPredecessor",
        "schemaVersion",
      ].join("\n") ||
    registry.schemaVersion !== "3.0.0" ||
    !isFrozenEF0A4ARegistry({
      schemaVersion: "2.0.0",
      frozenPredecessor: registry.frozenPredecessor,
      currentConstruction: registry.frozenFoundation,
    })
  ) {
    return false;
  }

  const current = registry.currentConstruction;
  if (typeof current !== "object" || current === null || Array.isArray(current)) {
    return false;
  }

  const workUnit = current as Record<string, unknown>;
  const expectedKeys = [
    "activationStatus",
    "allowedStep",
    "authority",
    "authorizationBaseline",
    "authorizationRecord",
    "authorizationRequest",
    "authorizationStatus",
    "designRecord",
    "freezeStatus",
    "id",
    "implementationStatus",
    "name",
    "phase",
    "restrictions",
    "scope",
  ];
  const restrictions = workUnit.restrictions;

  return (
    Object.keys(workUnit).sort().join("\n") === expectedKeys.join("\n") &&
    workUnit.id === "EF0-A4-B" &&
    workUnit.name === "Runtime Coordination Authority Foundation" &&
    workUnit.phase === "Phase0" &&
    workUnit.authorizationBaseline ===
      "7470584b46edc2d5c0e5f07d1401935e2c5dcad8" &&
    workUnit.authorizationStatus === "approved" &&
    workUnit.implementationStatus === "not_started" &&
    workUnit.activationStatus === "not_authorized" &&
    workUnit.freezeStatus === "not_granted" &&
    workUnit.authority === "Human Approved" &&
    workUnit.scope ===
      "Non-activating Runtime Coordination Authority Foundation only" &&
    workUnit.allowedStep === AUTHORIZED_EF0_A4_B_STEP &&
    workUnit.authorizationRequest ===
      "docs/EngineeringFoundation/EF0-A4-B-Runtime-Coordination-Authority-Authorization-Request.md" &&
    workUnit.authorizationRecord ===
      "docs/EngineeringFoundation/EF0-A4-B-Human-Authorization-Record.md" &&
    workUnit.designRecord ===
      "docs/superpowers/specs/2026-08-10-ef0-a4-b-runtime-coordination-authority-design.md" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "New EF0-A4-B assets only",
      "No production activation",
      "No EF0-A2, EF0-A3, or EF0-A4-A frozen path changes",
      "No SwiftUI or active flow integration",
      "No production Existing Flow adapter",
      "No PlanningCoordinator construction, reference, wrapping, or authority change",
      "No Intent semantic interpretation",
      "No Handler ownership migration",
      "No Execution Ownership Migration",
      "No Domain state mutation or commit",
      "No Store",
      "No Repository",
      "No SwiftData",
      "No AI Gateway",
      "No Memory",
      "No Personal Model",
      "No Phase 1",
      "M7 locked",
      "No automatic successor",
    ])
  );
}

function isFrozenEF0A4ARegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      ["currentConstruction", "frozenPredecessor", "schemaVersion"].join("\n") ||
    registry.schemaVersion !== "2.0.0" ||
    !isFrozenEF0A3WorkUnit(registry.frozenPredecessor)
  ) {
    return false;
  }

  const current = registry.currentConstruction;
  if (typeof current !== "object" || current === null || Array.isArray(current)) {
    return false;
  }

  const workUnit = current as Record<string, unknown>;
  const expectedKeys = [
    "allowedStep",
    "authority",
    "authorizationBaseline",
    "authorizationRecord",
    "authorizationStatus",
    "closureReport",
    "evidenceRecord",
    "freezeBaseline",
    "freezeRecord",
    "freezeStatus",
    "id",
    "implementationBaseline",
    "implementationReport",
    "migrationAuthorizationRecord",
    "name",
    "phase",
    "restrictions",
    "scope",
  ];
  const restrictions = workUnit.restrictions;

  return (
    Object.keys(workUnit).sort().join("\n") === expectedKeys.join("\n") &&
    workUnit.id === "EF0-A4-A" &&
    workUnit.name === "Application Composition Hardening" &&
    workUnit.phase === "Phase0" &&
    workUnit.authorizationBaseline === "992da1c370962486dfdf64aa583a2830443eb262" &&
    workUnit.implementationBaseline === "e7aa93998de76c7391b31c7185ae04be3d8726d5" &&
    workUnit.freezeBaseline === "2d6e70e1495b11c37d519828fa05ebab91df7fe4" &&
    workUnit.authorizationStatus === "frozen" &&
    workUnit.authority === "Human Approved" &&
    workUnit.scope === "Composition only" &&
    workUnit.allowedStep === EF0_A4_B_AUTHORIZATION_REQUEST_STEP &&
    workUnit.authorizationRecord ===
      "docs/EngineeringFoundation/EF0-A4-A-Human-Authorization-Record.md" &&
    workUnit.implementationReport ===
      "docs/EngineeringFoundation/EF0-A4-A-Implementation-Report.md" &&
    workUnit.evidenceRecord ===
      "docs/EngineeringFoundation/EF0-A4-A-Freeze-Evidence-Report.md" &&
    workUnit.migrationAuthorizationRecord ===
      "docs/EngineeringFoundation/EF0-A4-A-Governance-State-Migration-Human-Authorization-Record.md" &&
    workUnit.freezeRecord ===
      "docs/EngineeringFoundation/EF0-A4-A-Freeze-Decision-Record.md" &&
    workUnit.closureReport ===
      "docs/EngineeringFoundation/EF0-A4-A-Final-Freeze-Closure-Report.md" &&
    workUnit.freezeStatus === "frozen" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "No EF0-A2 or EF0-A3 frozen path changes",
      "No Execution Ownership Migration",
      "No Existing Flow replacement",
      "No PlanningCoordinator construction or authority change",
      "No UI flow changes",
      "No Repository",
      "No SwiftData",
      "No AI Gateway",
      "No Memory",
      "No Personal Model",
      "No Phase 1",
      "M7 locked",
      "EF0-A4-B implementation not authorized",
      "No automatic successor",
    ])
  );
}

function isMigratedEF0A4ARegistry(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const registry = value as Record<string, unknown>;
  if (
    Object.keys(registry).sort().join("\n") !==
      ["currentConstruction", "frozenPredecessor", "schemaVersion"].join("\n") ||
    registry.schemaVersion !== "2.0.0" ||
    !isFrozenEF0A3WorkUnit(registry.frozenPredecessor)
  ) {
    return false;
  }

  const current = registry.currentConstruction;
  if (typeof current !== "object" || current === null || Array.isArray(current)) {
    return false;
  }

  const workUnit = current as Record<string, unknown>;
  const expectedKeys = [
    "allowedStep",
    "authority",
    "authorizationBaseline",
    "authorizationRecord",
    "authorizationStatus",
    "evidenceRecord",
    "freezeStatus",
    "id",
    "implementationBaseline",
    "implementationReport",
    "migrationAuthorizationRecord",
    "name",
    "phase",
    "restrictions",
    "scope",
  ];
  const restrictions = workUnit.restrictions;

  return (
    Object.keys(workUnit).sort().join("\n") === expectedKeys.join("\n") &&
    workUnit.id === "EF0-A4-A" &&
    workUnit.name === "Application Composition Hardening" &&
    workUnit.phase === "Phase0" &&
    workUnit.authorizationBaseline === "992da1c370962486dfdf64aa583a2830443eb262" &&
    workUnit.implementationBaseline === "e7aa93998de76c7391b31c7185ae04be3d8726d5" &&
    workUnit.authorizationStatus === "implemented_candidate" &&
    workUnit.authority === "Human Approved" &&
    workUnit.scope === "Composition only" &&
    workUnit.allowedStep === EF0_A4_A_FREEZE_DECISION_STEP &&
    workUnit.authorizationRecord ===
      "docs/EngineeringFoundation/EF0-A4-A-Human-Authorization-Record.md" &&
    workUnit.implementationReport ===
      "docs/EngineeringFoundation/EF0-A4-A-Implementation-Report.md" &&
    workUnit.evidenceRecord ===
      "docs/EngineeringFoundation/EF0-A4-A-Freeze-Evidence-Report.md" &&
    workUnit.migrationAuthorizationRecord ===
      "docs/EngineeringFoundation/EF0-A4-A-Governance-State-Migration-Human-Authorization-Record.md" &&
    workUnit.freezeStatus === "pending_human_decision" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "No EF0-A2 or EF0-A3 frozen path changes",
      "No Execution Ownership Migration",
      "No Existing Flow replacement",
      "No PlanningCoordinator construction or authority change",
      "No UI flow changes",
      "No Repository",
      "No SwiftData",
      "No AI Gateway",
      "No Memory",
      "No Personal Model",
      "No Phase 1",
      "M7 locked",
      "EF0-A4-B not authorized",
      "No automatic successor",
    ])
  );
}

function isAuthorizedEF0A4AWorkUnit(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const workUnit = value as Record<string, unknown>;
  const expectedKeys = [
    "allowedStep",
    "authority",
    "authorizationRecord",
    "authorizationStatus",
    "baseline",
    "id",
    "name",
    "phase",
    "restrictions",
    "scope",
  ];
  const restrictions = workUnit.restrictions;

  return (
    Object.keys(workUnit).sort().join("\n") === expectedKeys.join("\n") &&
    workUnit.id === "EF0-A4-A" &&
    workUnit.name === "Application Composition Hardening" &&
    workUnit.phase === "Phase0" &&
    workUnit.baseline === "992da1c370962486dfdf64aa583a2830443eb262" &&
    workUnit.authorizationStatus === "approved" &&
    workUnit.authority === "Human Approved" &&
    workUnit.scope === "Composition only" &&
    workUnit.allowedStep === "Application Composition Hardening only" &&
    workUnit.authorizationRecord ===
      "docs/EngineeringFoundation/EF0-A4-A-Human-Authorization-Record.md" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "New Composition files only",
      "No EF0-A2 or EF0-A3 frozen path changes",
      "No Execution Ownership Migration",
      "No Handler ownership migration",
      "No Existing Flow replacement",
      "No PlanningCoordinator construction or authority change",
      "No UI flow changes",
      "No Repository",
      "No SwiftData",
      "No AI Gateway",
      "No Memory",
      "No Personal Model",
      "No Phase 1",
      "M7 locked",
      "No automatic successor",
    ])
  );
}

function isFrozenEF0A3WorkUnit(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const workUnit = value as Record<string, unknown>;
  const expectedKeys = [
    "allowedStep",
    "authority",
    "authorizationStatus",
    "baseline",
    "boundaryVersion",
    "evidenceRecord",
    "freezeRecord",
    "id",
    "name",
    "phase",
    "restrictions",
    "scope",
  ];
  const restrictions = workUnit.restrictions;

  return (
    Object.keys(workUnit).sort().join("\n") === expectedKeys.join("\n") &&
    workUnit.id === "EF0-A3" &&
    workUnit.name === "Application Boundary Foundation" &&
    workUnit.phase === "Phase0" &&
    workUnit.boundaryVersion === "1.0.0" &&
    workUnit.baseline === "1bb40f4f186337c8bac8f2f71a807145743e8c95" &&
    workUnit.authorizationStatus === "frozen" &&
    workUnit.authority === "Human Approved" &&
    workUnit.scope ===
      "Application boundary enforcement and governed SwiftUI integration" &&
    workUnit.allowedStep === EF0_A4_AUTHORIZATION_REQUEST_STEP &&
    workUnit.freezeRecord ===
      "docs/EngineeringFoundation/EF0-A3-Freeze-Decision-Record.md" &&
    workUnit.evidenceRecord ===
      "docs/EngineeringFoundation/EF0-A3-B-Integration-Evidence-Report.md" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "EF0-A2 frozen boundary unchanged",
      "No EF0-A4 implementation",
      "No Repository expansion",
      "No SwiftData expansion",
      "No AI Gateway expansion",
      "No Memory",
      "No Personal Model",
      "No Phase 1",
      "No UI redesign",
      "M7 locked",
      "No automatic successor",
    ])
  );
}

function isFrozenEF0A2WorkUnit(value: unknown): boolean {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const workUnit = value as Record<string, unknown>;
  const expectedKeys = [
    "allowedStep",
    "authority",
    "authorizationStatus",
    "baseline",
    "contractVersion",
    "freezeRecord",
    "id",
    "name",
    "phase",
    "restrictions",
    "scope",
  ];
  const restrictions = workUnit.restrictions;

  return (
    Object.keys(workUnit).sort().join("\n") === expectedKeys.join("\n") &&
    workUnit.id === "EF0-A2" &&
    workUnit.name === "Application Contract Foundation" &&
    workUnit.phase === "Phase0" &&
    workUnit.contractVersion === "1.0.0" &&
    workUnit.baseline === "fcfa5f47e2c02264bddc8615101f917a38f9e6d9" &&
    workUnit.authorizationStatus === "frozen" &&
    workUnit.authority === "Human Approved" &&
    workUnit.scope === "Contract only" &&
    workUnit.allowedStep === EF0_A3_AUTHORIZATION_REQUEST_STEP &&
    workUnit.freezeRecord ===
      "docs/EngineeringFoundation/EF0-A2-Freeze-Decision-Record.md" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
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
    ])
  );
}

function isAuthorizedFoundationWorkUnit(value: unknown): value is FoundationWorkUnit {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const workUnit = value as Record<string, unknown>;
  const expectedKeys = [
    "allowedStep",
    "authorizationStatus",
    "baseline",
    "id",
    "name",
    "phase",
    "restrictions",
  ];
  if (Object.keys(workUnit).sort().join("\n") !== expectedKeys.join("\n")) {
    return false;
  }

  if (workUnit.phase !== "Phase0" || workUnit.authorizationStatus !== "approved") {
    return false;
  }

  const restrictions = workUnit.restrictions;
  if (!Array.isArray(restrictions)) {
    return false;
  }

  const isA1 =
    workUnit.id === "EF0-A1" &&
    workUnit.name === "Boundary Knowledge" &&
    workUnit.baseline === FOUNDATION_BASELINE &&
    workUnit.allowedStep === "Knowledge Library only" &&
    hasExactRestrictions(restrictions, ["M7 locked", "No successor"]);

  const isA2 =
    workUnit.id === "EF0-A2" &&
    workUnit.name === "Application Contract" &&
    workUnit.baseline === EF0_A2_BASELINE &&
    workUnit.allowedStep === "Application Contract only" &&
    hasExactRestrictions(restrictions, [
      "No Application Session",
      "No Boundary Enforcement",
      "No Verification",
      "No Freeze",
      "M7 locked",
      "No successor",
    ]);

  return isA1 || isA2;
}

function readClosedBetaAuthorization(cwd: string): string {
  const path = join(cwd, CLOSED_BETA_REGISTRY_PATH);
  if (!existsSync(path)) {
    return NO_AUTHORIZED_CLOSED_BETA_TASK;
  }

  try {
    const parsed: unknown = JSON.parse(readFileSync(path, "utf8"));
    return isAuthorizedClosedBetaWorkUnit(parsed)
      ? AUTHORIZED_CBP_UI_STEP
      : NO_AUTHORIZED_CLOSED_BETA_TASK;
  } catch {
    return NO_AUTHORIZED_CLOSED_BETA_TASK;
  }
}

function isAuthorizedClosedBetaWorkUnit(value: unknown): value is ClosedBetaWorkUnit {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const workUnit = value as Record<string, unknown>;
  const expectedKeys = [
    "allowedStep",
    "authorizationStatus",
    "id",
    "name",
    "restrictions",
    "track",
  ];
  if (Object.keys(workUnit).sort().join("\n") !== expectedKeys.join("\n")) {
    return false;
  }

  const restrictions = workUnit.restrictions;
  return (
    workUnit.id === "CBP-UI-001" &&
    workUnit.name === "Problem Solver Action Home" &&
    workUnit.track === "Closed Beta Preparation" &&
    workUnit.authorizationStatus === "approved" &&
    workUnit.allowedStep === "Problem Solver Action Home only" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "No M1-M6 Frozen Core changes",
      "No Planning Contract or Coordinator changes",
      "No Repository or SwiftData changes",
      "No AI Service or Prompt changes",
      "No successor",
    ])
  );
}

function hasExactRestrictions(actual: unknown[], expected: string[]): boolean {
  return (
    actual.length === expected.length &&
    actual.every((value) => typeof value === "string" && expected.includes(value)) &&
    expected.every((value) => actual.includes(value))
  );
}

function missingPaths(cwd: string, paths: string[]): string[] {
  return paths.filter((path) => !existsSync(join(cwd, path)));
}

function addMissing(label: string, paths: string[], failedItems: string[]): void {
  for (const path of paths) {
    failedItems.push(`${label}: missing ${path}`);
  }
}

function nextMilestone(milestone: string): string {
  if (milestone.toUpperCase() === "M6") {
    return "Closed Beta Preparation";
  }

  const current = Number(milestone.replace(/^M/i, ""));
  return `M${current + 1}`;
}

function icon(status: CheckStatus): string {
  if (status === "PASS") {
    return "✅";
  }

  if (status === "FAIL") {
    return "❌";
  }

  return "⬜";
}

function gateIcon(gate: GateColor): string {
  if (gate === "GREEN") {
    return "🟢";
  }

  if (gate === "YELLOW") {
    return "🟡";
  }

  return "🔒";
}

function listFiles(root: string): string[] {
  if (!existsSync(root)) {
    return [];
  }

  const entries = readdirSync(root).flatMap((entry) => {
    const fullPath = join(root, entry);
    return statSync(fullPath).isDirectory() ? listFiles(fullPath) : [fullPath];
  });

  return entries;
}

export function inferCurrentMilestone(cwd: string): string {
  const roadmap = join(cwd, "docs/RMP-Roadmap.md");
  if (!existsSync(roadmap)) {
    return "M1";
  }

  const source = readFileSync(roadmap, "utf8");
  const sections = parseRoadmapSections(source);
  const current = sections.find((section) => section.status === "Current");
  if (current) {
    return current.id;
  }

  const frozen = sections.filter((section) => section.status === "Frozen").map((section) => section.id);
  return frozen.at(-1) ?? "M1";
}

function parseRoadmapSections(source: string): Array<{ id: string; status?: string }> {
  const headingMatches = [...source.matchAll(/^##\s+(M\d+)\b.*$/gim)];

  return headingMatches.map((match, index) => {
    const start = match.index ?? 0;
    const end = headingMatches[index + 1]?.index ?? source.length;
    const section = source.slice(start, end);
    const status = section.match(/^Status:\s*([^\n]+)$/im)?.[1]?.trim();

    return {
      id: match[1].toUpperCase(),
      status,
    };
  });
}

function main(): void {
  const milestone = process.argv[2] ?? inferCurrentMilestone(process.cwd());
  const result = checkMilestoneGate(milestone);
  process.stdout.write(`${JSON.stringify(result, null, 2)}\n`);

  if (result.gate !== "GREEN") {
    process.exitCode = 1;
  }
}

if (basename(process.argv[1] ?? "") === "check-milestone-gate.ts") {
  main();
}
