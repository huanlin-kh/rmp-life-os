import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string) {
  return readFileSync(path, "utf8");
}

describe("Conceptual System Architecture v1 governance", () => {
  test("registers an architecture-only exception without changing CBP4 delivery progression", () => {
    const exception = read(
      "docs/Exceptions/CSA-V1-EX1-CBP4-Progression.md",
    );
    const freezePolicy = read("docs/FreezePolicy.md");
    const roadmap = read("docs/RMP-Roadmap.md");
    const dashboard = read("docs/MilestoneDashboard.md");
    const allowedNextStep = dashboard
      .split("## Allowed Next Step")[1]
      ?.split("## Forbidden")[0];

    expect(exception).toContain("Status: APPROVED");
    expect(exception).toContain("Implementation Authority: NONE");
    expect(exception).toContain("Architecture Exception: PASS");
    expect(freezePolicy).toContain(
      "CSA-V1-EX1 Conceptual Architecture Documentation",
    );
    expect(roadmap).toContain("## Conceptual System Architecture v1.0");
    expect(allowedNextStep).toContain("- Growth Path AI (CBP4)");
    expect(allowedNextStep).not.toContain("Conceptual System Architecture");
    expect(allowedNextStep).not.toContain("Database Design");
    expect(allowedNextStep).not.toContain("M7");
  });
});
