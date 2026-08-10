import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string): string {
  return readFileSync(path, "utf8");
}

const paths = {
  canonical:
    "docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md",
  rationale: "docs/RMP-Life-OS-Product-Paradigm-Rationale.md",
  traceability:
    "docs/RMP-Life-OS-Product-Architecture-Implementation-Traceability.md",
  correction: "docs/ProductArchitectureV2AuthorityHygieneCorrectionRecord.md",
  dashboard: "docs/MilestoneDashboard.md",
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

  test("keeps paradigm rationale outside normative product authority", () => {
    const rationale = read(paths.rationale);

    expect(rationale).toContain("Authority: NON-NORMATIVE");
    expect(rationale).toContain("Implementation Authority: NONE");
    expect(rationale).toContain("范式降维打击的核心规律");
    expect(rationale).toContain(
      "不得修改、覆盖或解释替代任何 Frozen Product Architecture",
    );
  });

  test("separates architecture definition from implementation evidence", () => {
    const traceability = read(paths.traceability);

    for (const gate of [
      "Architecture",
      "Contract",
      "Runtime",
      "Test",
      "Release",
    ]) {
      expect(traceability).toContain(gate);
    }

    expect(traceability).toContain("YES / PARTIAL / NO / N/A");
    expect(traceability).toContain("冻结不等于 Runtime 完成");
    expect(traceability).toContain("Governed Personal Model Update");
    expect(traceability).toContain("Next Cycle Reads Accepted Model Version");
    expect(traceability).toContain("92% 仅表示产品架构定义与治理完成度");
  });

  test("records a user-confirmed and reversible baseline correction", () => {
    const correction = read(paths.correction);
    const dashboard = read(paths.dashboard);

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
      "- EF0-A4-B Runtime Coordination Authority Foundation only",
    );
    expect(dashboard).not.toContain("- EF0-A2 Application Contract only");
    expect(dashboard).toContain("- CBP-UI-001 Problem Solver Action Home only");
  });
});
