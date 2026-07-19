import { existsSync, readFileSync } from "node:fs";

import { describe, expect, it } from "vitest";

const homeSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift",
  "utf8",
);

describe("action growth card assets", () => {
  it.each([
    ["growthFlag", "19e9"],
    ["growthShield", "88a7"],
    ["growthTarget", "39f2"],
    ["growthChart", "111b"],
  ])("maps %s to the requested %s asset", (constantName, assetName) => {
    expect(homeSource).toContain(
      `static let ${constantName} = "${assetName}"`,
    );
    expect(
      existsSync(
        `mylifeos/mylifeos/Assets.xcassets/${assetName}.imageset/Contents.json`,
      ),
    ).toBe(true);
  });
});
