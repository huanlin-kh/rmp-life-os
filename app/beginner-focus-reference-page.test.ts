import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const actionSource = readFileSync("mylifeos/mylifeos/Views/ActionPageLayout.swift", "utf8");
const assetContentsPath = "mylifeos/mylifeos/Assets.xcassets/beginner_focus_reference.imageset/Contents.json";

describe("beginner expedition focus reference page", () => {
  it("uses the supplied full-screen focus art only for the beginner expedition focus session", () => {
    expect(actionSource).toContain("BeginnerExpeditionFocusPage(");
    expect(actionSource).toContain("if focusSessionIsBeginnerExpedition {");
    expect(actionSource).toContain('Image("be12")');
    expect(actionSource).toContain('Text("专注中")');
    expect(actionSource).toContain('Text("当前步骤")');
    expect(actionSource).toContain('Text("完成本步")');
    expect(actionSource).toContain('Text("暂停")');
    expect(actionSource).toContain("String(format: \"%02d:%02d\", seconds / 60, seconds % 60)");
  });

  it("keeps 完成本步 disabled until one minute of focus has elapsed", () => {
    expect(actionSource).toContain("private static let completeStepMinimumElapsedSeconds = 60");
    expect(actionSource).toContain("elapsedSeconds >= Self.completeStepMinimumElapsedSeconds");
    expect(actionSource).toContain(".disabled(!canCompleteStep)");
    expect(actionSource).toContain("elapsedSeconds: elapsedSeconds");
    expect(actionSource).toContain("else if focusSessionIsBeginnerExpedition {");
    expect(actionSource).toContain("满 1 分钟后点亮「完成本步」");
  });

  it("keeps the supplied reference screenshot as a bundled image asset", () => {
    expect(existsSync(assetContentsPath)).toBe(true);
    const assetContents = readFileSync(assetContentsPath, "utf8");
    expect(assetContents).toContain("beginner_focus_reference.png");
  });
});
