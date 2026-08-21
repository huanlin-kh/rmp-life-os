import { execFileSync } from "node:child_process";
import { describe, expect, it } from "vitest";

describe("MVP-T13 Swift mirror", () => {
  it("passes state, safe mapping, recovery and cancellation parity", () => {
    const output = execFileSync("bash", ["scripts/run-mvp-t13-application-view-state-swiftc.sh"], {
      encoding: "utf8",
      timeout: 120_000,
    });
    expect(output).toContain("MVP-T13_APPLICATION_VIEW_STATE_PASS");
  }, 120_000);
});
