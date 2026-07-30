import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string) {
  return readFileSync(path, "utf8");
}

const productArchitectureAuthorities = [
  "docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md",
  "docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md",
  "docs/RMP-Life-OS-Personal-Evolution-Architecture-v1.0.md",
  "docs/RMP-Life-OS-Personal-Evolution-Architecture-v1.1.md",
  "docs/RMP-Life-OS-Personal-Evolution-Intelligence-Architecture-v3.0.md",
];

const historicalAndCurrentGateStatement =
  "冻结时 `Allowed Next Step` 为 `Closed Beta Preparation`；完成已认证的 CBP2-EX1 集成后，当前 `Allowed Next Step` 为 `Growth Path AI (CBP4)`；";

describe("Product Architecture Closed Beta progression governance closure", () => {
  test("all current product architecture authorities distinguish freeze-time history from the current gate", () => {
    for (const path of productArchitectureAuthorities) {
      const source = read(path);

      expect(source, path).toContain(historicalAndCurrentGateStatement);
      expect(source, path).not.toMatch(
        /当前\s*`Allowed Next Step`\s*(?:仍是|继续是|是)\s*`?Closed Beta Preparation`?/,
      );
      expect(source, path).not.toContain("当前只允许 Closed Beta Preparation");
    }
  });

  test("central governance has no unqualified claim that Closed Beta Preparation is still current", () => {
    const roadmap = read("docs/RMP-Roadmap.md");

    expect(roadmap).toContain(
      "After the separately authorized CBP2-EX1 freeze, the current Dashboard Allowed Next Step is `Growth Path AI (CBP4)`",
    );
    expect(roadmap).not.toContain(
      "`Closed Beta Preparation` remains the Dashboard's Allowed Next Step",
    );
  });

  test("the temporal wording correction is governed by a closed exception, review, and freeze record", () => {
    const exception = read(
      "docs/Exceptions/PA-GOV-EX1-Closed-Beta-Progression-Closure.md",
    );
    const review = read("docs/ProductArchitectureProgressionClosureReview.md");
    const freezeRecord = read(
      "docs/ProductArchitectureProgressionClosureFreezeRecord.md",
    );
    const freezePolicy = read("docs/FreezePolicy.md");
    const changelog = read("docs/CHANGELOG.md");

    expect(exception).toContain("Status: APPROVED AND CLOSED");
    expect(exception).toContain("Implementation Authority: NONE");
    expect(review).toContain("Status: PASS");
    expect(review).toContain("Implementation Authority: NONE");
    expect(freezeRecord).toContain("Status: FROZEN");
    expect(freezeRecord).toContain("Implementation Authority: NONE");
    expect(freezePolicy).toContain(
      "## PA-GOV-EX1 Product Architecture Progression Closure",
    );
    expect(changelog).toContain(
      "## Product Architecture Closed Beta Progression Governance Closure",
    );
  });

  test("the current Dashboard remains authoritative and M7 remains locked", () => {
    const dashboard = read("docs/MilestoneDashboard.md");
    const allowedNextStep = dashboard
      .split("## Allowed Next Step")[1]
      ?.split("## Forbidden")[0];

    expect(allowedNextStep).toMatch(
      /- (?:Growth Path AI \(CBP4\)|NO_AUTHORIZED_NEXT_MILESTONE \(M7 locked\))/,
    );
    expect(allowedNextStep).not.toContain("Closed Beta Preparation");
    expect(allowedNextStep).not.toContain("Feedback (M7)");
    expect(allowedNextStep).not.toMatch(/- M7:/);
    expect(dashboard).toContain(
      "| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |",
    );
  });
});
