import { readFileSync } from "node:fs";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

import { describe, expect, it } from "vitest";

import { checkMilestoneGate } from "../../../scripts/check-milestone-gate";

const root = process.cwd();
const freezeBaseline = "5c8bd2302baee01715e2b13482a04d02bec3f15e";
const implementationBaseline = "6e242502acd304dbf5002e54a68953111ff49322";
const decisionRequest =
  "docs/EngineeringFoundation/EF0-A4-B-Human-Freeze-Decision-Request.md";
const freezeRecord =
  "docs/EngineeringFoundation/EF0-A4-B-Freeze-Decision-Record.md";
const closureReport =
  "docs/EngineeringFoundation/EF0-A4-B-Final-Freeze-Closure-Report.md";
const registryPath =
  "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";

const read = (path: string) => readFileSync(join(root, path), "utf8");

const canonicalAllowedStep = () =>
  JSON.parse(read(registryPath)).governanceSynchronization.allowedStep as string;
const historicalFoundationStep = () =>
  JSON.parse(read(registryPath)).phase0Closure.allowedStep as string;

describe("EF0-A4-B Human Freeze Decision", () => {
  it("records Option A without granting activation or successor construction", () => {
    const request = read(decisionRequest);
    const decision = read(freezeRecord);
    const closure = read(closureReport);

    expect(request).toContain("OPTION A APPROVED AND CLOSED");
    expect(request).toContain(
      "FREEZE EF0-A4-B RUNTIME COORDINATION AUTHORITY FOUNDATION",
    );
    expect(request).toContain("DO NOT AUTHORIZE PRODUCTION ACTIVATION");
    expect(request).toContain("DO NOT AUTHORIZE SUCCESSOR CONSTRUCTION");
    expect(decision).toContain(`Baseline Commit SHA: \`${freezeBaseline}\``);
    expect(decision).toContain(
      "Artifact: EF0-A4-B Runtime Coordination Authority Foundation",
    );
    expect(decision).toContain("Status: FROZEN");
    expect(decision).toContain("Authority: Human Approved");
    expect(decision).toContain("Production Activation: NOT AUTHORIZED");
    expect(decision).toContain("Successor Construction: NOT AUTHORIZED");
    expect(closure).toContain("EF0-A4-B Status: PASS");
    expect(closure).toContain(
      "EF0-A4-B Runtime Coordination Authority Foundation is FROZEN",
    );
  });

  it("preserves the reviewed candidate as the frozen current foundation", () => {
    const registry = JSON.parse(read(registryPath));
    const current = registry.currentConstruction;

    expect(current).toMatchObject({
      id: "EF0-A4-B",
      implementationBaseline,
      freezeBaseline,
      authorizationStatus: "frozen",
      implementationStatus: "frozen",
      activationStatus: "not_authorized",
      freezeStatus: "frozen",
      authority: "Human Approved",
      allowedStep: "Next Foundation Authorization Request only",
      decisionRequest,
      freezeRecord,
      closureReport,
    });
    expect(current.restrictions).toContain("No production activation");
    expect(current.restrictions).toContain("No successor construction authorization");
    expect(current.restrictions).toContain("No automatic successor");
  });

  it("publishes FROZEN while keeping activation and M7 locked", () => {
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
    expect(dashboard).toContain(
      "- Current Foundation: EF0-A4-B Runtime Coordination Authority Foundation — FROZEN",
    );
    expect(dashboard).toContain("- Production Activation — NOT AUTHORIZED");
    expect(dashboard).toContain("- Human Freeze Decision — OPTION A — APPROVED");
    expect(dashboard).toContain("- Successor Construction — NOT AUTHORIZED");
    expect(dashboard).toContain(
      `- ${canonicalAllowedStep()}`,
    );
    expect(dashboard).toContain(
      "| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |",
    );
  });

  it("freezes the reviewed Runtime Coordination source except for the exact T07 audit coordinator", () => {
    const drift = spawnSync(
      "git",
      [
        "diff",
        "--name-only",
        freezeBaseline,
        "--",
        "mylifeos/mylifeos/Application/Planning/RuntimeCoordination",
      ],
      { cwd: root, encoding: "utf8" },
    );
    expect(drift.status).toBe(0);
    expect(drift.stdout.trim()).toBe(
      "mylifeos/mylifeos/Application/Planning/RuntimeCoordination/PlanningRuntimeCoordinator.swift",
    );
    expect(read("mylifeos/mylifeos/Application/Planning/RuntimeCoordination/PlanningRuntimeCoordinator.swift"))
      .toContain("GovernanceAuditRecording");
    const contract = "mylifeos/mylifeos/Application/Planning/RuntimeCoordination/PlanningRuntimeCoordinationContract.swift";
    const baselineContract = spawnSync("git", ["show", `${freezeBaseline}:${contract}`], {
      cwd: root,
      encoding: "utf8",
    });
    expect(baselineContract.status).toBe(0);
    expect(read(contract)).toBe(baselineContract.stdout);
  });
});
