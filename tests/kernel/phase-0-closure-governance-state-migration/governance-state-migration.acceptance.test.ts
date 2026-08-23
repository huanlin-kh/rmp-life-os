import { createHash } from "node:crypto";
import { cpSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { describe, expect, it } from "vitest";

import { checkMilestoneGate } from "../../../scripts/check-milestone-gate";

const root = process.cwd();
const registryPath =
  "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";
const dashboardPath = "docs/MilestoneDashboard.md";
const allowedStep =
  "Product Integration and Necessary UI Closure — Consolidated Read-Only Admission Audit and Single Construction Package only";
const synchronizedAllowedStep =
  "Phase 0–0.5 Canonical Exact 73 Client Authentication、Client↔Relay E2E and Release Closure Consolidated Construction and Validation only";
const taskPackage =
  "docs/TaskPackages/GATE1-EVIDENCE-REACHABILITY-CLOSURE.md";
const candidateSha = "45f3d7da2ab1e3370cddfc73e4b695bcc264829e";
const candidateTree = "20e06b3bdb652bd1ba68b950186cc516b53f7de4";
const exact32Manifest =
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-32-Path-Manifest.md";
const localAcceptanceEvidence = {
  mvpT01Evidence:
    "docs/EngineeringFoundation/MVP-T01-Current-Construction-State-Report.md",
  mvpT01ThreeLayerMatrix:
    "docs/EngineeringFoundation/MVP-T01-Three-Layer-Asset-Matrix.md",
  mvpT01WorkspaceOwnershipMatrix:
    "docs/EngineeringFoundation/MVP-T01-Workspace-Ownership-Matrix.md",
  mvpT02RecoveryPlan:
    "docs/EngineeringFoundation/MVP-T02-Recovery-Plan.md",
  mvpT03ManifestRecord: exact32Manifest,
  mvpT01LocalAcceptance: "pass",
  mvpT02LocalAcceptance: "pass",
  mvpT03LocalAcceptance: "pass",
  mvpT04LocalAcceptance: "pass",
} as const;
const evidenceBlobs = {
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Complete-Minimal-Asset-Manifest.md":
    "84df861f20b9589372d725b41a9f538818c71981",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Result-Human-Decision-Record.md":
    "9b0cd6f70305b3da44044aaaa81954f0d315a880",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Authorization-Request.md":
    "9ec7febce9bcb498d092d6025bf70379f2914835",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Asset-Reconciliation-Implementation-Human-Authorization-Decision-Record.md":
    "0e0a767644b618bd0ca6a4386cd05c2292000cd5",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-32-Path-Candidate-Construction-Evidence-Report.md":
    "e870832da0852fc609aee4d8471bb6834200dc8a",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-Unchanged-Serial-Fresh-Double-Replay-Validation-Retry-Evidence-Report.md":
    "407fe75c981322753a868263f35444d954bb2691",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-32-Path-Candidate-Freeze-Review-Report.md":
    "dfb832140a1d5d32e0b6bea3025562b9009f4655",
  "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Formal-Branch-Promotion-Result-Human-Acceptance-Request.md":
    "a010322e5c9f58d1fd358a5bd5b1146add013b7c",
} as const;

type GovernanceRegistryFixture = {
  phase0Closure: {
    assetReconciliation: {
      candidateSha: string;
      candidateTree: string;
      candidatePathCount: number;
      freezeStatus: string;
      manifestRecord?: string;
      candidateConstructionEvidence?: string;
    };
    gate1: {
      humanFreezeDecision: string;
    };
    gate2Status: string;
    mvpDelivery: {
      mvpT02: string;
      mvpT02HumanDecision: string;
      mvpT03: string;
      mvpT05: string;
      formalPromotionSha: string;
    };
    governanceCorrection?: {
      evidenceSupplementation: string;
      humanResultDecision?: string;
    };
  };
};

const read = (path: string) => readFileSync(join(root, path), "utf8");

function fixture(mutator: (registry: GovernanceRegistryFixture) => void): string {
  const cwd = mkdtempSync(join(tmpdir(), "gate1-governance-migration-"));
  for (const path of [
    "docs/RMP-Roadmap.md",
    "docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json",
    registryPath,
    dashboardPath,
  ]) {
    mkdirSync(dirname(join(cwd, path)), { recursive: true });
    cpSync(join(root, path), join(cwd, path));
  }
  const registry = JSON.parse(
    readFileSync(join(cwd, registryPath), "utf8"),
  ) as GovernanceRegistryFixture;
  mutator(registry);
  writeFileSync(join(cwd, registryPath), `${JSON.stringify(registry, null, 2)}\n`);
  return cwd;
}

describe("Gate 1 frozen-Candidate governance synchronization", () => {
  it("projects the exact Human-frozen Gate 1 state from Registry", () => {
    const registry = JSON.parse(read(registryPath));
    const result = checkMilestoneGate("M7", { cwd: root, runCommands: false });
    const dashboard = read(dashboardPath);
    const packageSource = read(taskPackage);

    expect(registry.schemaVersion).toBe("3.0.0");
    expect(registry.phase0Closure.allowedStep).toBe(allowedStep);
    expect(registry.phase0Closure.gate1).toMatchObject({
      readinessStatus: "frozen",
      implementationStatus: "frozen",
      freezeCriteria: "pass_human_accepted",
      humanFreezeDecision: "option_a_approved",
    });
    expect(registry.phase0Closure.mvpDelivery).toMatchObject({
      mvpT01: "pass_human_confirmed_read_only_audit",
      mvpT02: "pass_human_accepted_asset_classification",
      mvpT02HumanDecision: "option_a_approved",
      mvpT02DecisionRecord:
        "docs/EngineeringFoundation/MVP-T02-Result-Human-Acceptance-Decision-Record.md",
      mvpT03: "reused_pass_gate1_candidate",
      mvpT04: "reused_pass_gate1_freeze",
      mvpT05: "pass_human_accepted",
      mvpT05HumanDecision: "option_a_accepted",
      ...localAcceptanceEvidence,
      formalPromotionSha: "40c68103aec060ba02e3aa1165789d853a071f91",
      formalPromotionTree: "0678acb6a0c9394c3663fadecc6008a011795936",
      formalPromotionDecision: "option_a_human_accepted",
      mvpT08: "pass_human_accepted",
      mvpT09: "pass_human_accepted",
      mvpT10: "pass_human_accepted",
      mvpT11: "pass_human_accepted",
      mvpT12: "pass_human_accepted",
      mvpT13: "pass_human_accepted",
      mvpT14: "pass_human_accepted",
      mvpT15: "pass_human_accepted",
      mvpT16: "authorized_not_started",
      mvpT17: "not_authorized",
      successorPolicy: "mvp_t16_only_no_mvp_t17_phase1_or_m7",
    });
    expect(registry.phase0Closure.governanceCorrection).toEqual({
      exceptionRule: "human_approved",
      taskId: "Gate1-Formal-Evidence-Reachability-Closure",
      taskPackage,
      admissionStatus: "human_accepted_complete",
      exactAdmissionPathCount: 5,
      exactClosurePathCount: 12,
      recoveredEvidencePathCount: 8,
      evidenceSupplementation: "complete_verified",
      fourDimensionReview: "pass",
      humanResultDecision: "option_a_accepted",
      productRuntimeChanges: "forbidden",
      successorActivation: "forbidden",
    });
    expect(registry.phase0Closure.assetReconciliation).toMatchObject({
      discoveryStatus: "complete",
      discoveryResult: "result_a_complete_minimal_asset_manifest_found",
      manifestDecision: "accepted",
      manifestStatus: "human_accepted_governance_frozen",
      manifestPathCount: 32,
      engineeringParent: "3f2c39529933f3c3960fbfb0cf89fdc9ab49c037",
      engineeringParentTree: "773a79514e83866dc3e73d6b173c1b2cc3713e5e",
      implementationAuthorization: "option_a_approved",
      implementationStatus: "candidate_complete_pass",
      doubleCleanReplay: "pass",
      twentiethPathPolicy: "superseded_by_exact_32",
      semanticExpansionPolicy: "fail_closed",
      candidateSha,
      candidateTree,
      candidatePathCount: 32,
      candidateConstruction: "complete_pass",
      candidateResultDecision: "option_a_human_accepted",
      freezeReview: "complete_pass_human_accepted",
      freezeStatus: "frozen",
      freezeDecision: "option_a_approved",
      candidateConstructionEvidence:
        "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-32-Path-Candidate-Construction-Evidence-Report.md",
      doubleReplayEvidence:
        "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-Unchanged-Serial-Fresh-Double-Replay-Validation-Retry-Evidence-Report.md",
      freezeReviewEvidence:
        "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Exact-32-Path-Candidate-Freeze-Review-Report.md",
      formalPromotionHumanAcceptance:
        "docs/EngineeringFoundation/Phase-0-Closure-Gate-1-AI-Boundary-Formal-Branch-Promotion-Result-Human-Acceptance-Request.md",
      manifestRecord: exact32Manifest,
    });
    expect(registry.phase0Closure.activeGate).toBe(
      "phase_0_05_product_integration_necessary_ui_four_system_joint_closure",
    );
    expect(registry.phase0Closure.applicationViewStateSafeErrorMapping).toMatchObject({
      taskId: "MVP-T13",
      authorizationStatus: "human_accepted",
      implementationStatus: "pass_human_accepted",
      exactManifestPathCount: 60,
      runtimeExceptionStatus: "applied_verified",
      runtimeExceptionPathCount: 28,
      candidateSha: "11ed99d82038917bea554b5dd4506234ce516037",
      candidateTree: "d648a7a43b0b704e23a38bd93a28265c5da573a4",
      localAcceptance: "pass_6_of_6",
      phase05FourDimensionPreReview: "pass_96_95_96_95",
      phase05: "not_authorized",
      mvpT14: "not_authorized",
      m7: "locked",
    });
    for (const path of [
      registry.phase0Closure.applicationViewStateSafeErrorMapping.taskCard,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.taskPackage,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.exactManifest,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.frozenImpact,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.validationRecoveryRollback,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.governanceRequest,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.humanAuthorization,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.governanceManifest,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.validationEvidence,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.architectureReview,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.completionReport,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.resultRequest,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.humanDecisionRecord,
      registry.phase0Closure.applicationViewStateSafeErrorMapping.governanceSynchronizationManifest,
    ]) {
      expect(path).toBeTypeOf("string");
      expect(read(path)).not.toHaveLength(0);
    }
    expect(registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission).toMatchObject({
      taskId: "MVP-T16",
      authorizationStatus: "authorized_not_started",
      implementationStatus: "not_started",
      runtimeStatus: "not_authorized",
      exactConstructionPathCount: 8,
      governanceOpeningPathCount: 22,
      runtimeExceptionStatus: "none_applied",
      runtimeExceptionPathCount: 0,
      phase0: "complete_frozen_green",
      phase05: "complete_frozen_green",
      phase075: "not_complete",
      mvpT17: "not_authorized",
      phase1AndLater: "not_authorized",
      m7: "locked",
    });
    for (const path of [
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.taskCard,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.taskPackage,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.exactConstructionManifest,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.scopeNonGoals,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.reuseMatrix,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.frozenImpact,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.validationRecoveryRollback,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.localAcceptancePlan,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.fourDimensionContributionPlan,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.governanceRequest,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.humanAuthorization,
      registry.phase0Closure.phase075ScopeReuseBaselineConstructionAdmission.governanceManifest,
    ]) {
      expect(path).toBeTypeOf("string");
      expect(read(path)).not.toHaveLength(0);
    }
    expect(registry.phase0Closure.productionFlowMigrationEndToEndExperienceClosure).toMatchObject({
      taskId: "MVP-T14",
      authorizationStatus: "human_accepted",
      implementationStatus: "pass_human_accepted",
      exactManifestPathCount: 58,
      runtimeExceptionStatus: "applied_verified",
      runtimeExceptionPathCount: 32,
      candidateSha: "dbe78144bc24a62584d651b9b4c72b02fca6cae2",
      candidateTree: "023582e26b061b4089c66518fe0bcaca6f109092",
      localAcceptance: "pass_6_of_6",
      phase05FourDimensionPreReview: "pass_97_96_97_96",
      phase05: "not_authorized",
      mvpT15: "not_authorized",
      m7: "locked",
    });
    for (const path of [
      registry.phase0Closure.productionFlowMigrationEndToEndExperienceClosure.taskCard,
      registry.phase0Closure.productionFlowMigrationEndToEndExperienceClosure.taskPackage,
      registry.phase0Closure.productionFlowMigrationEndToEndExperienceClosure.exactManifest,
      registry.phase0Closure.productionFlowMigrationEndToEndExperienceClosure.frozenImpact,
      registry.phase0Closure.productionFlowMigrationEndToEndExperienceClosure.validationRecoveryRollback,
      registry.phase0Closure.productionFlowMigrationEndToEndExperienceClosure.governanceRequest,
      registry.phase0Closure.productionFlowMigrationEndToEndExperienceClosure.humanAuthorization,
      registry.phase0Closure.productionFlowMigrationEndToEndExperienceClosure.governanceManifest,
    ]) {
      expect(path).toBeTypeOf("string");
      expect(read(path)).not.toHaveLength(0);
    }
    expect(registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze).toMatchObject({
      taskId: "MVP-T15",
      authorizationStatus: "human_accepted",
      implementationStatus: "pass_human_accepted",
      exactManifestPathCount: 10,
      localAcceptance: "pass_6_of_6",
      doubleCleanReplay: "pass_identical",
      formalFourDimensionResult: "pass_97_96_98_96",
      finalFreeze: "frozen_human_approved",
      runtimeExceptionStatus: "none",
      phase05: "complete_frozen_green",
      phase075: "not_authorized",
      mvpT16: "not_authorized",
      m7: "locked",
    });
    for (const path of [
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.taskCard,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.taskPackage,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.exactManifest,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.fourDimensionAcceptancePlan,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.frozenImpact,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.validationRecoveryRollback,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.humanAcceptanceFinalFreezePlan,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.governanceRequest,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.humanAuthorization,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.governanceManifest,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.validationEvidence,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.architectureReview,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.formalFourDimensionAcceptance,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.integrationAcceptance,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.engineeringEvidence,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.lifecycleReadiness,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.localAcceptanceReport,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.completionReport,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.resultRequest,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.humanDecisionRecord,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.finalFreezeDecisionRecord,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.finalFreezeReport,
      registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze.finalFreezeGovernanceManifest,
    ]) {
      expect(path).toBeTypeOf("string");
      expect(read(path)).not.toHaveLength(0);
    }
    expect(registry.phase0Closure.gate2Status).toBe("complete_frozen");
    expect(registry.phase0Closure.gate3Status).toBe("complete_frozen");
    expect(registry.phase0Closure.gate4Status).toBe("complete_frozen");
    expect(packageSource).toContain("Exact 12-Path proposed ceiling");
    expect(packageSource).toContain("does not perform evidence restoration");
    expect(packageSource).toContain(
      "Phase-0-Closure-Gate-1-AI-Boundary-Exact-32-Path-Candidate-Construction-Evidence-Report.md",
    );
    expect(result.foundationAuthorization).toBe(
      "EF0-A4-B Runtime Coordination Authority Foundation — FROZEN",
    );
    expect(result.foundationNextAction).toBe(allowedStep);
    expect(result.gate).toBe("LOCKED");
    for (const [path, expectedBlob] of Object.entries(evidenceBlobs)) {
      const bytes = readFileSync(join(root, path));
      const header = Buffer.from(`blob ${bytes.length}\0`);
      const actualBlob = createHash("sha1").update(header).update(bytes).digest("hex");
      expect(actualBlob, path).toBe(expectedBlob);
    }
    expect(dashboard).toContain(`## Allowed Next Step\n\n- ${synchronizedAllowedStep}`);
    expect(dashboard).toContain("- Gate 1–4: COMPLETE / FROZEN");
    expect(dashboard).toContain("- MVP-T01–T15: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE");
    expect(dashboard).toContain("- MVP-T13 Exact 60 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T13: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T14 Candidate SHA: dbe78144bc24a62584d651b9b4c72b02fca6cae2");
    expect(dashboard).toContain("- MVP-T14 Candidate Tree: 023582e26b061b4089c66518fe0bcaca6f109092");
    expect(dashboard).toContain("- MVP-T14 Exact 58 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T14 Local Acceptance: 6/6 PASS");
    expect(dashboard).toContain("- MVP-T14 Phase 0.5 Four-Dimension Pre-Review: PASS");
    expect(dashboard).toContain("- MVP-T14: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T15: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T15 Exact 10 Evidence Manifest: VERIFIED");
    expect(dashboard).toContain("- Phase 0.5 Final Freeze: COMPLETE / HUMAN APPROVED");
    expect(dashboard).toContain("- MVP-T16: AUTHORIZED / NOT STARTED");
    expect(dashboard).toContain("- MVP-T17: NOT AUTHORIZED");
    expect(dashboard).toContain("- M7: LOCKED");
    expect(dashboard).toContain("- EF0-A4-B Production Activation: NOT AUTHORIZED");
    expect(dashboard).toContain("- Phase 0: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- Phase 0.5: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- Phase 0.75: NOT COMPLETE");
    for (const path of Object.values(localAcceptanceEvidence).filter(
      (value) => typeof value === "string" && value.startsWith("docs/"),
    )) {
      expect(read(path)).not.toContain("SyntaxError");
    }
    expect(read(exact32Manifest)).toContain("Exactly **32 unique paths**");
    expect(read(exact32Manifest)).toContain(candidateSha);
    expect(read(exact32Manifest)).toContain(candidateTree);
  });

  it.each([
    ["wrong Candidate SHA", (r: GovernanceRegistryFixture) => { r.phase0Closure.assetReconciliation.candidateSha = "wrong"; }],
    ["wrong Candidate tree", (r: GovernanceRegistryFixture) => { r.phase0Closure.assetReconciliation.candidateTree = "wrong"; }],
    ["wrong Candidate count", (r: GovernanceRegistryFixture) => { r.phase0Closure.assetReconciliation.candidatePathCount = 33; }],
    ["missing Human Freeze", (r: GovernanceRegistryFixture) => { r.phase0Closure.gate1.humanFreezeDecision = "pending"; }],
    ["missing Freeze status", (r: GovernanceRegistryFixture) => { r.phase0Closure.assetReconciliation.freezeStatus = "not_executed"; }],
    ["missing evidence", (r: GovernanceRegistryFixture) => { delete r.phase0Closure.assetReconciliation.manifestRecord; }],
    ["successor activation", (r: GovernanceRegistryFixture) => { r.phase0Closure.gate2Status = "active"; }],
    ["MVP-T02 not Human accepted", (r: GovernanceRegistryFixture) => { r.phase0Closure.mvpDelivery.mvpT02 = "in_progress"; }],
    ["missing MVP-T02 Human decision", (r: GovernanceRegistryFixture) => { r.phase0Closure.mvpDelivery.mvpT02HumanDecision = "pending"; }],
    ["MVP-T05 already started", (r: GovernanceRegistryFixture) => { r.phase0Closure.mvpDelivery.mvpT05 = "in_progress"; }],
    ["MVP-T05 paused again", (r: GovernanceRegistryFixture) => { r.phase0Closure.gate2Status = "authorized_paused"; }],
    ["correction exception removed", (r: GovernanceRegistryFixture) => { delete r.phase0Closure.governanceCorrection; }],
    ["evidence closure not complete", (r: GovernanceRegistryFixture) => { r.phase0Closure.governanceCorrection!.evidenceSupplementation = "not_started"; }],
    ["Human result decision missing", (r: GovernanceRegistryFixture) => { delete r.phase0Closure.governanceCorrection!.humanResultDecision; }],
    ["missing Candidate evidence reference", (r: GovernanceRegistryFixture) => { delete r.phase0Closure.assetReconciliation.candidateConstructionEvidence; }],
    ["wrong formal promotion SHA", (r: GovernanceRegistryFixture) => { r.phase0Closure.mvpDelivery.formalPromotionSha = "wrong"; }],
    ["wrong reuse mapping", (r: GovernanceRegistryFixture) => { r.phase0Closure.mvpDelivery.mvpT03 = "not_started"; }],
  ])("fails closed on %s", (_label, mutate) => {
    const cwd = fixture(mutate);
    const result = checkMilestoneGate("M7", {
      cwd,
      runCommands: false,
      writeDashboard: false,
    });
    expect(result.foundationNextAction).toBe(
      "NO_AUTHORIZED_NEXT_MILESTONE (M7 locked)",
    );
    expect(result.gate).toBe("LOCKED");
  });
});
