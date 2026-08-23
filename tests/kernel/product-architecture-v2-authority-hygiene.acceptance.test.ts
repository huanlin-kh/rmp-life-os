import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string): string {
  return readFileSync(path, "utf8");
}

const paths = {
  canonical:
    "docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md",
  correction: "docs/ProductArchitectureV2AuthorityHygieneCorrectionRecord.md",
  dashboard: "docs/MilestoneDashboard.md",
  registry:
    "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json",
  closedBetaRegistry:
    "docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json",
} as const;

describe("Product Architecture v2.0 authority hygiene", () => {
  test("keeps the canonical architecture on its frozen baseline", () => {
    const canonical = read(paths.canonical);

    expect(canonical).not.toContain("范式降维打击的核心规律");
    expect(canonical).toContain(
      [
        "## 29. 冻结不等于实现",
        "",
        "本文档是产品架构权威，不是实现计划。任何后续工作仍必须：",
        "",
        "```text",
        "Milestone Dashboard",
        "→ Allowed Next Step",
        "→ MDS",
        "→ Knowledge Library",
        "→ Contract",
        "→ Engine",
        "→ Unit Test",
        "→ Integration Test",
        "→ Architecture Review",
        "→ Freeze",
        "```",
      ].join("\n"),
    );

    const fenceCount = canonical.match(/```/g)?.length ?? 0;
    expect(fenceCount % 2).toBe(0);
  });

  test("records a user-confirmed and reversible baseline correction", () => {
    const correction = read(paths.correction);
    const dashboard = read(paths.dashboard);
    const allowedStep = JSON.parse(read(paths.registry)).phase0Closure.allowedStep;
    const closedBeta = JSON.parse(read(paths.closedBetaRegistry));

    expect(correction).toContain("Correction Type: FROZEN BASELINE RESTORATION");
    expect(correction).toContain("User Confirmation: CONFIRMED — 2026-08-08");
    expect(correction).toContain("Semantic Architecture Change: NONE");
    expect(correction).toContain("Implementation Authority: NONE");
    expect(correction).toContain("Rollback");
    expect(correction).toContain("EF0-A2 Application Contract only");
    expect(dashboard).toContain(
      "- Frozen Predecessor: EF0-A3 Application Boundary — FROZEN",
    );
    expect(dashboard).toContain(
      "- Frozen Foundation: EF0-A4-A Application Composition Hardening — FROZEN",
    );
    expect(dashboard).toContain(
      `- ${allowedStep}`,
    );
    expect(dashboard).not.toContain("- EF0-A2 Application Contract only");
    expect(closedBeta).toMatchObject({
      id: "CBP-UI-001",
      authorizationStatus: "approved",
      allowedStep: "Problem Solver Action Home only",
    });
    const dashboardAllowedSteps = dashboard
      .match(/## Allowed Next Step\n([\s\S]*?)\n## Forbidden/)?.[1]
      .trim()
      .split("\n")
      .filter(Boolean);
    expect(dashboardAllowedSteps).toEqual([
      "- Phase 0–0.5 Canonical Exact 73 Client Authentication、Client↔Relay E2E and Release Closure Consolidated Construction and Validation only",
    ]);
    expect(dashboardAllowedSteps).not.toContain(
      "- CBP-UI-001 Problem Solver Action Home only",
    );
    expect(dashboard).toContain("- Gate 1–4: COMPLETE / FROZEN");
    expect(dashboard).toContain("- MVP-T01–T15: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE");
    expect(dashboard).toContain("- MVP-T12 Exact 76 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T12 Local Acceptance: 6/6 PASS");
    expect(dashboard).toContain("- MVP-T13 Exact 60 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T13: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T14 Exact 58 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T14: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T15: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T16: AUTHORIZED / NOT STARTED");
    expect(dashboard).toContain("- MVP-T17: NOT AUTHORIZED");
    expect(dashboard).toContain("- Phase 0: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- Phase 0.5: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- M7: LOCKED");
  });
});
