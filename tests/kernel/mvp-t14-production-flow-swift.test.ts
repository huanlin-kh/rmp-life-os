import { execFileSync } from "node:child_process";
import { describe, expect, test } from "vitest";

describe("MVP-T14 Swift production-flow parity", () => {
  test("compiles and executes the strict Intent recovery harness", () => {
    const output = execFileSync("./scripts/run-mvp-t14-production-flow-swiftc.sh", {
      encoding: "utf8",
      timeout: 120_000,
    });
    expect(output).toContain("MVP-T14_PRODUCTION_FLOW_PASS");
  }, 120_000);
});
