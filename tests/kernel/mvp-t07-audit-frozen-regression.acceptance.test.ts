import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T07 Frozen regression", () => {
  test("limits construction to Exact 57 and preserves the governed entry", () => {
    const manifest = readFileSync("docs/EngineeringFoundation/MVP-T07-Exact-Manifest.md", "utf8");
    const paths = [...manifest.matchAll(/`((?:src|mylifeos|tests|docs|scripts)\/[^`]+)`/g)].map((match) => match[1]);
    expect(new Set(paths).size).toBe(57);
    const tracked = execFileSync("git", ["diff", "--name-only", "HEAD"], { encoding: "utf8" })
      .trim().split(/\n/).filter(Boolean);
    const untracked = execFileSync("git", ["ls-files", "--others", "--exclude-standard"], { encoding: "utf8" })
      .trim().split(/\n/).filter(Boolean);
    const changed = [...tracked, ...untracked];
    expect(changed.every((path) => new Set(paths).has(path))).toBe(true);
    const dashboard = readFileSync("docs/MilestoneDashboard.md", "utf8");
    expect(dashboard).toContain("MVP-T07 Gate 4 Governance Runtime Audit Trail only");
    expect(dashboard).toContain("M7: LOCKED");
  });

  test("keeps Legacy writes policy-owned and exposes one fail-closed audited adapter", () => {
    const legacy = readFileSync("mylifeos/mylifeos/Application/Legacy/LegacyRuntimeBoundary.swift", "utf8");
    expect(legacy).toContain("sendGoverned");
    expect(legacy).toContain("GovernanceAuditRecording");
    expect(legacy).toContain(".commandRejected");
    expect(legacy).toContain(".commandAccepted");
    expect(legacy).not.toContain("try? await governanceAudit.record");
  });
});
