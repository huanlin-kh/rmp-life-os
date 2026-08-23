import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const workflow = readFileSync(".github/workflows/rmp-core.yml", "utf8");
const dashboard = readFileSync("docs/MilestoneDashboard.md", "utf8");

describe("client relay release boundary", () => {
  it("keeps hosted validation manually runnable without authorizing production", () => {
    expect(workflow).toContain("workflow_dispatch:");
    expect(workflow).toContain(
      "DEVELOPER_DIR: /Applications/Xcode_26.2.app/Contents/Developer",
    );
    expect(dashboard).toContain("- Production Activation — NOT AUTHORIZED");
    expect(dashboard).toContain("- M7: LOCKED");
  });
});
