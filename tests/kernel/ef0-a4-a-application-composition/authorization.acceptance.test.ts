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

function canonicalAllowedStep(): string {
  return JSON.parse(
    read("docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
  ).governanceSynchronization.allowedStep;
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

  it("preserves the authorized EF0-A4-A identity after Human Freeze", () => {
    const registry = JSON.parse(
      read("docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
    );

    expect(registry.frozenFoundation).toMatchObject({
      id: "EF0-A4-A",
      name: "Application Composition Hardening",
      phase: "Phase0",
      authorizationBaseline: requestBaseline,
      authorizationStatus: "frozen",
      authority: "Human Approved",
      scope: "Composition only",
      allowedStep: "EF0-A4-B Authorization Request only",
      authorizationRecord,
    });
    expect(registry.frozenFoundation.restrictions).toContain(
      "No EF0-A2 or EF0-A3 frozen path changes",
    );
    expect(registry.frozenFoundation.restrictions).toContain("M7 locked");
    expect(registry.frozenFoundation.restrictions).toContain(
      "No automatic successor",
    );
  });

  it("renders the later authorization without granting production activation", () => {
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(dashboard).toContain(
      "- Frozen Foundation: EF0-A4-A Application Composition Hardening — FROZEN",
    );
    expect(dashboard).toContain(
      `## Allowed Next Step\n\n- ${canonicalAllowedStep()}`,
    );
    expect(dashboard).toContain("- Production Activation — NOT AUTHORIZED");
    expect(dashboard).toContain(
      "| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |",
    );
  });
});
