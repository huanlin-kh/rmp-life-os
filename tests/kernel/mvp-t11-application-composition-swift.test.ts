import { execFileSync } from "node:child_process";
import { describe, expect, it } from "vitest";

describe("MVP-T11 Swift lifecycle harness", () => {
  it("creates, resumes, suspends, restarts and destroys one context per generation", () => {
    expect(execFileSync(
      "./scripts/run-mvp-t11-application-composition-swiftc.sh",
      { encoding: "utf8" },
    ).trim()).toBe("MVP-T11_SWIFT_LIFECYCLE_PASS");
  }, 20_000);
});
