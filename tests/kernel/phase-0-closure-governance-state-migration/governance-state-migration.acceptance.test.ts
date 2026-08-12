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
  "Gate 1 AI Boundary Freeze Result Human Decision only";
const candidateSha = "45f3d7da2ab1e3370cddfc73e4b695bcc264829e";
const candidateTree = "20e06b3bdb652bd1ba68b950186cc516b53f7de4";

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

    expect(registry.schemaVersion).toBe("3.0.0");
    expect(registry.phase0Closure.allowedStep).toBe(allowedStep);
    expect(registry.phase0Closure.gate1).toMatchObject({
      readinessStatus: "frozen",
      implementationStatus: "frozen",
      freezeCriteria: "pass_human_accepted",
      humanFreezeDecision: "option_a_approved",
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
    });
    expect(result.foundationAuthorization).toBe(
      "EF0-A4-B Runtime Coordination Authority Foundation — FROZEN",
    );
    expect(result.foundationNextAction).toBe(allowedStep);
    expect(result.gate).toBe("LOCKED");
    expect(dashboard).toContain(`## Allowed Next Step\n\n- ${allowedStep}`);
    expect(dashboard).toContain("- Gate 1 Candidate Construction: COMPLETE / PASS");
    expect(dashboard).toContain(`- Gate 1 AI Boundary Candidate SHA: ${candidateSha}`);
    expect(dashboard).toContain(`- Gate 1 AI Boundary Candidate Tree: ${candidateTree}`);
    expect(dashboard).toContain("- Gate 1 Exact Candidate Paths: 32");
    expect(dashboard).toContain("- Gate 1 Freeze Review: COMPLETE / PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- Gate 1 Human Freeze Decision: OPTION A — APPROVED");
    expect(dashboard).toContain("- Gate 1 Freeze: FROZEN");
    expect(dashboard).toContain("- Gate 2–4: NOT ACTIVE");
    expect(dashboard).toContain("- EF0-A4-B Production Activation: NOT AUTHORIZED");
    expect(dashboard).toContain("- Phase 0 Final Freeze: NOT AUTHORIZED");
    expect(dashboard).toContain("- Phase 0.75: NOT AUTHORIZED");
  });

  it.each([
    ["wrong Candidate SHA", (r: any) => { r.phase0Closure.assetReconciliation.candidateSha = "wrong"; }],
    ["wrong Candidate tree", (r: any) => { r.phase0Closure.assetReconciliation.candidateTree = "wrong"; }],
    ["wrong Candidate count", (r: any) => { r.phase0Closure.assetReconciliation.candidatePathCount = 33; }],
    ["missing Human Freeze", (r: any) => { r.phase0Closure.gate1.humanFreezeDecision = "pending"; }],
    ["missing Freeze status", (r: any) => { r.phase0Closure.assetReconciliation.freezeStatus = "not_executed"; }],
    ["missing evidence", (r: any) => { delete r.phase0Closure.assetReconciliation.manifestRecord; }],
    ["successor activation", (r: any) => { r.phase0Closure.gate2Status = "active"; }],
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
