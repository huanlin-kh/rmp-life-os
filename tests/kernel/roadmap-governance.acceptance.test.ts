import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const requiredGateOrder = [
  "Library",
  "Contract",
  "Engine",
  "Unit Test",
  "Integration Test",
  "Architecture Review",
  "Freeze",
] as const;

const retrievalMilestones = [
  {
    milestone: "M3",
    module: "Stage",
    engine: "Stage Retrieval Engine",
  },
  {
    milestone: "M4",
    module: "Position",
    engine: "Position Evaluation Engine",
  },
  {
    milestone: "M5",
    module: "Blueprint",
    engine: "Blueprint Retrieval Engine",
  },
  {
    milestone: "M6",
    module: "Action",
    engine: "Action Retrieval Engine",
  },
] as const;

describe("RMP roadmap governance", () => {
  test("future milestones use the fixed Library-to-Freeze gate order", () => {
    const roadmap = readFileSync("docs/RMP-Roadmap.md", "utf8");

    expect(roadmap).toContain("## Fixed Milestone Gate");

    for (let index = 0; index < requiredGateOrder.length - 1; index += 1) {
      expect(roadmap.indexOf(`${index + 1}. ${requiredGateOrder[index]}`)).toBeLessThan(
        roadmap.indexOf(`${index + 2}. ${requiredGateOrder[index + 1]}`),
      );
    }
  });

  test.each(retrievalMilestones)(
    "$milestone $module roadmap lists Library, Contract, Engine, Unit Test, Integration Test, Architecture Review, Freeze",
    ({ milestone, module, engine }) => {
      const roadmap = readFileSync("docs/RMP-Roadmap.md", "utf8");
      const sectionStart = roadmap.indexOf(`## ${milestone}: ${module}`);
      const nextSectionStart = roadmap.indexOf("\n## ", sectionStart + 1);
      const section = roadmap.slice(sectionStart, nextSectionStart === -1 ? undefined : nextSectionStart);

      expect(sectionStart, `${milestone} ${module} section must exist`).toBeGreaterThanOrEqual(0);
      expect(section).toContain(`${module} Library`);
      expect(section).toContain(`${module} Contract`);
      expect(section).toContain(engine);
      expect(section).toContain(`${module} Unit Test`);
      expect(section).toContain(`${module} Integration Test`);
      expect(section).toContain("Architecture Review");
      expect(section).toContain("Freeze");

      expect(section).not.toContain(`${module} Engine`);
    },
  );
});
