import { readFileSync } from "node:fs";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

import { describe, expect, it } from "vitest";

import { checkMilestoneGate } from "../../../scripts/check-milestone-gate";

const root = process.cwd();
const freezeBaseline = "2d6e70e1495b11c37d519828fa05ebab91df7fe4";
const implementationBaseline = "e7aa93998de76c7391b31c7185ae04be3d8726d5";
const freezeRecord =
  "docs/EngineeringFoundation/EF0-A4-A-Freeze-Decision-Record.md";
const closureReport =
  "docs/EngineeringFoundation/EF0-A4-A-Final-Freeze-Closure-Report.md";
const registryPath =
  "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";

const read = (path: string) => readFileSync(join(root, path), "utf8");

const canonicalAllowedStep = () =>
  JSON.parse(read(registryPath)).governanceSynchronization.allowedStep as string;
const historicalFoundationStep = () =>
  JSON.parse(read(registryPath)).phase0Closure.allowedStep as string;

describe("EF0-A4-A Human Freeze Decision", () => {
  it("records the exact Human-approved Freeze without successor authorization", () => {
    const decision = read(freezeRecord);
    const closure = read(closureReport);

    expect(decision).toContain(`Baseline Commit SHA: \`${freezeBaseline}\``);
    expect(decision).toContain("Artifact: EF0-A4-A Application Composition Hardening");
    expect(decision).toContain("Status: FROZEN");
    expect(decision).toContain("Authority: Human Approved");
    expect(decision).toContain("EF0-A4-B: NOT AUTHORIZED");
    expect(closure).toContain("EF0-A4-A Status: PASS");
    expect(closure).toContain("EF0-A4-A Application Composition Hardening is FROZEN");
    expect(closure).toContain("EF0-A4-B Authorization Request only");
  });

  it("preserves EF0-A4-A as the frozen foundation", () => {
    const registry = JSON.parse(read(registryPath));

    expect(registry.frozenPredecessor).toMatchObject({
      id: "EF0-A3",
      authorizationStatus: "frozen",
    });
    expect(registry.frozenFoundation).toMatchObject({
      id: "EF0-A4-A",
      implementationBaseline,
      freezeBaseline,
      authorizationStatus: "frozen",
      freezeStatus: "frozen",
      authority: "Human Approved",
      allowedStep: "EF0-A4-B Authorization Request only",
      freezeRecord,
      closureReport,
    });
    expect(registry.frozenFoundation.restrictions).toContain(
      "EF0-A4-B implementation not authorized",
    );
    expect(registry.frozenFoundation.restrictions).toContain(
      "No automatic successor",
    );
  });

  it("renders the frozen state beneath the separately authorized successor", () => {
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
      "- Frozen Foundation: EF0-A4-A Application Composition Hardening — FROZEN",
    );
    expect(dashboard).toContain("Human Freeze Decision — OPTION A — APPROVED");
    expect(dashboard).toContain("- Production Activation — NOT AUTHORIZED");
    expect(dashboard).toContain(`## Allowed Next Step\n\n- ${canonicalAllowedStep()}`);
  });

  it("keeps the frozen Composition implementation byte-governed", () => {
    const drift = spawnSync(
      "git",
      [
        "diff",
        "--quiet",
        implementationBaseline,
        "--",
        "mylifeos/mylifeos/Application/Planning/Composition",
      ],
      { cwd: root },
    );

    expect(drift.status).toBe(0);
  });
});
