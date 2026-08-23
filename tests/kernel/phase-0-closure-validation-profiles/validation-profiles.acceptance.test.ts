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
const authorizedMvpT12Tests = [
  "tests/kernel/mvp-t12-swiftui-intent-architecture.acceptance.test.ts",
  "tests/kernel/mvp-t12-swiftui-intent-contract.acceptance.test.ts",
  "tests/kernel/mvp-t12-swiftui-intent-handler.test.ts",
  "tests/kernel/mvp-t12-swiftui-intent-swift.test.ts",
  "tests/kernel/mvp-t12-swiftui-intent.integration.test.ts",
];
const authorizedMvpT13Tests = [
  "tests/kernel/mvp-t13-application-view-state-contract.acceptance.test.ts",
  "tests/kernel/mvp-t13-application-view-state-state-machine.test.ts",
  "tests/kernel/mvp-t13-application-view-state-swift.test.ts",
  "tests/kernel/mvp-t13-application-view-state.integration.test.ts",
  "tests/kernel/mvp-t13-safe-error-mapping.test.ts",
  "tests/kernel/mvp-t13-swiftui-view-state-architecture.acceptance.test.ts",
];
const authorizedMvpT14Tests = [
  "tests/kernel/mvp-t14-production-flow-contract.acceptance.test.ts",
  "tests/kernel/mvp-t14-production-flow-equivalence.acceptance.test.ts",
  "tests/kernel/mvp-t14-production-flow-reachability.acceptance.test.ts",
  "tests/kernel/mvp-t14-production-flow-source-guard.acceptance.test.ts",
  "tests/kernel/mvp-t14-production-flow-swift.test.ts",
  "tests/kernel/mvp-t14-production-flow.integration.test.ts",
];
const authorizedCanonicalClientRelayTests = [
  "tests/kernel/phase-0-closure-client-relay/client-auth-application-lifecycle.integration.test.ts",
  "tests/kernel/phase-0-closure-client-relay/client-auth-security-boundary.test.ts",
  "tests/kernel/phase-0-closure-client-relay/client-auth-session-lifecycle.test.ts",
  "tests/kernel/phase-0-closure-client-relay/client-auth-supabase-adapter.test.ts",
  "tests/kernel/phase-0-closure-client-relay/client-relay-application-entry.integration.test.ts",
  "tests/kernel/phase-0-closure-client-relay/client-relay-contract.test.ts",
  "tests/kernel/phase-0-closure-client-relay/client-relay-e2e-negative-matrix.test.ts",
  "tests/kernel/phase-0-closure-client-relay/client-relay-release-readiness.test.ts",
  "tests/kernel/phase-0-closure-client-relay/client-relay-security-boundary.test.ts",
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

type ParentTreeEntry = {
  mode: string;
  type: "blob";
  object: string;
  path: string;
};

function parseParentTree(raw: string): Map<string, ParentTreeEntry> {
  if (!raw.endsWith("\0")) throw new Error("invalid git tree record terminator");
  const entries = new Map<string, ParentTreeEntry>();
  for (const record of raw.slice(0, -1).split("\0")) {
    const match = /^([0-7]{6}) (blob) ([^\s]+)\t([\s\S]+)$/.exec(record);
    if (!match) throw new Error("invalid git tree record");
    const [, mode, type, object, path] = match;
    if (!/^[0-9a-f]{40}$/.test(object)) throw new Error("invalid git tree object");
    if (entries.has(path)) throw new Error(`duplicate git tree path: ${path}`);
    entries.set(path, { mode, type: type as "blob", object, path });
  }
  return entries;
}

function queryParentTree(query: () => string): Map<string, ParentTreeEntry> {
  return parseParentTree(query());
}

function reconcileCanonicalParentIdentity(
  canonical: string[],
  parentEntries: Map<string, ParentTreeEntry>,
  expectedAbsent: string[],
): string[] {
  if (new Set(canonical).size !== canonical.length) {
    throw new Error("duplicate canonical path");
  }
  if (new Set(expectedAbsent).size !== expectedAbsent.length) {
    throw new Error("duplicate authorized absence");
  }
  const canonicalSet = new Set(canonical);
  for (const path of expectedAbsent) {
    if (!canonicalSet.has(path)) throw new Error(`authorized absence is not canonical: ${path}`);
  }

  const actualAbsent: string[] = [];
  for (const path of canonical) {
    const entry = parentEntries.get(path);
    if (!entry) {
      actualAbsent.push(path);
      continue;
    }
    if (
      entry.path !== path ||
      entry.type !== "blob" ||
      !/^[0-7]{6}$/.test(entry.mode) ||
      !/^[0-9a-f]{40}$/.test(entry.object)
    ) {
      throw new Error(`parent tree identity drift: ${path}`);
    }
  }

  const actual = actualAbsent.sort();
  const expected = [...expectedAbsent].sort();
  if (actual.length !== expected.length || actual.some((path, index) => path !== expected[index])) {
    throw new Error(
      `canonical parent absence drift: expected ${expected.join(",")}; actual ${actual.join(",")}`,
    );
  }
  return actual;
}

describe("Canonical parent-tree batch identity", () => {
  const blobA = "a".repeat(40);
  const blobB = "b".repeat(40);
  const validTree =
    `100644 blob ${blobA}\tapp/a.test.ts\0` +
    `100755 blob ${blobB}\ttests/b.test.ts\0`;

  it("parses every path, mode and blob from one NUL-delimited tree query", () => {
    let queryCount = 0;
    const entries = queryParentTree(() => {
      queryCount += 1;
      return validTree;
    });
    expect(queryCount).toBe(1);
    expect([...entries.values()]).toEqual([
      { mode: "100644", type: "blob", object: blobA, path: "app/a.test.ts" },
      { mode: "100755", type: "blob", object: blobB, path: "tests/b.test.ts" },
    ]);
  });

  it("fails closed for malformed records, duplicate paths and invalid blob identity", () => {
    expect(() => parseParentTree("malformed\0")).toThrow("invalid git tree record");
    expect(() => parseParentTree(`${validTree}100644 blob ${blobA}\tapp/a.test.ts\0`)).toThrow(
      "duplicate git tree path",
    );
    expect(() => parseParentTree("100644 blob short\tapp/a.test.ts\0")).toThrow(
      "invalid git tree object",
    );
  });

  it("fails closed for missing, extra and drifted canonical-set identity", () => {
    const entries = parseParentTree(validTree);
    expect(
      reconcileCanonicalParentIdentity(
        ["app/a.test.ts", "tests/new.test.ts"],
        entries,
        ["tests/new.test.ts"],
      ),
    ).toEqual(["tests/new.test.ts"]);
    expect(() =>
      reconcileCanonicalParentIdentity(["app/a.test.ts", "tests/new.test.ts"], entries, []),
    ).toThrow("canonical parent absence drift");
    expect(() =>
      reconcileCanonicalParentIdentity(
        ["app/a.test.ts"],
        entries,
        ["tests/not-canonical.test.ts"],
      ),
    ).toThrow("authorized absence is not canonical");
    expect(() =>
      reconcileCanonicalParentIdentity(
        ["app/a.test.ts"],
        new Map([
          [
            "app/a.test.ts",
            { mode: "100644", type: "blob", object: blobA, path: "app/drift.test.ts" },
          ],
        ]),
        [],
      ),
    ).toThrow("parent tree identity drift");
  });

  it("propagates Git query failure instead of using stale identity", () => {
    expect(() =>
      queryParentTree(() => {
        throw new Error("git query failed");
      }),
    ).toThrow("git query failed");
  });
});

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
    expect(p0.canonicalUniverse.count).toBe(246);
    expect(p0.canonicalUniverse.sha256).toBe(
      "707a0b58e9b724eb713c6570b926695d39f48c11016c9ee9d2d3925f9228eb62",
    );
    expect(p0.testFiles).toHaveLength(246);
    const authorizedAbsentFromParent = [
      ...authorizedMvpT05Tests,
      ...authorizedMvpT06Tests,
      ...authorizedMvpT07Tests,
      ...authorizedMvpT11Tests,
      ...authorizedMvpT12Tests,
      ...authorizedMvpT13Tests,
      ...authorizedMvpT14Tests,
      ...authorizedCanonicalClientRelayTests,
    ].sort();
    const parentEntries = queryParentTree(() =>
      execFileSync("git", ["ls-tree", "-r", "-z", admittedParent], {
        cwd: root,
        encoding: "utf8",
      }),
    );
    const testsAbsentFromParent = reconcileCanonicalParentIdentity(
      p0.testFiles,
      parentEntries,
      authorizedAbsentFromParent,
    );
    expect(testsAbsentFromParent).toEqual(authorizedAbsentFromParent);
    expect(p0.vitestArgs).toEqual(["vitest", "run"]);
    expect(p0.repositoryWideAuthority).toBe(true);
  }, 120_000);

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
