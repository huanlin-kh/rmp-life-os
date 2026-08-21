import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T07 Frozen regression", () => {
  test("freezes the Exact 57 Candidate and preserves the fail-closed successor ceiling", () => {
    const manifest = readFileSync("docs/EngineeringFoundation/MVP-T07-Exact-Manifest.md", "utf8");
    const paths = [...manifest.matchAll(/`((?:src|mylifeos|tests|docs|scripts)\/[^`]+)`/g)].map((match) => match[1]);
    expect(new Set(paths).size).toBe(57);
    const candidate = "5689a43e7f324eabc10c7bb8560627e422425765";
    const changed = execFileSync(
      "git", ["diff-tree", "--no-commit-id", "--name-only", "-r", candidate],
      { encoding: "utf8" },
    ).trim().split(/\n/).filter(Boolean);
    expect(changed.sort()).toEqual([...new Set(paths)].sort());
    expect(execFileSync("git", ["rev-parse", `${candidate}^{tree}`], { encoding: "utf8" }).trim())
      .toBe("4a8ee47aba881264156da98b2df7047b28208316");
    const registry = JSON.parse(readFileSync(
      "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json",
      "utf8",
    ));
    const dashboard = readFileSync("docs/MilestoneDashboard.md", "utf8");
    expect(registry.phase0Closure.gate4).toMatchObject({
      candidateSha: candidate,
      candidateTree: "4a8ee47aba881264156da98b2df7047b28208316",
      humanResultDecision: "option_a_accepted",
      freezeStatus: "frozen",
      freezeDecision: "option_a_approved",
    });
    expect(registry.phase0Closure.gate4Status).toBe("complete_frozen");
    expect(registry.phase0Closure.phase0FinalFreeze).toBe("frozen_human_approved");
    expect(dashboard).toContain("- Gate 1–4: COMPLETE / FROZEN");
    expect(registry.phase0Closure.mvpDelivery.mvpT08).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT09).toBe("pass_human_accepted");
    expect(dashboard).toContain(
      "- Product Integration and Necessary UI Closure — Consolidated Read-Only Admission Audit and Single Construction Package only",
    );
    expect(dashboard).toContain("- MVP-T01–T15: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE");
    expect(dashboard).toContain("- Phase 0: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- MVP-T12 Exact 76 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T13 Exact 60 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T13: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T14 Exact 58 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T14: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T15: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T16: AUTHORIZED / NOT STARTED");
    expect(dashboard).toContain("- MVP-T17: NOT AUTHORIZED");
    expect(dashboard).toContain("- Phase 0.5: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- Phase 0.5 Final Freeze: COMPLETE / HUMAN APPROVED");
    expect(dashboard).toContain("- M7: LOCKED");
  });

  test("keeps Legacy writes policy-owned and exposes one fail-closed audited adapter", () => {
    const legacy = readFileSync("mylifeos/mylifeos/Application/Legacy/LegacyRuntimeBoundary.swift", "utf8");
    expect(legacy).toContain("sendGoverned");
    expect(legacy).toContain("GovernanceAuditRecording");
    expect(legacy).toContain(".commandRejected");
    expect(legacy).toContain(".commandAccepted");
    expect(legacy).not.toContain("try? await governanceAudit.record");
  });
});
