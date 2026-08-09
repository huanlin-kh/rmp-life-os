import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

import { describe, expect, it } from "vitest";

const repoRoot = resolve(import.meta.dirname, "../../..");
const compositionRoot = join(
  repoRoot,
  "mylifeos/mylifeos/Application/Planning/Composition",
);

describe("EF0-A4-A Swift composition seam", () => {
  it("creates each dependency exactly once and preserves its identity", () => {
    const buildDirectory = mkdtempSync(join(tmpdir(), "ef0-a4-a-composition-"));
    const binary = join(buildDirectory, "swift-composition");

    try {
      execFileSync(
        "/usr/bin/xcrun",
        [
          "swiftc",
          join(import.meta.dirname, "swift-composition-main.swift"),
          join(compositionRoot, "PlanningCompositionDependencies.swift"),
          join(compositionRoot, "PlanningCompositionContext.swift"),
          join(compositionRoot, "PlanningApplicationAssembly.swift"),
          "-o",
          binary,
        ],
        { cwd: repoRoot, encoding: "utf8" },
      );

      expect(execFileSync(binary, { cwd: repoRoot, encoding: "utf8" }).trim()).toBe(
        "EF0-A4-A_SWIFT_COMPOSITION_PASS",
      );
    } finally {
      rmSync(buildDirectory, { recursive: true, force: true });
    }
  }, 15_000);
});
