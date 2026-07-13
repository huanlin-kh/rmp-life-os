import { describe, expect, it } from "vitest";
import { readFileSync } from "node:fs";

const source = readFileSync("mylifeos/mylifeos/Views/ActionFocusStepMapPage.swift", "utf8");

function swiftFunctionBody(signature: string): string {
  const start = source.indexOf(signature);
  if (start === -1) {
    throw new Error(`Could not find Swift function ${signature}`);
  }

  const braceStart = source.indexOf("{", start);
  let depth = 0;
  for (let index = braceStart; index < source.length; index += 1) {
    const char = source[index];
    if (char === "{") depth += 1;
    if (char === "}") depth -= 1;
    if (depth === 0) return source.slice(braceStart + 1, index);
  }
  throw new Error(`Could not extract Swift function body for ${signature}`);
}

describe("Action focus step map exit dialog", () => {
  it("turns the reward preview action into exit and opens an unfinished-week confirmation dialog", () => {
    const actionBar = swiftFunctionBody("private func routeActionBar(fillScale fs: CGFloat, width: CGFloat) -> some View");

    expect(source).toContain("@State private var showExitConfirmation = false");
    expect(actionBar).toContain("showExitConfirmation = true");
    expect(actionBar).toContain('title: "退出"');
    expect(actionBar).toContain('subtitle: "放弃本局"');
    expect(actionBar).not.toContain('title: "奖励预览"');
    expect(actionBar).not.toContain("Button(action: onDismiss)");

    expect(source).toContain("if showExitConfirmation {");
    expect(source).toContain("unfinishedWeekExitDialog(fillScale: fs, canvasWidth: canvasW, canvasHeight: canvasH)");
    expect(source).toContain('Text("本周还未完成")');
    expect(source).toContain("static let exitDialogHeight: CGFloat = 760");
    expect(source).toContain('Text("继续完成本局任务")');
    expect(source).not.toContain('Text("继续完成本周")');
    expect(source).toContain(".padding(.top, FSM.pt(30, scale: fs))");
    expect(source).toContain(".padding(.top, FSM.pt(20, scale: fs))");
    expect(source).toContain(".padding(.top, FSM.pt(24, scale: fs))");
    expect(source).toContain(".position(x: canvasWidth / 2, y: FSM.pt(900, scale: fs))");
    expect(source).toContain('Text("确认放弃")');
    expect(source).toContain("onDismiss()");
  });
});
