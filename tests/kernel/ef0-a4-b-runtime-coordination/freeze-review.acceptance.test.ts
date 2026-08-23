import { readFileSync } from "node:fs";
import { join } from "node:path";

import { describe, expect, it } from "vitest";

import { checkMilestoneGate } from "../../../scripts/check-milestone-gate";

const root = process.cwd();
const reviewBaseline = "b8aab25a19ea2bf319b78a4c99c42a3e8c6d06bc";
const implementationBaseline = "6e242502acd304dbf5002e54a68953111ff49322";
const reviewRecord =
  "docs/EngineeringFoundation/EF0-A4-B-Freeze-Review-Record.md";
const registryPath =
  "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";

const read = (path: string) => readFileSync(join(root, path), "utf8");

const canonicalAllowedStep = () =>
  JSON.parse(read(registryPath)).governanceSynchronization.allowedStep as string;
const historicalFoundationStep = () =>
  JSON.parse(read(registryPath)).phase0Closure.allowedStep as string;

describe("EF0-A4-B Freeze Review", () => {
  it("records a PASS review without granting Freeze or activation", () => {
    const record = read(reviewRecord);

    expect(record).toContain(`Review Baseline: \`${reviewBaseline}\``);
    expect(record).toContain(
      `Implementation Baseline: \`${implementationBaseline}\``,
    );
    expect(record).toContain("Freeze Review Result: PASS");
    expect(record).toContain("Freeze Authority: NOT GRANTED");
    expect(record).toContain("Production Activation: NOT AUTHORIZED");
    expect(record).toContain("Human Freeze Decision: PENDING");
    expect(record).toContain("EF0-A4-B Human Freeze Decision only");
  });

  it("preserves the passed review evidence after the Human Freeze", () => {
    const registry = JSON.parse(read(registryPath));
    const current = registry.currentConstruction;

    expect(current).toMatchObject({
      id: "EF0-A4-B",
      implementationBaseline,
      authorizationStatus: "frozen",
      implementationStatus: "frozen",
      activationStatus: "not_authorized",
      freezeStatus: "frozen",
      allowedStep: "Next Foundation Authorization Request only",
      freezeReviewRecord: reviewRecord,
    });
    expect(current).toHaveProperty("freezeBaseline");
    expect(current).toHaveProperty("freezeRecord");
    expect(current.restrictions).toContain("No production activation");
    expect(current.restrictions).toContain("No automatic successor");
  });

  it("publishes PASS and the later approved Human Freeze Decision", () => {
    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: true,
    });
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(result.foundationAuthorization).toBe(
      "EF0-A4-B Runtime Coordination Authority Foundation — FROZEN",
    );
    expect(result.foundationFreezeCriteria).toBe("PASS");
    expect(result.foundationHumanFreezeDecision).toBe("OPTION A — APPROVED");
    expect(result.foundationNextAction).toBe(
      historicalFoundationStep(),
    );
    expect(dashboard).toContain("- Freeze Criteria — PASS");
    expect(dashboard).toContain("- Human Freeze Decision — OPTION A — APPROVED");
    expect(dashboard).toContain("- Production Activation — NOT AUTHORIZED");
    expect(dashboard).toContain(
      `- ${canonicalAllowedStep()}`,
    );
    expect(dashboard).toContain(
      "EF0-A4-B Runtime Coordination Authority Foundation — FROZEN",
    );
    expect(dashboard).toContain(
      "| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |",
    );
  });
});
