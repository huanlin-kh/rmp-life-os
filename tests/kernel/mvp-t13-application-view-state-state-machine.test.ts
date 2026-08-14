import { describe, expect, it } from "vitest";
import { canTransitionApplicationViewState } from "../../src/core/application-view-state-contract/state-machine";

describe("MVP-T13 Application ViewState state machine", () => {
  it.each([
    ["idle", "loading"], ["idle", "cancelled"],
    ["loading", "success"], ["loading", "empty"], ["loading", "recoverableFailure"],
    ["loading", "blockingFailure"], ["loading", "cancelled"],
    ["success", "loading"], ["success", "idle"],
    ["empty", "loading"], ["empty", "idle"],
    ["recoverableFailure", "retrying"], ["recoverableFailure", "cancelled"],
    ["retrying", "success"], ["retrying", "empty"], ["retrying", "recoverableFailure"],
    ["retrying", "blockingFailure"], ["retrying", "cancelled"],
    ["blockingFailure", "loading"], ["blockingFailure", "idle"],
    ["cancelled", "idle"], ["cancelled", "loading"],
  ] as const)("allows %s -> %s", (from, to) => {
    expect(canTransitionApplicationViewState(from, to)).toBe(true);
  });

  it.each([
    ["idle", "success"], ["loading", "retrying"],
    ["recoverableFailure", "success"], ["blockingFailure", "retrying"],
    ["cancelled", "success"],
  ] as const)("rejects %s -> %s", (from, to) => {
    expect(canTransitionApplicationViewState(from, to)).toBe(false);
  });
});
