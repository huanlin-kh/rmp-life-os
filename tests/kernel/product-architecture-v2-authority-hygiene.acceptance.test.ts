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
    expect(dashboard).toContain("- CBP-UI-001 Problem Solver Action Home only");
  });
});
