import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const matrix = JSON.parse(
  readFileSync("tests/fixtures/phase-0-0.5/client-relay/relay-negative-matrix.json", "utf8"),
) as { cases: string[] };

describe("client relay negative matrix", () => {
  it("freezes all 16 required non-production scenarios without duplicates", () => {
    expect(matrix.cases).toHaveLength(16);
    expect(new Set(matrix.cases).size).toBe(16);
    for (const required of ["invalid-correlation-id", "changed-replay-fingerprint", "provider-timeout", "invalid-provider-output"]) {
      expect(matrix.cases).toContain(required);
    }
  });
});
