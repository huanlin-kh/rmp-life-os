import { execFileSync, spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdtempSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

type ProfileId = "p0" | "p1" | "p2" | "p3";

type ProfileDefinition = {
  name: string;
  mode: "canonical_unfiltered" | "whole_file_selector";
  repositoryWideAuthority?: boolean;
  prefixes?: string[];
  files?: string[];
  excludeFiles?: string[];
  requiredChecks?: string[];
  statusNamespace: string;
};

type Registry = {
  schemaVersion: string;
  canonicalTestUniverse: {
    command: string;
    count: number;
    sha256: string;
  };
  unclassifiedFilePolicy: string;
  profiles: Record<ProfileId, ProfileDefinition>;
};

const root = process.cwd();
const registry = JSON.parse(
  readFileSync(
    join(
      root,
      "docs/EngineeringFoundation/FoundationValidationProfileRegistry.json",
    ),
    "utf8",
  ),
) as Registry;

function canonicalFiles(): string[] {
  return execFileSync("npx", ["vitest", "list", "--filesOnly"], {
    cwd: root,
    encoding: "utf8",
  })
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean)
    .sort();
}

function universeSha(files: string[]): string {
  return createHash("sha256").update(`${files.join("\n")}\n`).digest("hex");
}

function selectedFiles(
  definition: ProfileDefinition,
  canonical: string[],
): string[] {
  if (definition.mode === "canonical_unfiltered") return canonical;

  const explicit = new Set(definition.files ?? []);
  const excluded = new Set(definition.excludeFiles ?? []);
  const prefixes = definition.prefixes ?? [];
  const selected = canonical.filter(
    (file) =>
      !excluded.has(file) &&
      (explicit.has(file) || prefixes.some((prefix) => file.startsWith(prefix))),
  );
  const missing = [...explicit].filter((file) => !canonical.includes(file));
  const missingExclusions = [...excluded].filter(
    (file) => !canonical.includes(file),
  );
  if (missing.length > 0 || missingExclusions.length > 0) {
    throw new Error(
      `profile references non-canonical files: ${[
        ...missing,
        ...missingExclusions,
      ].join(", ")}`,
    );
  }
  return selected;
}

function buildPlan(profile: ProfileId) {
  const canonical = canonicalFiles();
  const sha256 = universeSha(canonical);
  if (
    canonical.length !== registry.canonicalTestUniverse.count ||
    sha256 !== registry.canonicalTestUniverse.sha256
  ) {
    throw new Error(
      `${registry.unclassifiedFilePolicy}: canonical universe changed (${canonical.length}, ${sha256})`,
    );
  }

  const definition = registry.profiles[profile];
  const testFiles = selectedFiles(definition, canonical);
  return {
    profile,
    name: definition.name,
    statusNamespace: definition.statusNamespace,
    repositoryWideAuthority: definition.repositoryWideAuthority === true,
    canonicalUniverse: { count: canonical.length, sha256 },
    testFiles,
    vitestArgs:
      definition.mode === "canonical_unfiltered"
        ? ["vitest", "run"]
        : ["vitest", "run", ...testFiles],
    requiredChecks: definition.requiredChecks ?? ["vitest"],
  };
}

function run(command: string, args: string[]): boolean {
  return spawnSync(command, args, {
    cwd: root,
    encoding: "utf8",
    stdio: "inherit",
  }).status === 0;
}

function execute(profile: ProfileId): number {
  const plan = buildPlan(profile);
  const checks: Record<string, "PASS" | "FAIL" | "NOT_RUN"> = {
    vitest: "NOT_RUN",
  };

  const vitestArgs = plan.vitestArgs.slice(1);
  checks.vitest = run("npx", ["vitest", ...vitestArgs]) ? "PASS" : "FAIL";

  if (profile === "p1") {
    checks.typescript = "NOT_RUN";
    checks.governance = "NOT_RUN";
    checks.ios_debug_build = "NOT_RUN";
    if (checks.vitest === "PASS") {
      checks.typescript = run("npm", ["exec", "tsc", "--", "--noEmit"])
        ? "PASS"
        : "FAIL";
    }
    if (checks.typescript === "PASS") {
      checks.governance = run("npx", [
        "tsx",
        "scripts/check-milestone-gate.ts",
      ])
        ? "PASS"
        : "FAIL";
    }
    if (checks.governance === "PASS") {
      const derivedDataPath = mkdtempSync(
        join(tmpdir(), "gate1-foundation-profile-derived-data-"),
      );
      checks.ios_debug_build = run("xcodebuild", [
        "-project",
        "mylifeos/mylifeos.xcodeproj",
        "-scheme",
        "mylifeos",
        "-configuration",
        "Debug",
        "-sdk",
        "iphonesimulator",
        "-destination",
        "generic/platform=iOS Simulator",
        "-derivedDataPath",
        derivedDataPath,
        "CODE_SIGNING_ALLOWED=NO",
        "build",
      ])
        ? "PASS"
        : "FAIL";
    }
  }

  const status = Object.values(checks).every((value) => value === "PASS")
    ? "PASS"
    : "FAIL";
  process.stdout.write(
    `${JSON.stringify({
      profile,
      statusNamespace: plan.statusNamespace,
      status,
      repositoryWideStatus:
        profile === "p0" ? status : "MUST_BE_REPORTED_SEPARATELY",
      checks,
    })}\n`,
  );
  return status === "PASS" ? 0 : 1;
}

const profile = process.argv[2] as ProfileId | undefined;
if (!profile || !(["p0", "p1", "p2", "p3"] as const).includes(profile)) {
  throw new Error("usage: run-validation-profile.ts <p0|p1|p2|p3> [--plan]");
}

if (process.argv.includes("--plan")) {
  process.stdout.write(`${JSON.stringify(buildPlan(profile))}\n`);
} else {
  process.exitCode = execute(profile);
}
