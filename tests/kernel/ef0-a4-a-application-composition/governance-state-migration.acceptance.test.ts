import { readFileSync } from "node:fs";
import { join } from "node:path";

import { describe, expect, it } from "vitest";

import { checkMilestoneGate } from "../../../scripts/check-milestone-gate";

const root = process.cwd();
const registryPath =
  "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";
const authorizationRecordPath =
  "docs/EngineeringFoundation/EF0-A4-A-Governance-State-Migration-Human-Authorization-Record.md";

const read = (path: string) => readFileSync(join(root, path), "utf8");

const canonicalAllowedStep = () =>
  JSON.parse(read(registryPath)).governanceSynchronization.allowedStep as string;
const historicalFoundationStep = () =>
  JSON.parse(read(registryPath)).phase0Closure.allowedStep as string;

describe("EF0-A4-A governance state migration", () => {
  it("records Human approval for governance migration only", () => {
    const record = read(authorizationRecordPath);

    expect(record).toContain("APPROVE EF0-A4-A GOVERNANCE STATE MIGRATION");
    expect(record).toContain(
      "Authorization baseline: `1ee8444654b28bd996c2eb13a38170195dfa440e`",
    );
    expect(record).toContain("Composition modification: FORBIDDEN");
    expect(record).toContain("EF0-A4-B: NOT AUTHORIZED");
    expect(record).toContain("Freeze authority: NOT GRANTED");
  });

  it("preserves the migrated frozen layers after the later authorization", () => {
    const registry = JSON.parse(read(registryPath));

    expect(registry.schemaVersion).toBe("3.0.0");
    expect(registry.frozenPredecessor).toMatchObject({
      id: "EF0-A3",
      baseline: "1bb40f4f186337c8bac8f2f71a807145743e8c95",
      authorizationStatus: "frozen",
      authority: "Human Approved",
      freezeRecord: "docs/EngineeringFoundation/EF0-A3-Freeze-Decision-Record.md",
    });
    expect(registry.frozenFoundation).toMatchObject({
      id: "EF0-A4-A",
      authorizationStatus: "frozen",
      authorizationBaseline: "992da1c370962486dfdf64aa583a2830443eb262",
      implementationBaseline: "e7aa93998de76c7391b31c7185ae04be3d8726d5",
      authority: "Human Approved",
      freezeStatus: "frozen",
      allowedStep: "EF0-A4-B Authorization Request only",
      migrationAuthorizationRecord: authorizationRecordPath,
    });
    expect(registry.frozenFoundation.restrictions).toContain("M7 locked");
    expect(registry.frozenFoundation.restrictions).toContain(
      "No automatic successor",
    );
    expect(registry.currentConstruction).toMatchObject({
      id: "EF0-A4-B",
      authorizationStatus: "frozen",
      activationStatus: "not_authorized",
    });
  });

  it("renders the frozen identity beneath the authorized construction", () => {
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
    expect(result.foundationNextAction).toBe(
      historicalFoundationStep(),
    );
    expect(dashboard).toContain(
      "- Frozen Predecessor: EF0-A3 Application Boundary — FROZEN",
    );
    expect(dashboard).toContain(
      "- Frozen Foundation: EF0-A4-A Application Composition Hardening — FROZEN",
    );
    expect(dashboard).toContain("- Human Freeze Decision — OPTION A — APPROVED");
    expect(dashboard).toContain(
      `- ${canonicalAllowedStep()}`,
    );
    expect(dashboard).toContain("- Production Activation — NOT AUTHORIZED");
  });
});
