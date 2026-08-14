import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const homeSource = readFileSync("mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift", "utf8");
const layoutSource = readFileSync("mylifeos/mylifeos/Views/ActionPageLayout.swift", "utf8");
const intentRouterSource = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift", "utf8");
const pagePath = "mylifeos/mylifeos/Views/ActionMainlineTaskPage.swift";

describe("action mainline task page", () => {
  it("renames the home tool and opens a dedicated page", () => {
    expect(homeSource).toContain('toolButton(asset: AEHR.actionCard, label: "主线任务"');
    expect(homeSource).toContain("action: onOpenActionCard");
    expect(layoutSource).toContain("@State private var showMainlineTaskPage = false");
    expect(layoutSource).toContain("showMainlineTaskPage = true");
    expect(layoutSource).toContain("ActionMainlineTaskPage(");
  });

  it("keeps the mainline tool above the header HUD hit-testing layer", () => {
    const headerOverlay = homeSource.match(/\.overlay\(alignment: \.top\) \{([\s\S]*?)\n        \}/)?.[1] ?? "";
    expect(headerOverlay).toContain("headerRow");
    expect(headerOverlay).toContain("topRightToolStack");
    expect(headerOverlay).toContain(".zIndex(20)");
  });

  it("uses the supplied background and all reference sections", () => {
    expect(existsSync(pagePath)).toBe(true);
    const pageSource = existsSync(pagePath) ? readFileSync(pagePath, "utf8") : "";
    expect(pageSource).toContain('Image("458")');
    for (const text of ["人生主线", "蓝图总览", "阶段总览", "当前阶段", "里程碑任务", "执行动作", "加入今日计划", "设为重点"]) {
      expect(pageSource).toContain(text);
    }
    expect(pageSource).toContain("let onBack: () -> Void");
    expect(pageSource).toContain("let onOpenIslandMap: () -> Void");
    expect(pageSource).toContain("let onStartCurrentAction: () -> Void");
  });

  it("covers the bottom safe area with the beach background color", () => {
    const pageSource = readFileSync(pagePath, "utf8");
    expect(pageSource).toContain("private let beachBackdrop");
    expect(pageSource).toContain("beachBackdrop.ignoresSafeArea()");
  });

  it("matches the latest reference card hierarchy", () => {
    const pageSource = readFileSync(pagePath, "utf8");
    for (const symbol of [
      "topBar(scale:",
      "targetCard(scale:",
      "phaseOverviewCard(scale:",
      "currentStageCard(scale:",
      "actionCard(scale:",
      "bottomActions(scale:",
    ]) {
      expect(pageSource).toContain(symbol);
    }
    expect(pageSource).not.toContain("rewardFooter(scale:");
    expect(pageSource).not.toContain("rewardItem(");
  });

  it("builds the page from live mainline and SOP data", () => {
    expect(layoutSource).toContain("private func mainlineTaskPageModel() -> ActionMainlineTaskPage.Model");
    expect(layoutSource).toContain("applicationIntent.loadActionSOP(taskID: task.id)");
    expect(layoutSource).not.toContain("ActionSOPAssistPersistence.load(taskId: task.id)");
    expect(intentRouterSource).toContain("ActionSOPAssistPersistence.load(taskId: taskID)");
    expect(layoutSource).toContain("payload.steps");
    expect(layoutSource).toContain("payload.stages");
    expect(layoutSource).not.toContain('targetTitle: "完成并上架 RMP Life OS App"');
  });
});
