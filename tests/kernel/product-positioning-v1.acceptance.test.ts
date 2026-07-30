import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string) {
  return readFileSync(path, "utf8");
}

function metadataPreamble(source: string) {
  const firstSection = source.indexOf("\n## ");
  expect(firstSection).toBeGreaterThanOrEqual(0);

  return source.slice(0, firstSection);
}

function section(source: string, startHeading: string) {
  const start = source.indexOf(startHeading);
  expect(start).toBeGreaterThanOrEqual(0);

  const next = source.indexOf("\n## ", start + 1);
  return source.slice(start, next === -1 ? undefined : next);
}

describe("RMP Life OS Product Positioning Specification v1.0 freeze", () => {
  const positioningPath =
    "docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md";

  test("freezes Personal Evolution System as strategic positioning without implementation authority", () => {
    const positioning = read(positioningPath);
    const positioningMetadata = metadataPreamble(positioning);

    expect(positioningMetadata).toContain("Status: FROZEN");
    expect(positioningMetadata).not.toContain("Status: PROPOSED");
    expect(positioning).not.toContain("Status: PROPOSED");
    expect(positioning).not.toContain("本文档保持 `PROPOSED`");
    expect(positioning).not.toContain("不标记为 `FROZEN`");
    expect(positioningMetadata).toContain(
      "Authority: STRATEGIC PRODUCT POSITIONING",
    );
    expect(positioningMetadata).toContain("Implementation Authority: NONE");
    expect(positioning).toContain("Personal Evolution System｜个人进化系统");
  });

  test("protects user sovereignty and separates product feedback from real growth", () => {
    const positioning = read(positioningPath);

    expect(positioning).toContain("不能替用户定义意义或作出最终选择");
    expect(positioning).toContain(
      "游戏数值不定义真实能力、身份或人的价值",
    );
    expect(positioning).toContain(
      "Identity Change 不是每次循环的必然结果",
    );
    expect(positioning).toContain(
      "AI 不保存规范事实，不直接提交 Model Update",
    );
  });

  test("defines a complete strategic loop while keeping the current implementation claim honest", () => {
    const positioning = read(positioningPath);

    expect(positioning).toContain("理解自我 Self");
    expect(positioning).toContain("现实行动 Action");
    expect(positioning).toContain("复盘与学习 Reflection / Learning Proposal");
    expect(positioning).toContain(
      "用户确认的模型更新 Governed Model Update",
    );
    expect(positioning).toContain(
      "Closed Beta 只验证已有 M1–M6 能否帮助用户从模糊意图走到清晰、可执行的当前行动",
    );
  });

  test("has a passing review, freeze record, and keeps implementation locked during legal gate progression", () => {
    const reviewMetadata = metadataPreamble(
      read("docs/ProductPositioningV1Review.md"),
    );
    const freezeMetadata = metadataPreamble(
      read("docs/ProductPositioningV1FreezeRecord.md"),
    );
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(reviewMetadata).toContain("Status: PASS");
    expect(reviewMetadata).not.toContain("Status: PROPOSED");
    expect(reviewMetadata).toContain("Implementation Authority: NONE");
    expect(freezeMetadata).toContain("Status: FROZEN");
    expect(freezeMetadata).not.toContain("Status: PROPOSED");
    expect(freezeMetadata).toContain("User Confirmation: CONFIRMED");
    expect(freezeMetadata).toContain("Implementation Authority: NONE");
    const allowedNextStep = dashboard
      .split("## Allowed Next Step")[1]
      ?.split("## Forbidden")[0];

    expect(allowedNextStep).toMatch(
      /- (?:Growth Path AI \(CBP4\)|NO_AUTHORIZED_NEXT_MILESTONE \(M7 locked\))/,
    );
    expect(allowedNextStep).not.toContain("Feedback (M7)");
    expect(allowedNextStep).not.toMatch(/- M7:/);
    expect(dashboard).toContain("| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
  });

  test("registers the freeze in central governance without opening implementation", () => {
    const freezePolicy = read("docs/FreezePolicy.md");
    const roadmap = read("docs/RMP-Roadmap.md");
    const changelog = read("docs/CHANGELOG.md");
    const freezePolicySection = section(
      freezePolicy,
      "## Product Positioning Specification v1.0 Frozen",
    );
    const positioningSection = section(
      roadmap,
      "## Product Positioning Specification v1.0",
    );

    expect(freezePolicy.indexOf("## Product Positioning Specification v1.0 Frozen")).toBeLessThan(
      freezePolicy.indexOf("## Technical Architecture Specification v1.1 Frozen"),
    );
    expect(freezePolicySection).toContain(
      "tests/kernel/product-positioning-v1.acceptance.test.ts",
    );
    expect(freezePolicySection).toContain(
      "Authority: STRATEGIC PRODUCT POSITIONING",
    );
    expect(freezePolicySection).toContain("Implementation Authority: NONE");
    expect(freezePolicySection).toContain("product category");
    expect(freezePolicySection).toContain(
      "target users, including the Closed Beta user",
    );
    expect(freezePolicySection).toContain(
      "core problems, value, and differentiation",
    );
    expect(freezePolicySection).toContain(
      "strategic Personal Evolution Loop",
    );
    expect(freezePolicySection).toContain(
      "six product systems and their authority boundaries",
    );
    expect(freezePolicySection).toContain(
      "eight product-design review questions",
    );
    expect(freezePolicySection).toContain("new positioning review");
    expect(freezePolicySection).toContain("explicit user confirmation");
    expect(freezePolicySection).toContain("versioned freeze record/update");
    expect(freezePolicySection).toContain(
      "applicable Architecture Exception handling",
    );
    expect(freezePolicySection).toContain(
      "Dashboard and MDS cannot be bypassed",
    );
    expect(freezePolicySection).toContain(
      "npx vitest run tests/kernel/product-positioning-v1.acceptance.test.ts",
    );
    expect(positioningSection).toContain("Status: Frozen Strategic Positioning");
    expect(positioningSection).toContain("Implementation Authority: NONE");
    expect(positioningSection).toContain(
      "At freeze time, the Dashboard's Allowed Next Step was `Closed Beta Preparation`",
    );
    expect(positioningSection).toContain(
      "After the separately authorized CBP2-EX1 freeze, the current Dashboard Allowed Next Step is `Growth Path AI (CBP4)`",
    );
    expect(changelog).toContain(
      "## Product Positioning Specification v1.0 - Strategic Freeze",
    );
  });
});
