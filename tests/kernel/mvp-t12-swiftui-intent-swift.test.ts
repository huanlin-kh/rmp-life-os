import { execFileSync } from "node:child_process";
import { describe, expect, it } from "vitest";

describe("MVP-T12 Swift mirror", () => {
  it("passes Contract, lifecycle, cancellation and idempotency harness", () => {
    const output = execFileSync("bash", ["scripts/run-mvp-t12-swiftui-intent-swiftc.sh"], {
      encoding: "utf8",
      timeout: 120_000,
    });
    expect(output).toContain("MVP-T12_SWIFT_INTENT_PASS");
  }, 120_000);
});
