import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string) {
  return readFileSync(path, "utf8");
}

describe("Technical Architecture v1.1 freeze", () => {
  const architecturePath =
    "docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md";

  test("freezes v1.1 as the canonical technical architecture without authorizing implementation", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain("Status: FROZEN");
    expect(architecture).toContain(
      "Authority: CANONICAL TECHNICAL ARCHITECTURE",
    );
    expect(architecture).toContain(
      "Implementation Status: Architecture only; this document does not authorize implementation",
    );
    expect(architecture).toContain(
      "Database Design、API Design、M7 与 Implementation Gate 保持关闭",
    );
  });

  test("preserves five layers and the single Kernel/CSE authority", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain("Product Experience Layer");
    expect(architecture).toContain("Application Layer");
    expect(architecture).toContain("Kernel Layer");
    expect(architecture).toContain("AI Intelligence Layer");
    expect(architecture).toContain("Infrastructure Layer");
    expect(architecture).toContain("CSE 是唯一语义提交权威");
    expect(architecture).toContain("Engine 必须保持无状态");
  });

  test("protects the Personal Evolution Runtime technical mapping", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain(
      "Personal Evolution Runtime 不成为第六技术层",
    );
    expect(architecture).toContain(
      "Evolution Orchestrator 是 Personal Evolution Loop 唯一 Application 编排入口",
    );
    expect(architecture).toContain("Model Alignment Projection");
    expect(architecture).toContain(
      "Prediction Error 不自动等于 Self / World Model Error",
    );
  });

  test("protects the four semantic contracts and target-specific correction", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain("Prediction Snapshot Contract");
    expect(architecture).toContain("Reality Comparison Contract");
    expect(architecture).toContain("Model Correction Candidate Contract");
    expect(architecture).toContain("Reality Experiment Candidate Contract");
    expect(architecture).toContain("Self / World Model 修正目标路由");
    expect(architecture).toContain(
      "World Model Projection 只能从 World Observation 与 World Belief 等规范来源重建",
    );
  });

  test("protects AI Gateway, Event Governance, deployment and data-flow boundaries", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain(
      "AI Gateway 是 Application / AI Intelligence 与具体 Provider 之间的唯一技术出口",
    );
    expect(architecture).toContain("Event Governance Architecture");
    expect(architecture).toContain("Deployment Architecture");
    expect(architecture).toContain("Prediction–Reality–Correction Data Flow");
    expect(architecture).toContain("at-least-once + 幂等 Consumer");
  });

  test("has a passing architecture review and explicit freeze record", () => {
    const review = read("docs/TechnicalArchitectureV1.1Review.md");
    const freezeRecord = read("docs/TechnicalArchitectureV1.1FreezeRecord.md");

    expect(review).toContain("Status: PASS");
    expect(review).toContain("Architecture Review Result: PASS");
    expect(review).toContain("Implementation Authority: NONE");
    expect(freezeRecord).toContain("Status: FROZEN");
    expect(freezeRecord).toContain(
      "Authority: CANONICAL TECHNICAL ARCHITECTURE",
    );
    expect(freezeRecord).toContain("User Confirmation: CONFIRMED");
    expect(freezeRecord).toContain("Implementation Authority: NONE");
  });

  test("registers the freeze without authorizing forbidden downstream work", () => {
    const freezePolicy = read("docs/FreezePolicy.md");
    const roadmap = read("docs/RMP-Roadmap.md");
    const changelog = read("docs/CHANGELOG.md");
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(freezePolicy).toContain(
      "## Technical Architecture Specification v1.1 Frozen",
    );
    expect(freezePolicy).toContain(
      "tests/kernel/technical-architecture-v1.1.acceptance.test.ts",
    );
    expect(roadmap).toContain("## Technical Architecture v1.1");
    expect(roadmap).toContain("Status: Frozen Canonical Technical Architecture");
    expect(changelog).toContain(
      "## Technical Architecture v1.1 - Canonical Freeze",
    );
    const allowedNextStep = dashboard
      .split("## Allowed Next Step")[1]
      ?.split("## Forbidden")[0];

    expect(allowedNextStep).toMatch(
      /- (?:Growth Path AI \(CBP4\)|CBP4-CUTOVER-EX1: Growth Path AI Unique-Entry Cutover \+ Atomic Generation Audit \(Freeze Exception\)|NO_AUTHORIZED_NEXT_MILESTONE \(M7 locked\))/,
    );
    expect(allowedNextStep).not.toContain("Database Design");
    expect(allowedNextStep).not.toContain("API Design");
    expect(allowedNextStep).not.toContain("Feedback (M7)");
    expect(allowedNextStep).not.toMatch(/- M7:/);
  });
});
