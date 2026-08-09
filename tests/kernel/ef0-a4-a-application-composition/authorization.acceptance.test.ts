import { readFileSync } from "node:fs";
import { join } from "node:path";

import { describe, expect, it } from "vitest";

const root = process.cwd();
const requestBaseline = "992da1c370962486dfdf64aa583a2830443eb262";
const authorizationRecord =
  "docs/EngineeringFoundation/EF0-A4-A-Human-Authorization-Record.md";

function read(path: string): string {
  return readFileSync(join(root, path), "utf8");
}

describe("EF0-A4-A Human authorization", () => {
  it("records Composition-only approval without Freeze or successor authority", () => {
    const record = read(authorizationRecord);

    expect(record).toContain("APPROVE EF0-A4-A APPLICATION COMPOSITION HARDENING");
    expect(record).toContain(`Authorization baseline: \`${requestBaseline}\``);
    expect(record).toContain("Scope: EF0-A4-A Composition only");
    expect(record).toContain("Implementation: AUTHORIZED / NOT STARTED");
    expect(record).toContain("Freeze authority: NOT GRANTED");
    expect(record).toContain("Automatic successor: NONE");
  });

  it("activates only the exact EF0-A4-A work unit in the Foundation Registry", () => {
    const registry = JSON.parse(
      read("docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
    );

    expect(registry).toEqual({
      id: "EF0-A4-A",
      name: "Application Composition Hardening",
      phase: "Phase0",
      baseline: requestBaseline,
      authorizationStatus: "approved",
      authority: "Human Approved",
      scope: "Composition only",
      allowedStep: "Application Composition Hardening only",
      authorizationRecord,
      restrictions: [
        "New Composition files only",
        "No EF0-A2 or EF0-A3 frozen path changes",
        "No Execution Ownership Migration",
        "No Handler ownership migration",
        "No Existing Flow replacement",
        "No PlanningCoordinator construction or authority change",
        "No UI flow changes",
        "No Repository",
        "No SwiftData",
        "No AI Gateway",
        "No Memory",
        "No Personal Model",
        "No Phase 1",
        "M7 locked",
        "No automatic successor",
      ],
    });
  });

  it("renders authorization without claiming implementation or Freeze completion", () => {
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(dashboard).toContain(
      "## Engineering Foundation\n\n- EF0-A4-A Application Composition Hardening — AUTHORIZED",
    );
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- EF0-A4-A Application Composition Hardening only",
    );
    expect(dashboard).not.toContain("EF0-A4-A Application Composition Hardening — FROZEN");
    expect(dashboard).toContain(
      "| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |",
    );
  });
});
