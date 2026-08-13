import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T06 Store write guard", () => {
  test("makes admitted legacy store writes boundary-owned", () => {
    for (const path of [
      "mylifeos/mylifeos/Models/ActionSOPAssistDraftStore.swift",
      "mylifeos/mylifeos/Models/ExpeditionLevelFocusTargetStore.swift",
      "mylifeos/mylifeos/Models/ExpeditionStepFocusBridge.swift",
    ]) expect(readFileSync(path, "utf8"), path).toContain("LegacyRuntimeBoundary.authorizeLegacyWrite");
  });

  test("keeps Gate 2 expedition mutators fail closed", () => {
    const source = readFileSync("mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift", "utf8");
    expect(source.match(/guard source != \.expedition else/g)).toHaveLength(18);
  });
});
