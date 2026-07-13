import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");

describe("starter guide debug skip focus", () => {
  it("exposes the skip control only in DEBUG builds", () => {
    expect(source).toMatch(
      /#if DEBUG[\s\S]*?Button\(action: skipBeginnerFocusForTesting\)[\s\S]*?Text\("测试：跳过专注"\)[\s\S]*?accessibilityLabel\("测试：跳过专注"\)[\s\S]*?#endif/,
    );
  });

  it("reuses the beginner expedition reward event with a debug marker", () => {
    const debugAction = source.match(
      /#if DEBUG\s*private func skipBeginnerFocusForTesting\(\) \{[\s\S]*?\n    \}\s*#endif/,
    )?.[0] ?? "";

    expect(debugAction).toContain("starterGuideBeginnerExpeditionRewardRequested");
    expect(debugAction).toContain('"crystals": 1');
    expect(debugAction).toContain('"debugSkip": true');
    expect(debugAction).toContain("guard !showBeginnerExpeditionCompletionDialog");

    for (const forbiddenMutation of [
      "totalXP",
      "elapsedSeconds",
      "remainingSeconds",
      "task.status",
      "gameState",
      "rankState",
    ]) {
      expect(debugAction).not.toContain(forbiddenMutation);
    }
  });

  it("interprets the marker at the existing single completion entry", () => {
    expect(source).toContain(
      'let debugSkip = (notification.object as? [String: Any])?["debugSkip"] as? Bool == true',
    );
    expect(source).toContain(
      "triggerBeginnerExpeditionRewardCelebration(showDialogImmediately: debugSkip)",
    );
  });

  it("shows the existing reward result immediately for the debug path", () => {
    expect(source).toContain(
      "private func triggerBeginnerExpeditionRewardCelebration(showDialogImmediately: Bool = false)",
    );
    expect(source).toMatch(
      /if showDialogImmediately \{[\s\S]*?beginnerRewardCrystalCollected = true[\s\S]*?showBeginnerRewardConfetti = true[\s\S]*?showBeginnerExpeditionCompletionDialog = true[\s\S]*?return/,
    );
  });
});
