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
const admittedParent = "31a4408a6827496be247f2ab579fb77f76a2361b";
const authorizedMvpT05Tests = [
  "src/core/planning-contract/planning-business-rules.test.ts",
  "src/core/planning-contract/planning-contract.test.ts",
  "src/core/planning-contract/planning-schema.test.ts",
  "src/core/planning-knowledge-library/planning-knowledge-library.test.ts",
  "src/core/planning-persistence-knowledge-library/planning-persistence-knowledge-library.test.ts",
  "src/core/planning-state-machine/planning-state-machine.test.ts",
  "src/core/planning-swiftdata-contract/planning-swiftdata-contract.test.ts",
  "src/core/planning-swiftdata-engine/planning-swiftdata-engine.test.ts",
  "src/core/planning-swiftdata-knowledge-library/planning-swiftdata-knowledge-library.test.ts",
  "tests/kernel/mvp-t05-persistence-boundary.acceptance.test.ts",
  "tests/kernel/planning-architecture.acceptance.test.ts",
  "tests/kernel/planning-contract.acceptance.test.ts",
  "tests/kernel/planning-legacy-migration.integration.test.ts",
  "tests/kernel/planning-persistence-architecture.acceptance.test.ts",
  "tests/kernel/planning-persistence-contract.acceptance.test.ts",
  "tests/kernel/planning-persistence-engine.acceptance.test.ts",
  "tests/kernel/planning-persistence-repository.integration.test.ts",
  "tests/kernel/planning-state-machine.integration.test.ts",
  "tests/kernel/planning-swiftdata-bootstrap.integration.test.ts",
  "tests/kernel/planning-swiftdata-codec.acceptance.test.ts",
  "tests/kernel/planning-swiftdata-contract.acceptance.test.ts",
  "tests/kernel/planning-swiftdata-coordinator-composition.integration.test.ts",
  "tests/kernel/planning-swiftdata-cutover-source-audit.test.ts",
  "tests/kernel/planning-swiftdata-engine.acceptance.test.ts",
  "tests/kernel/planning-swiftdata-history.integration.test.ts",
  "tests/kernel/planning-swiftdata-repository.integration.test.ts",
  "tests/kernel/planning-swiftdata-store-guard.acceptance.test.ts",
];
const authorizedMvpT06Tests = [
  "tests/kernel/mvp-t06-ai-boundary-guard.acceptance.test.ts",
  "tests/kernel/mvp-t06-application-entry.integration.test.ts",
  "tests/kernel/mvp-t06-frozen-regression.acceptance.test.ts",
  "tests/kernel/mvp-t06-legacy-inventory.acceptance.test.ts",
  "tests/kernel/mvp-t06-migration-source-guard.acceptance.test.ts",
  "tests/kernel/mvp-t06-production-target-guard.acceptance.test.ts",
  "tests/kernel/mvp-t06-store-write-guard.acceptance.test.ts",
  "tests/kernel/mvp-t06-userdefaults-key-guard.acceptance.test.ts",
];
const authorizedMvpT07Tests = [
  "tests/kernel/mvp-t07-audit-ai-boundary.integration.test.ts",
  "tests/kernel/mvp-t07-audit-append-only.acceptance.test.ts",
  "tests/kernel/mvp-t07-audit-application-entry.integration.test.ts",
  "tests/kernel/mvp-t07-audit-contract.acceptance.test.ts",
  "tests/kernel/mvp-t07-audit-frozen-regression.acceptance.test.ts",
  "tests/kernel/mvp-t07-audit-persistence.integration.test.ts",
  "tests/kernel/mvp-t07-audit-recovery-deletion.integration.test.ts",
  "tests/kernel/mvp-t07-audit-redaction.acceptance.test.ts",
  "tests/kernel/mvp-t07-audit-runtime.integration.test.ts",
];
const authorizedMvpT11Tests = [
  "tests/kernel/mvp-t11-application-composition-architecture.acceptance.test.ts",
  "tests/kernel/mvp-t11-application-composition-contract.acceptance.test.ts",
  "tests/kernel/mvp-t11-application-composition-lifecycle.integration.test.ts",
  "tests/kernel/mvp-t11-application-composition-swift.test.ts",
];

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
    expect(p0.canonicalUniverse.count).toBe(220);
    expect(p0.canonicalUniverse.sha256).toBe(
      "63716468fb3f9bebe1ad7a0a3d07603f6bba3b928ad135e4812dea9896371a68",
    );
    expect(p0.testFiles).toHaveLength(220);
    const testsAbsentFromParent = p0.testFiles.filter((file: string) => {
      try {
        execFileSync("git", ["cat-file", "-e", `${admittedParent}:${file}`], {
          cwd: root,
          stdio: "ignore",
        });
        return false;
      } catch {
        return true;
      }
    });
    expect(testsAbsentFromParent).toEqual([
      ...authorizedMvpT05Tests,
      ...authorizedMvpT06Tests,
      ...authorizedMvpT07Tests,
      ...authorizedMvpT11Tests,
    ].sort());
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
