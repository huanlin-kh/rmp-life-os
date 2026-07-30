import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string) {
  return readFileSync(path, "utf8");
}

describe("Personal Evolution Intelligence Architecture v3.0 freeze", () => {
  const architecturePath =
    "docs/RMP-Life-OS-Personal-Evolution-Intelligence-Architecture-v3.0.md";

  test("freezes v3.0 as the unified succession index without authorizing implementation", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain("Status: FROZEN");
    expect(architecture).toContain(
      "Authority: CANONICAL UNIFIED ARCHITECTURE AND SUCCESSION INDEX",
    );
    expect(architecture).toContain(
      "Implementation Status: Architecture only; this document does not authorize implementation",
    );
    expect(architecture).toContain(
      "v3.0 不授权修改 Kernel、Engine、UI、Database、API 或 Prompt",
    );
  });

  test("preserves existing domain authorities and the single Kernel/CSE authority", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain("Personal Intelligence OS Product Architecture v2.0");
    expect(architecture).toContain("Personal Evolution Theory v1.0");
    expect(architecture).toContain("Personal Evolution Architecture v1.0");
    expect(architecture).toContain("Personal Evolution Architecture v1.1");
    expect(architecture).toContain("Kernel 继续是唯一语义事实与规则系统");
    expect(architecture).toContain("CSE 继续是唯一语义提交权威");
  });

  test("protects the six architecture corrections", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain("十个核心进化语义角色");
    expect(architecture).toContain("Validated Adaptive Change");
    expect(architecture).toContain(
      "Identity Transition Proposal or No Identity Change",
    );
    expect(architecture).toContain(
      "Challenge System 是跨理论、语义、决策、规划和行动的组合机制",
    );
    expect(architecture).toContain(
      "Personal Evolution Assets 是由用户拥有的高敏感个人数据和长期个人智能资产",
    );
    expect(architecture).toContain(
      "Personal Evolution System 成为第二 Kernel | 它只是理论和能力总称",
    );
  });

  test("keeps Engine, AI, identity, and milestone boundaries governed", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain("Engine 不保存状态");
    expect(architecture).toContain("AI 不替用户决定 Meaning、Identity、Goal、Challenge 或 Decision");
    expect(architecture).toContain(
      "当前只允许执行 Dashboard 登记的 `Growth Path AI (CBP4)` 治理步骤",
    );
    expect(architecture).toContain("M1–M6 保持 Frozen，M7 保持锁定");
  });

  test("has a passing independent review and an explicit freeze record", () => {
    const review = read("docs/PersonalEvolutionIntelligenceArchitectureV3Review.md");
    const freezeRecord = read(
      "docs/PersonalEvolutionIntelligenceArchitectureV3FreezeRecord.md",
    );

    expect(review).toContain("Status: PASS");
    expect(review).toContain("Implementation Authority: NONE");
    expect(review).toContain("## 4. Kernel and CSE Compatibility");
    expect(freezeRecord).toContain("Status: FROZEN");
    expect(freezeRecord).toContain(
      "Authority: CANONICAL UNIFIED ARCHITECTURE AND SUCCESSION INDEX",
    );
    expect(freezeRecord).toContain("Implementation Authority: NONE");
  });

  test("registers the v3.0 freeze in every central governance entry", () => {
    const freezePolicy = read("docs/FreezePolicy.md");
    const roadmap = read("docs/RMP-Roadmap.md");
    const changelog = read("docs/CHANGELOG.md");
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(freezePolicy).toContain(
      "## Personal Evolution Intelligence Architecture v3.0 Frozen",
    );
    expect(freezePolicy).toContain(
      "tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts",
    );
    expect(roadmap).toContain(
      "## Personal Evolution Intelligence Architecture v3.0",
    );
    expect(roadmap).toContain("Status: Frozen Unified Architecture");
    expect(changelog).toContain(
      "## 3.0.0 - Personal Evolution Intelligence Architecture v3.0",
    );
    expect(dashboard).toMatch(
      /- (?:Growth Path AI \(CBP4\)|CBP4-CUTOVER-EX1: Growth Path AI Unique-Entry Cutover \+ Atomic Generation Audit \(Freeze Exception\)|NO_AUTHORIZED_NEXT_MILESTONE \(M7 locked\))/,
    );
    expect(dashboard).not.toContain("Feedback (M7)");
    expect(dashboard).not.toMatch(/## Allowed Next Step[\s\S]*?- M7:/);
    expect(read("docs/Exceptions/PEI-V3-EX1-Closed-Beta-Progression.md"))
      .toContain("Architecture Exception: PASS");
  });
});
