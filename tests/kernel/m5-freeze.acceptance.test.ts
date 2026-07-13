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

describe("M5 Blueprint System Freeze", () => {
  test("M5 milestone record freezes Blueprint System and opens Action Knowledge Library", () => {
    const milestone = read("docs/Milestones/M5.md");

    expect(milestone).toContain("Milestone: M5");
    expect(milestone).toContain("Name: Blueprint System");
    expect(milestone).toContain("Status: Frozen");
    expect(milestone).toContain("Blueprint Knowledge Library");
    expect(milestone).toContain("Blueprint Contract");
    expect(milestone).toContain("Blueprint Retrieval Engine");
    expect(milestone).toContain("Blueprint Unit Test");
    expect(milestone).toContain("Blueprint Integration Test");
    expect(milestone).toContain("Architecture Review: PASS");
    expect(milestone).toContain("Kernel: PASS");
    expect(milestone).toContain("M1: PASS");
    expect(milestone).toContain("M2: PASS");
    expect(milestone).toContain("M3: PASS");
    expect(milestone).toContain("M4: PASS");
    expect(milestone).toContain("Allowed Next Module: Action Knowledge Library");
  });

  test("Freeze Policy forbids free Blueprint changes and requires test:m5 before merge", () => {
    const policy = read("docs/FreezePolicy.md");

    expect(policy).toContain("## M5 Frozen");
    expect(policy).toContain("RMP Milestone M5 Blueprint System is frozen.");
    expect(policy).toContain("Blueprint Knowledge Library");
    expect(policy).toContain("Blueprint Contract");
    expect(policy).toContain("Blueprint Retrieval Engine");
    expect(policy).toContain("Kernel Test fails.");
    expect(policy).toContain("Architecture Review fails.");
    expect(policy).toContain("Regression Test fails.");
    expect(policy).toContain("A P0 bug is found.");
    expect(policy).toContain("npm run test:m5");
  });

  test("Roadmap and changelog keep Blueprint frozen after Action Freeze", () => {
    const roadmap = read("docs/RMP-Roadmap.md");
    const changelog = read("docs/CHANGELOG.md");
    const m5Section = section(roadmap, "## M5: Blueprint");
    const m6Section = section(roadmap, "## M6: Action");
    const closedBetaSection = section(roadmap, "## Closed Beta Preparation");

    expect(m5Section).toContain("Phase: 4");
    expect(m5Section).toContain("Status: Frozen");
    expect(m5Section).toContain("Blueprint Retrieval Engine must not save state");
    expect(m5Section).toContain("Freeze requirement:");
    expect(m5Section).toContain("npm run test:m5");
    expect(m6Section).toContain("Phase: 5");
    expect(m6Section).toContain("Status: Frozen");
    expect(closedBetaSection).toContain("Status: Current");
    expect(changelog).toContain("## 0.5.0 - RMP Milestone M5");
    expect(changelog).toContain("Status: Frozen");
    expect(changelog).toContain("Milestone: M5");
    expect(changelog).toContain("Blueprint System Stable");
  });

  test("test:m5 regression and CI merge gate cover Blueprint modules", () => {
    const packageJson = read("package.json");
    const workflow = read(".github/workflows/rmp-core.yml");

    expect(packageJson).toContain("\"test:m5\"");
    expect(packageJson).toContain("npm run test:m4");
    expect(packageJson).toContain("src/core/blueprint-knowledge-library/blueprint-knowledge-library.test.ts");
    expect(packageJson).toContain("src/core/blueprint-contract/blueprint-contract.test.ts");
    expect(packageJson).toContain("src/core/blueprint-retrieval-engine/blueprint-retrieval-engine.test.ts");
    expect(packageJson).toContain("tests/kernel/blueprint.integration.test.ts");
    expect(packageJson).toContain("tests/kernel/architecture.acceptance.test.ts");
    expect(packageJson).toContain("tests/kernel/m5-freeze.acceptance.test.ts");

    expect(workflow).toContain("src/core/blueprint-knowledge-library/**");
    expect(workflow).toContain("src/core/blueprint-contract/**");
    expect(workflow).toContain("src/core/blueprint-retrieval-engine/**");
    expect(workflow).toContain("tests/kernel/blueprint.integration.test.ts");
    expect(workflow).toContain("M5 Freeze regression");
    expect(workflow).toContain("npm run test:m5");
  });

  test("legacy Blueprint engines are documented and forbidden from new Kernel wiring", () => {
    const legacy = read("docs/Legacy.md");

    expect(legacy).toContain("rmp-core legacy Blueprint Engine");
    expect(legacy).toContain("src/core/kernel/pipeline.ts inline blueprint engine");
    expect(legacy).toContain("Status: Legacy");
    expect(legacy).toContain("Do not connect this legacy blueprint path to the new Kernel.");
    expect(legacy).toContain("Do not delete it during the M5 freeze.");
  });

  test("Architecture Audit keeps Blueprint Retrieval stateless and isolated from Action", () => {
    const engine = read("src/core/blueprint-retrieval-engine/blueprint-retrieval-engine.ts");
    const integration = read("tests/kernel/blueprint.integration.test.ts");

    expect(engine).toContain("BLUEPRINT_KNOWLEDGE_LIBRARY");
    expect(engine).not.toMatch(/currentStep|applyEnginePatch|transitionStep|runAction|currentAction/);
    expect(integration).toContain("validateBlueprintPatch");
    expect(integration).toContain("expectStateChangeSafety");
  });

  test("Freeze Template records the reusable milestone pattern", () => {
    const template = read("docs/FreezeTemplate.md");

    expect(template).toContain("Library");
    expect(template).toContain("Contract");
    expect(template).toContain("Engine");
    expect(template).toContain("Unit Test");
    expect(template).toContain("Integration Test");
    expect(template).toContain("Architecture Review");
    expect(template).toContain("Freeze");
  });
});
