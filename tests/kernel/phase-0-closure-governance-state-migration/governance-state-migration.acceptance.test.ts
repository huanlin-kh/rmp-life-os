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
  "MVP-T06 Gate 3 Legacy Classification and Isolation only";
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

const read = (path: string) => readFileSync(join(root, path), "utf8");

function fixture(mutator: (registry: Record<string, any>) => void): string {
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
  const registry = JSON.parse(readFileSync(join(cwd, registryPath), "utf8"));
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
      successorPolicy: "mvp_t06_only_no_automatic_successor",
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
      "gate3_legacy_classification_and_isolation",
    );
    expect(registry.phase0Closure.gate2Status).toBe("complete_frozen");
    expect(registry.phase0Closure.gate3Status).toBe("authorized_not_started");
    expect(registry.phase0Closure.gate4Status).toBe("sequenced_not_active");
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
    expect(dashboard).toContain(`## Allowed Next Step\n\n- ${allowedStep}`);
    expect(dashboard).toContain("- Gate 1: COMPLETE");
    expect(dashboard).toContain(`- Gate 1 AI Boundary Candidate SHA: ${candidateSha}`);
    expect(dashboard).toContain(`- Gate 1 AI Boundary Candidate Tree: ${candidateTree}`);
    expect(dashboard).toContain("- Gate 1 Exact Candidate Paths: 32");
    expect(dashboard).toContain("- Gate 1 Freeze Review: COMPLETE / PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- Gate 1 Human Freeze Decision: OPTION A — APPROVED");
    expect(dashboard).toContain("- Gate 1 Freeze: FROZEN");
    expect(dashboard).toContain("- Gate 1 Formal Evidence Reachability Closure: COMPLETE / PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- Gate 1 Formal Evidence: 8/8 READABLE / ZERO DANGLING REFERENCES");
    expect(dashboard).toContain("- Gate 1 Four-Dimension Review: PASS");
    expect(dashboard).toContain("- Gate 1: COMPLETE");
    expect(dashboard).toContain("- Formal Promotion: HUMAN ACCEPTED — `40c68103aec060ba02e3aa1165789d853a071f91`");
    expect(dashboard).toContain("- MVP-T01 Current Construction State Audit: PASS / HUMAN CONFIRMED");
    expect(dashboard).toContain("- MVP-T03 Gate 1 Candidate: REUSED PASS");
    expect(dashboard).toContain("- MVP-T04 Gate 1 Freeze: REUSED PASS");
    expect(dashboard).toContain("- MVP-T02 Workspace Asset Protection: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T01–T04 Local Acceptance: 4/4 PASS");
    expect(dashboard).toContain("- MVP-T05 Gate 2 Persistence Boundary Closure: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- Active Gate: Gate 3 — Legacy Classification and Isolation");
    expect(dashboard).toContain("- Gate 2: COMPLETE");
    expect(dashboard).toContain("- Gate 3: AUTHORIZED / NOT STARTED");
    expect(dashboard).toContain("- Gate 4: NOT ACTIVE");
    expect(dashboard).toContain("- EF0-A4-B Production Activation: NOT AUTHORIZED");
    expect(dashboard).toContain("- Phase 0 Final Freeze: NOT AUTHORIZED");
    expect(dashboard).toContain("- Phase 0.75: NOT AUTHORIZED");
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
    ["wrong Candidate SHA", (r: any) => { r.phase0Closure.assetReconciliation.candidateSha = "wrong"; }],
    ["wrong Candidate tree", (r: any) => { r.phase0Closure.assetReconciliation.candidateTree = "wrong"; }],
    ["wrong Candidate count", (r: any) => { r.phase0Closure.assetReconciliation.candidatePathCount = 33; }],
    ["missing Human Freeze", (r: any) => { r.phase0Closure.gate1.humanFreezeDecision = "pending"; }],
    ["missing Freeze status", (r: any) => { r.phase0Closure.assetReconciliation.freezeStatus = "not_executed"; }],
    ["missing evidence", (r: any) => { delete r.phase0Closure.assetReconciliation.manifestRecord; }],
    ["successor activation", (r: any) => { r.phase0Closure.gate2Status = "active"; }],
    ["MVP-T02 not Human accepted", (r: any) => { r.phase0Closure.mvpDelivery.mvpT02 = "in_progress"; }],
    ["missing MVP-T02 Human decision", (r: any) => { r.phase0Closure.mvpDelivery.mvpT02HumanDecision = "pending"; }],
    ["MVP-T05 already started", (r: any) => { r.phase0Closure.mvpDelivery.mvpT05 = "in_progress"; }],
    ["MVP-T05 paused again", (r: any) => { r.phase0Closure.gate2Status = "authorized_paused"; }],
    ["correction exception removed", (r: any) => { delete r.phase0Closure.governanceCorrection; }],
    ["evidence closure not complete", (r: any) => { r.phase0Closure.governanceCorrection.evidenceSupplementation = "not_started"; }],
    ["Human result decision missing", (r: any) => { delete r.phase0Closure.governanceCorrection.humanResultDecision; }],
    ["missing Candidate evidence reference", (r: any) => { delete r.phase0Closure.assetReconciliation.candidateConstructionEvidence; }],
    ["wrong formal promotion SHA", (r: any) => { r.phase0Closure.mvpDelivery.formalPromotionSha = "wrong"; }],
    ["wrong reuse mapping", (r: any) => { r.phase0Closure.mvpDelivery.mvpT03 = "not_started"; }],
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
