import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

import { describe, expect, it } from "vitest";

const repoRoot = resolve(import.meta.dirname, "../../..");
const swiftRoot = join(repoRoot, "mylifeos/mylifeos/Application/Planning");
const applicationRoot = join(repoRoot, "mylifeos/mylifeos/Application");
const modelsRoot = join(repoRoot, "mylifeos/mylifeos/Models");

describe("EF0-A3 Swift application boundary", () => {
  it("mirrors entry decisions and owns the in-flight request lifecycle", () => {
    const buildDirectory = mkdtempSync(join(tmpdir(), "ef0-a3-swift-boundary-"));
    const binary = join(buildDirectory, "swift-boundary");

    try {
      execFileSync(
        "/usr/bin/xcrun",
        [
          "swiftc",
          join(applicationRoot, "Governance/GovernanceAuditContract.swift"),
          join(applicationRoot, "Governance/GovernanceAuditRuntime.swift"),
          join(applicationRoot, "Governance/GovernanceAuditComposition.swift"),
          join(modelsRoot, "GovernanceAudit/GovernanceAuditLocalStore.swift"),
          join(swiftRoot, "PlanningApplicationContract.swift"),
          join(swiftRoot, "PlanningEntryAuthorizationResult.swift"),
          join(swiftRoot, "PlanningEntryHandler.swift"),
          join(swiftRoot, "PlanningApplicationSession.swift"),
          join(import.meta.dirname, "swift-boundary-main.swift"),
          "-o",
          binary,
        ],
        { cwd: repoRoot, encoding: "utf8" },
      );

      const output = JSON.parse(execFileSync(binary, { cwd: repoRoot, encoding: "utf8" }));
      expect(output).toEqual({
        directResults: [
          {
            boundaryVersion: "1.0.0",
            status: "authorized",
            requestId: "start-1",
            intentKind: "startPlanning",
            reason: "start_planning_entry_authorized",
          },
          {
            boundaryVersion: "1.0.0",
            status: "unavailable",
            requestId: "submit-1",
            intentKind: "submitGoal",
            reason: "planning_unavailable",
          },
          {
            boundaryVersion: "1.0.0",
            status: "unavailable",
            requestId: "resume-1",
            intentKind: "resumePlanning",
            reason: "planning_unavailable",
          },
        ],
        sessionResults: [
          {
            boundaryVersion: "1.0.0",
            status: "rejected",
            requestId: "start-1",
            reason: "duplicate_request",
          },
          {
            boundaryVersion: "1.0.0",
            status: "authorized",
            requestId: "start-1",
            intentKind: "startPlanning",
            reason: "start_planning_entry_authorized",
          },
          {
            boundaryVersion: "1.0.0",
            status: "authorized",
            requestId: "start-1",
            intentKind: "startPlanning",
            reason: "start_planning_entry_authorized",
          },
        ],
        handlerCalls: 2,
      });
    } finally {
      rmSync(buildDirectory, { recursive: true, force: true });
    }
  }, 15_000);
});
