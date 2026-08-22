import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const root = "mylifeos/mylifeos/Infrastructure/Relay";
const contract = readFileSync(`${root}/RelayContract.swift`, "utf8");
const fixtures = JSON.parse(
  readFileSync("tests/fixtures/phase-0-0.5/client-relay/relay-contract-fixtures.json", "utf8"),
) as { safeErrors: Array<[string, number]> };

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
});
