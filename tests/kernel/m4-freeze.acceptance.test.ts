import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string) {
  return readFileSync(path, "utf8");
}

describe("M4 Position System Freeze", () => {
  test("M4 milestone record freezes Position System and opens Blueprint Knowledge Library", () => {
    const milestone = read("docs/Milestones/M4.md");

    expect(milestone).toContain("Milestone: M4");
    expect(milestone).toContain("Name: Position System");
    expect(milestone).toContain("Status: Frozen");
    expect(milestone).toContain("Position Knowledge Library");
    expect(milestone).toContain("Position Contract");
    expect(milestone).toContain("Position Evaluation Engine");
    expect(milestone).toContain("Position Unit Test");
    expect(milestone).toContain("Position Integration Test");
    expect(milestone).toContain("Architecture Review: PASS");
    expect(milestone).toContain("Kernel: PASS");
    expect(milestone).toContain("M1: PASS");
    expect(milestone).toContain("M2: PASS");
    expect(milestone).toContain("M3: PASS");
    expect(milestone).toContain("Allowed Next Module: Blueprint Knowledge Library");
  });

  test("Freeze Policy forbids free Position changes and requires test:m4 before merge", () => {
    const policy = read("docs/FreezePolicy.md");

    expect(policy).toContain("## M4 Frozen");
    expect(policy).toContain("RMP Milestone M4 Position System is frozen.");
    expect(policy).toContain("Position Knowledge Library");
    expect(policy).toContain("Position Contract");
    expect(policy).toContain("Position Evaluation Engine");
    expect(policy).toContain("Kernel Test fails.");
    expect(policy).toContain("Architecture Review fails.");
    expect(policy).toContain("Regression Test fails.");
    expect(policy).toContain("A P0 bug is found.");
    expect(policy).toContain("npm run test:m4");
  });

  test("Roadmap keeps Position frozen after Action Freeze", () => {
    const roadmap = read("docs/RMP-Roadmap.md");
    const changelog = read("docs/CHANGELOG.md");
    const m4Start = roadmap.indexOf("## M4: Position");
    const m5Start = roadmap.indexOf("## M5: Blueprint");
    const m6Start = roadmap.indexOf("## M6: Action");
    const closedBetaStart = roadmap.indexOf("## Closed Beta Preparation");
    const m4Section = roadmap.slice(m4Start, m5Start);
    const m5Section = roadmap.slice(m5Start, m6Start);
    const m6Section = roadmap.slice(m6Start, closedBetaStart);
    const closedBetaSection = roadmap.slice(closedBetaStart, roadmap.indexOf("\n## ", closedBetaStart + 1));

    expect(m4Section).toContain("Phase: 3");
    expect(m4Section).toContain("Status: Frozen");
    expect(m4Section).toContain("Freeze requirement:");
    expect(m4Section).toContain("npm run test:m4");
    expect(m5Section).toContain("Status: Frozen");
    expect(m6Section).toContain("Status: Frozen");
    expect(closedBetaSection).toContain("Status: Current");
    expect(changelog).toContain("## 0.4.0 - RMP Milestone M4");
    expect(changelog).toContain("Status: Frozen");
    expect(changelog).toContain("Milestone: M4");
    expect(changelog).toContain("Position System Stable");
  });

  test("test:m4 regression and CI merge gate cover Position modules", () => {
    const packageJson = read("package.json");
    const workflow = read(".github/workflows/rmp-core.yml");

    expect(packageJson).toContain("\"test:m4\"");
    expect(packageJson).toContain("npm run test:m3");
    expect(packageJson).toContain("src/core/position-knowledge-library/position-knowledge-library.test.ts");
    expect(packageJson).toContain("src/core/position-contract/PositionContract.test.ts");
    expect(packageJson).toContain("src/core/position-evaluation-engine/position-evaluation-engine.test.ts");
    expect(packageJson).toContain("tests/kernel/position.integration.test.ts");
    expect(packageJson).toContain("tests/kernel/architecture.acceptance.test.ts");

    expect(workflow).toContain("src/core/position-knowledge-library/**");
    expect(workflow).toContain("src/core/position-contract/**");
    expect(workflow).toContain("src/core/position-evaluation-engine/**");
    expect(workflow).toContain("tests/kernel/position.integration.test.ts");
    expect(workflow).toContain("M4 Freeze regression");
    expect(workflow).toContain("npm run test:m4");
  });

  test("legacy Position engines are documented and forbidden from new Kernel wiring", () => {
    const legacy = read("docs/Legacy.md");

    expect(legacy).toContain("rmp-core legacy Position Engine");
    expect(legacy).toContain("src/core/kernel/pipeline.ts inline position engine");
    expect(legacy).toContain("Status: Legacy");
    expect(legacy).toContain("Do not connect this legacy position path to the new Kernel.");
    expect(legacy).toContain("Do not delete it during the M4 freeze.");
  });
});
