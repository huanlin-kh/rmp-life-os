import { readFileSync } from "node:fs";
import { join } from "node:path";

import { describe, expect, it } from "vitest";

import { checkMilestoneGate } from "../../../scripts/check-milestone-gate";

const root = process.cwd();
const authorizationBaseline = "7470584b46edc2d5c0e5f07d1401935e2c5dcad8";
const authorizationRecord =
  "docs/EngineeringFoundation/EF0-A4-B-Human-Authorization-Record.md";
const implementationBaseline = "6e242502acd304dbf5002e54a68953111ff49322";
const architectureReview =
  "docs/EngineeringFoundation/EF0-A4-B-Architecture-Review.md";
const implementationReport =
  "docs/EngineeringFoundation/EF0-A4-B-Implementation-Report.md";
const evidenceRecord =
  "docs/EngineeringFoundation/EF0-A4-B-Freeze-Evidence-Report.md";
const registryPath =
  "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";

const read = (path: string) => readFileSync(join(root, path), "utf8");

const canonicalAllowedStep = () =>
  JSON.parse(read(registryPath)).governanceSynchronization.allowedStep as string;
const historicalFoundationStep = () =>
  JSON.parse(read(registryPath)).phase0Closure.allowedStep as string;

describe("EF0-A4-B Human authorization", () => {
  it("records bounded construction approval without activation or Freeze authority", () => {
    const record = read(authorizationRecord);

    expect(record).toContain(
      "APPROVE EF0-A4-B RUNTIME COORDINATION AUTHORITY FOUNDATION",
    );
    expect(record).toContain("DO NOT AUTHORIZE PRODUCTION ACTIVATION");
    expect(record).toContain(
      `Authorization baseline: \`${authorizationBaseline}\``,
    );
    expect(record).toContain(
      "Scope: Non-activating Runtime Coordination Authority Foundation only",
    );
    expect(record).toContain("Implementation: AUTHORIZED / NOT STARTED");
    expect(record).toContain("Production Activation: NOT AUTHORIZED");
    expect(record).toContain("Freeze authority: NOT GRANTED");
    expect(record).toContain("Automatic successor: NONE");
  });

  it("preserves both predecessor foundations after the authorized candidate is frozen", () => {
    const registry = JSON.parse(read(registryPath));

    expect(registry).toMatchObject({ schemaVersion: "3.0.0" });
    expect(registry.frozenPredecessor).toMatchObject({
      id: "EF0-A3",
      authorizationStatus: "frozen",
    });
    expect(registry.frozenFoundation).toMatchObject({
      id: "EF0-A4-A",
      authorizationStatus: "frozen",
      freezeStatus: "frozen",
    });
    expect(registry.currentConstruction).toMatchObject({
      id: "EF0-A4-B",
      name: "Runtime Coordination Authority Foundation",
      phase: "Phase0",
      authorizationBaseline,
      authorizationStatus: "frozen",
      implementationBaseline,
      implementationStatus: "frozen",
      activationStatus: "not_authorized",
      freezeStatus: "frozen",
      authority: "Human Approved",
      scope: "Non-activating Runtime Coordination Authority Foundation only",
      allowedStep: "Next Foundation Authorization Request only",
      authorizationRecord,
      architectureReview,
      implementationReport,
      evidenceRecord,
    });
    expect(registry.currentConstruction.restrictions).toContain(
      "No production activation",
    );
    expect(registry.currentConstruction.restrictions).toContain(
      "No automatic successor",
    );
  });

  it("publishes the later frozen state while keeping M7 and activation locked", () => {
    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: true,
    });
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(result.foundationPredecessor).toBe(
      "EF0-A3 Application Boundary — FROZEN",
    );
    expect(result.foundationFrozenFoundation).toBe(
      "EF0-A4-A Application Composition Hardening — FROZEN",
    );
    expect(result.foundationAuthorization).toBe(
      "EF0-A4-B Runtime Coordination Authority Foundation — FROZEN",
    );
    expect(result.foundationFreezeCriteria).toBe("PASS");
    expect(result.foundationHumanFreezeDecision).toBe("OPTION A — APPROVED");
    expect(result.foundationNextAction).toBe(
      historicalFoundationStep(),
    );
    expect(dashboard).toContain(
      "- Current Foundation: EF0-A4-B Runtime Coordination Authority Foundation — FROZEN",
    );
    expect(dashboard).toContain("- Production Activation — NOT AUTHORIZED");
    expect(dashboard).toContain("- Freeze Criteria — PASS");
    expect(dashboard).toContain("- Human Freeze Decision — OPTION A — APPROVED");
    expect(dashboard).toContain(
      `- ${canonicalAllowedStep()}`,
    );
    expect(dashboard).toContain("EF0-A4-B Runtime Coordination Authority Foundation — FROZEN");
    expect(dashboard).toContain(
      "| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |",
    );
  });

  it("preserves implementation and evidence after the later Human Freeze", () => {
    const review = read(architectureReview);
    const report = read(implementationReport);
    const evidence = read(evidenceRecord);

    expect(review).toContain("Architecture Review: PASS");
    expect(review).toContain("Execution Ownership: UNCHANGED");
    expect(report).toContain(`Implementation Baseline: \`${implementationBaseline}\``);
    expect(report).toContain("Implementation: FROZEN");
    expect(report).toContain("Production Activation: NOT AUTHORIZED");
    expect(evidence).toContain("Freeze Criteria: PASS");
    expect(evidence).toContain("Human Freeze Decision: OPTION A — APPROVED");
  });
});
