import { describe, expect, it } from "vitest";
import { readFileSync } from "node:fs";
import { join } from "node:path";

const repoRoot = process.cwd();

function readProjectFile(path: string): string {
  return readFileSync(join(repoRoot, path), "utf8");
}

describe("Action focus step settlement timing", () => {
  it("passes the step page elapsed seconds into manual settlement", () => {
    const stepPage = readProjectFile("mylifeos/mylifeos/Views/ActionFocusStepPage.swift");
    const actionPage = readProjectFile("mylifeos/mylifeos/Views/ActionPageLayout.swift");

    expect(stepPage).toContain("let onEnterSettlement: (Int) -> Void");
    expect(stepPage).toContain("onEnterSettlement(elapsedSeconds)");
    expect(stepPage).toContain('.accessibilityIdentifier("action.focusStep.current")');
    expect(stepPage).toContain('.accessibilityIdentifier("action.focusStep.complete")');
    expect(stepPage).toContain('.accessibilityIdentifier("action.focusStep.needHelp")');
    expect(stepPage).toContain('.accessibilityIdentifier("action.focusStep.enterSettlement")');
    expect(actionPage).toContain(
      "enterFocusStepSettlementManually(taskId: taskId, sessionElapsedSeconds: sessionElapsedSeconds, fallbackTask: task)"
    );
    expect(actionPage).toContain("segmentElapsedSeconds: max(1, sessionElapsedSeconds)");
  });
});
