import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string) {
  return readFileSync(path, "utf8");
}

function section(source: string, startHeading: string) {
  const start = source.indexOf(startHeading);
  expect(start).toBeGreaterThanOrEqual(0);

  const next = source.indexOf("\n## ", start + 1);
  return source.slice(start, next === -1 ? undefined : next);
}

describe("M6 Execution / Action System Freeze", () => {
  test("M6 milestone record freezes Execution / Action System and opens Closed Beta Preparation", () => {
    const milestone = read("docs/Milestones/M6.md");

    expect(milestone).toContain("Milestone: M6");
    expect(milestone).toContain("Name: Execution / Action System");
    expect(milestone).toContain("Status: Frozen");
    expect(milestone).toContain("Action Knowledge Library");
    expect(milestone).toContain("Action Contract");
    expect(milestone).toContain("Action Retrieval Engine");
    expect(milestone).toContain("Action Loop");
    expect(milestone).toContain("Action Unit Test");
    expect(milestone).toContain("Action Integration Test");
    expect(milestone).toContain("Execution Architecture Review");
    expect(milestone).toContain("Kernel PASS");
    expect(milestone).toContain("M1 PASS");
    expect(milestone).toContain("M2 PASS");
    expect(milestone).toContain("M3 PASS");
    expect(milestone).toContain("M4 PASS");
    expect(milestone).toContain("M5 PASS");
    expect(milestone).toContain("M6 PASS");
    expect(milestone).toContain("Architecture Review: PASS");
    expect(milestone).toContain("Allowed Next Module: Closed Beta Preparation");
  });

  test("Freeze Policy forbids free Action changes and requires test:m6 before merge", () => {
    const policy = read("docs/FreezePolicy.md");

    expect(policy).toContain("## M6 Frozen");
    expect(policy).toContain("M6 Status: Frozen");
    expect(policy).toContain("RMP Milestone M6 Execution / Action System is frozen.");
    expect(policy).toContain("Action Knowledge Library");
    expect(policy).toContain("Action Contract");
    expect(policy).toContain("Action Retrieval Engine");
    expect(policy).toContain("Action Loop");
    expect(policy).toContain("Kernel Test fails.");
    expect(policy).toContain("Architecture Review fails.");
    expect(policy).toContain("Regression Test fails.");
    expect(policy).toContain("A P0 bug is found.");
    expect(policy).toContain("npm run test:m6");
  });

  test("Roadmap and changelog advance from Action Freeze to Closed Beta Preparation", () => {
    const roadmap = read("docs/RMP-Roadmap.md");
    const changelog = read("docs/CHANGELOG.md");
    const m6Section = section(roadmap, "## M6: Action");
    const closedBetaSection = section(roadmap, "## Closed Beta Preparation");

    expect(m6Section).toContain("Phase: 5");
    expect(m6Section).toContain("Status: Frozen");
    expect(m6Section).toContain("Action Retrieval Engine reads Action Library only.");
    expect(m6Section).toContain("Freeze requirement:");
    expect(m6Section).toContain("npm run test:m6");
    expect(closedBetaSection).toContain("Status: Current");
    expect(changelog).toContain("## 0.6.0 - RMP Milestone M6");
    expect(changelog).toContain("Version: 0.6.0");
    expect(changelog).toContain("Milestone: M6");
    expect(changelog).toContain("Status: Frozen");
    expect(changelog).toContain("Description: Execution / Action System Stable");
  });

  test("test:m6 regression and CI merge gate cover Action / Execution modules", () => {
    const packageJson = read("package.json");
    const workflow = read(".github/workflows/rmp-core.yml");

    expect(packageJson).toContain("\"test:m6\"");
    expect(packageJson).toContain("npm run test:m5");
    expect(packageJson).toContain("src/core/action-knowledge-library/action-knowledge-library.test.ts");
    expect(packageJson).toContain("src/core/action-contract/action-contract.test.ts");
    expect(packageJson).toContain("src/core/action-retrieval-engine/action-retrieval-engine.test.ts");
    expect(packageJson).toContain("src/core/action-loop/action-loop.test.ts");
    expect(packageJson).toContain("tests/kernel/action.integration.test.ts");
    expect(packageJson).toContain("tests/kernel/architecture.acceptance.test.ts");
    expect(packageJson).toContain("tests/kernel/m6-freeze.acceptance.test.ts");

    expect(workflow).toContain("src/core/action-knowledge-library/**");
    expect(workflow).toContain("src/core/action-contract/**");
    expect(workflow).toContain("src/core/action-retrieval-engine/**");
    expect(workflow).toContain("src/core/action-loop/**");
    expect(workflow).toContain("tests/kernel/action.integration.test.ts");
    expect(workflow).toContain("M6 Freeze regression");
    expect(workflow).toContain("npm run test:m6");
  });
});
