import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

import {
  APPLICATION_COMPOSITION_LIFECYCLE_SCHEMA_VERSION,
  APPLICATION_COMPOSITION_LIFECYCLE_STATES,
  type ApplicationCompositionLifecycleSnapshot,
} from "../../src/core/application-composition-lifecycle/types";
import { validateApplicationCompositionLifecycleSnapshot } from "../../src/core/application-composition-lifecycle/validate";

const fixture = JSON.parse(readFileSync(
  "src/core/application-composition-lifecycle/fixtures/v1.json",
  "utf8",
)) as { snapshots: ApplicationCompositionLifecycleSnapshot[] };

describe("MVP-T11 application composition lifecycle contract", () => {
  it("accepts the authoritative fixtures with serialization parity", () => {
    expect(APPLICATION_COMPOSITION_LIFECYCLE_STATES).toEqual([
      "idle", "starting", "active", "suspended", "unavailable", "destroyed",
    ]);
    for (const snapshot of fixture.snapshots) {
      expect(validateApplicationCompositionLifecycleSnapshot(snapshot)).toEqual({
        ok: true,
        value: snapshot,
      });
      expect(JSON.parse(JSON.stringify(snapshot))).toEqual(snapshot);
    }
  });

  it("rejects missing, unknown, enum, schema and lifecycle-invariant violations", () => {
    const active = fixture.snapshots.find((item) => item.state === "active")!;
    const cases = [
      { ...active, lifecycleId: undefined },
      { ...active, extra: true },
      { ...active, state: "running" },
      { ...active, schemaVersion: "2.0.0" },
      { ...active, contextAvailable: false },
      { ...active, generation: -1 },
      { ...active, recoveryStatus: "failed", failureReason: null },
    ];
    for (const value of cases) {
      expect(validateApplicationCompositionLifecycleSnapshot(value).ok).toBe(false);
    }
    expect(active.schemaVersion).toBe(APPLICATION_COMPOSITION_LIFECYCLE_SCHEMA_VERSION);
  });

  it("keeps JSON Schema closed and aligned with TypeScript authority", () => {
    const schema = JSON.parse(readFileSync(
      "src/core/application-composition-lifecycle/schema.json",
      "utf8",
    ));
    expect(schema.additionalProperties).toBe(false);
    expect(schema.properties.state.enum).toEqual(APPLICATION_COMPOSITION_LIFECYCLE_STATES);
    expect(schema.properties.schemaVersion.const).toBe(
      APPLICATION_COMPOSITION_LIFECYCLE_SCHEMA_VERSION,
    );
  });
});
