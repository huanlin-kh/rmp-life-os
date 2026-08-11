import { execFileSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

const root = process.cwd();
const registryPath = join(
  root,
  "docs/EngineeringFoundation/FoundationValidationProfileRegistry.json",
);
const runnerPath = join(root, "scripts/run-validation-profile.ts");

function read(path: string): string {
  return readFileSync(path, "utf8");
}

function plan(profile: "p0" | "p1" | "p2" | "p3") {
  return JSON.parse(
    execFileSync(
      "npx",
      ["tsx", "scripts/run-validation-profile.ts", profile, "--plan"],
      { cwd: root, encoding: "utf8" },
    ),
  );
}

describe("Gate 1 Frozen Foundation validation profiles", () => {
  it("publishes additive P0-P3 infrastructure without replacing npm test", () => {
    expect(existsSync(registryPath)).toBe(true);
    expect(existsSync(runnerPath)).toBe(true);

    const scripts = JSON.parse(read(join(root, "package.json"))).scripts;
    expect(scripts.test).toBe("vitest run");
    expect(scripts["validate:p0"]).toBe(
      "tsx scripts/run-validation-profile.ts p0",
    );
    expect(scripts["validate:p1"]).toBe(
      "tsx scripts/run-validation-profile.ts p1",
    );
    expect(scripts["validate:p2"]).toBe(
      "tsx scripts/run-validation-profile.ts p2",
    );
    expect(scripts["validate:p3"]).toBe(
      "tsx scripts/run-validation-profile.ts p3",
    );
  });

  it("keeps P0 equal to the canonical unfiltered test universe", () => {
    if (!existsSync(registryPath) || !existsSync(runnerPath)) return;

    const p0 = plan("p0");
    expect(p0.profile).toBe("p0");
    expect(p0.canonicalUniverse.count).toBe(170);
    expect(p0.canonicalUniverse.sha256).toBe(
      "20a78e8cd0925246b375bc0ef6e615a3c8f96c6bbe16ff26bd23e39362f34085",
    );
    expect(p0.testFiles).toHaveLength(170);
    expect(p0.vitestArgs).toEqual(["vitest", "run"]);
    expect(p0.repositoryWideAuthority).toBe(true);
  });

  it(
    "moves F01 and F02 to a whole P3 file while keeping F03 in P1",
    () => {
      if (!existsSync(registryPath) || !existsSync(runnerPath)) return;

      const p0 = plan("p0");
      const p1 = plan("p1");
      const p2 = plan("p2");
      const p3 = plan("p3");
      const foundation =
        "tests/kernel/product-architecture-v2-authority-hygiene.acceptance.test.ts";
      const crossTrack =
        "tests/kernel/product-architecture-v2-cross-track-governance.acceptance.test.ts";
      const canonical = new Set<string>(p0.testFiles);

      expect(p1.testFiles).toContain(foundation);
      expect(p1.testFiles).not.toContain(crossTrack);
      expect(p3.testFiles).not.toContain(foundation);
      expect(p3.testFiles).toContain(crossTrack);
      expect(p2.testFiles).toHaveLength(13);

      const foundationSource = read(join(root, foundation));
      const crossTrackSource = read(join(root, crossTrack));
      expect(foundationSource).toContain(
        'test("records a user-confirmed and reversible baseline correction"',
      );
      expect(foundationSource).not.toContain(
        'test("keeps paradigm rationale outside normative product authority"',
      );
      expect(foundationSource).not.toContain(
        'test("separates architecture definition from implementation evidence"',
      );
      expect(crossTrackSource).toContain(
        'test("keeps paradigm rationale outside normative product authority"',
      );
      expect(crossTrackSource).toContain(
        'test("separates architecture definition from implementation evidence"',
      );
      for (const profile of [p1, p2, p3]) {
        expect(profile.testFiles.length).toBeGreaterThan(0);
        expect(
          profile.testFiles.every((file: string) => canonical.has(file)),
        ).toBe(true);
        expect(profile.vitestArgs).toEqual([
          "vitest",
          "run",
          ...profile.testFiles,
        ]);
      }
    },
    30_000,
  );

  it("fails closed for new files and contains no assertion-level filtering", () => {
    if (!existsSync(registryPath) || !existsSync(runnerPath)) return;

    const registry = JSON.parse(read(registryPath));
    const runner = read(runnerPath);
    expect(registry.schemaVersion).toBe("1.1.0");
    expect(registry.unclassifiedFilePolicy).toBe(
      "UNRESOLVED_FOUNDATION_BLOCKING",
    );
    expect(registry.profiles.p0.mode).toBe("canonical_unfiltered");
    expect(registry.profiles.p1.excludeFiles).toEqual([
      "tests/kernel/product-architecture-v2-cross-track-governance.acceptance.test.ts",
    ]);
    expect(runner).not.toMatch(
      /testNamePattern|test-name-pattern|--grep|\.skip\(|\.only\(/,
    );
  });
});
