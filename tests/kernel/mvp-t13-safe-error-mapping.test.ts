import { describe, expect, it } from "vitest";
import { validateApplicationViewState } from "../../src/core/application-view-state-contract/validate";

describe("MVP-T13 safe error surface", () => {
  it("accepts only allowlisted safe error fields and recovery actions", () => {
    const value = {
      schemaVersion: "1.0.0", status: "recoverableFailure", requestId: "req-1",
      correlationId: "corr-1", outputReference: null,
      error: { code: "temporarily_unavailable", messageKey: "application.error.try_again", recoveryActions: ["retry", "cancel"], supportReference: "ref-a1b2c3" },
    };
    expect(validateApplicationViewState(value)).toEqual({ ok: true, value });
    expect(validateApplicationViewState({
      ...value,
      error: { ...value.error, stack: "/Users/alice/token=secret" },
    })).toEqual({ ok: false, error: "safe error contains forbidden or unknown fields" });
  });

  it("never permits raw provider, prompt, credential, path or model output fields", () => {
    const forbidden = ["rawError", "localizedDescription", "stack", "prompt", "provider", "response", "token", "apiKey", "password", "filePath"];
    const value = {
      schemaVersion: "1.0.0", status: "blockingFailure", requestId: "req-1",
      correlationId: "corr-1", outputReference: null,
      error: { code: "unknown", messageKey: "application.error.unavailable", recoveryActions: ["resume"], supportReference: null },
    };
    for (const field of forbidden) {
      expect(validateApplicationViewState({ ...value, error: { ...value.error, [field]: "sensitive" } }).ok, field).toBe(false);
    }
  });
});
