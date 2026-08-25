import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

const root = "mylifeos/mylifeos/Infrastructure/Relay";
const contract = readFileSync(`${root}/RelayContract.swift`, "utf8");
const adapter = readFileSync(`${root}/RelayRequestAdapter.swift`, "utf8");
const fixtures = JSON.parse(
  readFileSync("tests/fixtures/phase-0-0.5/client-relay/relay-contract-fixtures.json", "utf8"),
) as { valid: { fingerprint: string }; safeErrors: Array<[string, number]> };
const relayFingerprint = /^[a-f0-9]{64}$/;

describe("canonical client relay contract", () => {
  it("pins a versioned request and a closed safe-error vocabulary", () => {
    expect(contract).toContain('static let version = "1"');
    expect(contract).toContain('case generate');
    for (const [code, status] of fixtures.safeErrors) {
      expect(contract).toContain(`case ${code}`);
      expect(contract).toContain(`case .${code}: return ${status}`);
    }
  });

  it("requires request, session, fingerprint and structured input identities", () => {
    for (const field of ["requestId", "sessionId", "operation", "modelProfile", "input", "fingerprint"]) {
      expect(contract).toContain(`let ${field}:`);
    }
  });

  it("uses the Relay-authoritative raw lowercase SHA-256 network identity", () => {
    expect(fixtures.valid.fingerprint).toMatch(relayFingerprint);
    expect(relayFingerprint.test(`sha256:${"a".repeat(64)}`)).toBe(false);
    expect(relayFingerprint.test("A".repeat(64))).toBe(false);
    expect(relayFingerprint.test(`${"a".repeat(64)} `)).toBe(false);
    expect(relayFingerprint.test(`${"a".repeat(64)}\n`)).toBe(false);
    expect(adapter).toContain("fingerprint: digest");
    expect(adapter).not.toContain('fingerprint: "sha256:\\(digest)"');
  });

  it("executes deterministic Client fingerprint and session projection behavior", () => {
    const build = mkdtempSync(join(tmpdir(), "rmp-client-relay-fingerprint-"));
    const binary = join(build, "client-relay-fingerprint-test");
    try {
      execFileSync("/usr/bin/xcrun", [
        "swiftc",
        "-parse-as-library",
        `${root}/RelayContract.swift`,
        `${root}/RelayRequestAdapter.swift`,
        "tests/kernel/phase-0-closure-client-relay/client-relay-swift-main.swift",
        "-o",
        binary,
      ], {
        stdio: "pipe",
        env: {
          ...process.env,
          CLANG_MODULE_CACHE_PATH: join(build, "clang-module-cache"),
          SWIFT_MODULE_CACHE_PATH: join(build, "swift-module-cache"),
        },
      });
      expect(execFileSync(binary, { encoding: "utf8" }).trim()).toBe("client-relay-fingerprint-pass");
    } finally {
      rmSync(build, { recursive: true, force: true });
    }
  });
});
