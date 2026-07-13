import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
const goalStepSource = source.slice(
  source.indexOf("private func goalStepPage"),
  source.indexOf("private func goalBackground"),
);

describe("Starter guide goal step UI contract", () => {
  it("uses the full goal form layout without the assistant character", () => {
    expect(goalStepSource).not.toContain('Image("8d3c")');
    expect(goalStepSource).not.toContain("goalSpeechBubble(scale: s)");
    expect(source).not.toContain("先从一个最重要的目标开始吧！");
    expect(source).toContain("AI理解目标");
    expect(source).toContain("先跳过，稍后再写");
    expect(source).toContain("Button(action: skipGoalToBeginnerExpedition)");
  });

  it("shows the period picker on the goal entry step", () => {
    expect(goalStepSource).toContain("periodCard(scale: s)");
    expect(source).toContain("预计周期");
    expect(source).toContain('ForEach(["7 天", "30 天", "90 天", "自定义"], id: \\.self)');
    expect(source).toContain("Stepper(value: $customPeriodDays, in: 1...365, step: 1)");
    expect(source).toContain("TextField(\"85\", text: customPeriodDaysTextBinding)");
    expect(source).toContain(".keyboardType(.numberPad)");
    expect(source).toContain('Text("天")');
    expect(source).toContain("private var selectedPeriodLabel: String");
    expect(source).toContain('selectedPeriod == "自定义" ? "\\(customPeriodDays) 天" : selectedPeriod');
    expect(source).toContain("private var customPeriodDaysTextBinding: Binding<String>");
  });

  it("anchors the goal form sections as a full-width form", () => {
    expect(goalStepSource).toContain("goalInputCard(scale: s, width: width)");
    expect(goalStepSource).toContain("examplesSection(scale: s, width: width)");
    expect(goalStepSource).toContain(".padding(.top, 24 * s)");
    expect(goalStepSource).toContain(".offset(y: 312 * s)");
    expect(goalStepSource).toContain(".offset(y: 532 * s)");
    expect(goalStepSource).toContain(".offset(y: 642 * s)");
    expect(goalStepSource).toContain(
      ".offset(y: goalUnderstandingFailureMessage == nil ? 756 * s : 740 * s)",
    );
  });

  it("uses full-width examples and a primary generate button", () => {
    expect(source).toContain(".frame(height: 96 * s)");
    expect(source).toContain(".padding(.vertical, 10 * s)");
    expect(source).toContain("Text(\"写下当前目标\")\n                    .font(.system(size: 27 * s, weight: .black))");
    expect(source).toContain("Text(\"先说清你现在最想完成什么，\\n系统才能为你生成远征路线\")\n                .font(.system(size: 13 * s, weight: .semibold))");
    expect(source).toContain("Text(\"当前目标\")\n                    .font(.system(size: 18 * s, weight: .black))");
    expect(source).toContain("Text(\"例如：30 天内打通产品闭环\")\n                        .font(.system(size: 13 * s, weight: .semibold))");
    expect(source).toContain(".font(.system(size: 10 * s, weight: .black))");
    expect(source).toContain(".frame(width: width - 44 * s, alignment: .leading)");
    expect(source).toContain("HStack(spacing: 8 * s)");
    expect(source).toContain("Text(\"试试这些示例\")\n                .font(.system(size: 11 * s, weight: .semibold))");
    expect(source).toContain(".font(.system(size: 11 * s, weight: .black))");
    expect(source).toContain(".frame(height: 72 * s)");
    expect(source).toContain(".font(.system(size: 10 * s, weight: .semibold))");
    expect(source).toContain(".lineLimit(2)");
    expect(source).toContain(".minimumScaleFactor(0.72)");
    expect(source).toContain(".font(.system(size: 17 * s, weight: .black))");
    expect(source).toContain(".frame(height: 46 * s)");
    expect(source).toContain("Text(\"先跳过，稍后再写\")\n                .font(.system(size: 13 * s, weight: .semibold))");
  });
});
