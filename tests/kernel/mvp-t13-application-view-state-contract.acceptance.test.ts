import Ajv2020 from "ajv/dist/2020";
import { describe, expect, it } from "vitest";

import fixtures from "../../src/core/application-view-state-contract/fixtures/v1.json";
import schema from "../../src/core/application-view-state-contract/schema.json";
import {
  APPLICATION_VIEW_STATE_SCHEMA_VERSION,
  APPLICATION_VIEW_STATE_STATUSES,
  type ApplicationViewState,
} from "../../src/core/application-view-state-contract/types";
import { validateApplicationViewState } from "../../src/core/application-view-state-contract/validate";

describe("MVP-T13 Application ViewState Contract", () => {
  it("keeps the eight-state TypeScript and closed Schema authority in parity", () => {
    expect(APPLICATION_VIEW_STATE_SCHEMA_VERSION).toBe("1.0.0");
    expect(APPLICATION_VIEW_STATE_STATUSES).toEqual([
      "idle", "loading", "success", "empty", "recoverableFailure",
      "blockingFailure", "retrying", "cancelled",
    ]);
    expect(schema.additionalProperties).toBe(false);
    const validateSchema = new Ajv2020({ strict: true, allErrors: true }).compile(schema);
    for (const state of fixtures.states) {
      expect(validateSchema(state), JSON.stringify(validateSchema.errors)).toBe(true);
      expect(validateApplicationViewState(state)).toEqual({ ok: true, value: state });
    }
  });

  it("rejects unknown fields, invalid enums and unsupported versions", () => {
    const state = fixtures.states[0];
    expect(validateApplicationViewState({ ...state, rawError: "secret" })).toEqual({
      ok: false, error: "view state contains forbidden or unknown fields",
    });
    expect(validateApplicationViewState({ ...state, status: "failed" })).toEqual({
      ok: false, error: "view state contains an invalid status",
    });
    expect(validateApplicationViewState({ ...state, schemaVersion: "2.0.0" })).toEqual({
      ok: false, error: "unsupported view state schema version",
    });
  });

  it("keeps shared fixtures assignable to the TypeScript authority", () => {
    const states: ApplicationViewState[] = fixtures.states.map((state) => {
      const result = validateApplicationViewState(state);
      if (!result.ok) throw new Error(result.error);
      return result.value;
    });
    expect(states).toHaveLength(8);
  });
});
