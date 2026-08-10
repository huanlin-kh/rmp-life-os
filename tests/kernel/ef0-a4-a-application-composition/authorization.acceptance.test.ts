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

  it("preserves the authorized EF0-A4-A identity in the current construction record", () => {
    const registry = JSON.parse(
      read("docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
    );

    expect(registry.currentConstruction).toMatchObject({
      id: "EF0-A4-A",
      name: "Application Composition Hardening",
      phase: "Phase0",
      authorizationBaseline: requestBaseline,
      authorizationStatus: "implemented_candidate",
      authority: "Human Approved",
      scope: "Composition only",
      allowedStep: "EF0-A4-A Human Freeze Decision only",
      authorizationRecord,
    });
    expect(registry.currentConstruction.restrictions).toContain(
      "No EF0-A2 or EF0-A3 frozen path changes",
    );
    expect(registry.currentConstruction.restrictions).toContain("M7 locked");
    expect(registry.currentConstruction.restrictions).toContain(
      "No automatic successor",
    );
  });

  it("renders authorization without claiming implementation or Freeze completion", () => {
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(dashboard).toContain(
      "- Current Construction: EF0-A4-A Application Composition Hardening — IMPLEMENTED CANDIDATE",
    );
    expect(dashboard).toContain(
      "## Allowed Next Step\n\n- EF0-A4-A Human Freeze Decision only",
    );
    expect(dashboard).not.toContain("EF0-A4-A Application Composition Hardening — FROZEN");
    expect(dashboard).toContain(
      "| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |",
    );
  });
});
