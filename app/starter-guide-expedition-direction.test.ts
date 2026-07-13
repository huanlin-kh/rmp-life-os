import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");

describe("starter guide expedition direction page", () => {
  it("starts with the expedition welcome page and enters beginner expedition from the CTA", () => {
    expect(source).toContain("@State private var currentStep = 0");
    expect(source).toContain("if currentStep == 0");
    expect(source).toContain("welcomeStepPage(width: width, height: fullHeight, scale: s, bottomInset: bottomInset)");
    expect(source).toContain("private func welcomeStepPage(width: CGFloat, height: CGFloat, scale s: CGFloat, bottomInset: CGFloat) -> some View");
    expect(source).toContain("Image(\"65c0\")");
    expect(source).toContain("Color(red: 0.0, green: 0.06, blue: 0.22).opacity(0.18)");
    expect(source).not.toContain("Color(red: 0.0, green: 0.06, blue: 0.22).opacity(0.58)");
    expect(source).toContain(".accessibilityLabel(\"开始我的远征之旅\")");
    expect(source).toContain("Button(action: goToBeginnerExpeditionStep)");
    expect(source).toContain("Color.clear");
    expect(source).toContain(".contentShape(Rectangle())");
    expect(source).toContain("private func goToBeginnerExpeditionStep()");
    expect(source).toContain("currentStep = 4");
  });

  it("plays the imported welcome voice when the welcome page appears", () => {
    expect(source).toContain("import AVFoundation");
    expect(source).toContain("@State private var welcomeAudioPlayer: AVAudioPlayer?");
    expect(source).toContain("@State private var hasPlayedWelcomeVoice = false");
    expect(source).toContain(".onAppear(perform: playWelcomeVoiceIfNeeded)");
    expect(source).toContain("private func playWelcomeVoiceIfNeeded()");
    expect(source).toContain("Bundle.main.url(");
    expect(source).toContain("forResource: \"kikivoice-cloned-file-2026-07-04-21-28-35-7908\"");
    expect(source).toContain("withExtension: \"mp3\"");
    expect(source).toContain("let player = try AVAudioPlayer(contentsOf: audioURL)");
    expect(source).toContain("welcomeAudioPlayer = player");
    expect(source).not.toContain("Bundle.main.url(forResource: \"hello\", withExtension: \"mp3\")");
  });

  it("replaces the old multi-step beginner guide with the expedition direction selection screen", () => {
    expect(source).toContain("Image(\"86b\")");
    expect(source).toContain("let fullHeight = proxy.size.height + topInset + bottomInset");
    expect(source).toContain("let effectiveTopInset = max(topInset, 47 * s)");
    expect(source).toContain("directionStepPage(width: width, height: fullHeight, scale: s, topInset: effectiveTopInset, bottomInset: bottomInset)");
    expect(source).toContain("topInset: effectiveTopInset");
    expect(source).toContain("background(width: width, height: height, scale: s)");
    expect(source).toContain(".background(directionSkyColor.ignoresSafeArea())");
    expect(source).toContain("private var directionSkyColor: Color");
    expect(source).toContain("private func directionTitleSize(scale s: CGFloat) -> CGFloat {\n        25 * s\n    }");
    expect(source).toContain("private func directionOptionTitleSize(scale s: CGFloat) -> CGFloat {\n        12 * s\n    }");
    expect(source).toContain("Text(\"步骤  1 / 3\")\n                .font(.system(size: 13 * s, weight: .black))");
    expect(source).toContain("Text(\"先确定你现在最想攻克的方向，\\n系统会为你生成专属行动路线\")\n                .font(.system(size: 13 * s, weight: .semibold))");
    expect(source).toContain("Text(\"下一步 ✦\")\n                        .font(.system(size: 20 * s, weight: .black))");
    expect(source).toContain("Text(\"跳过，先随便看看\")\n                        .font(.system(size: 14 * s, weight: .semibold))");
    expect(source).toContain("private func directionControlsYOffset(scale s: CGFloat) -> CGFloat");
    expect(source).toContain(".offset(y: directionControlsYOffset(scale: s))");
    expect(source).toContain("private func directionBackgroundImageYOffset(scale s: CGFloat) -> CGFloat");
    expect(source).toContain(".scaleEffect(1.08)");
    expect(source).toContain(".offset(y: directionBackgroundImageYOffset(scale: s))");
    expect(source).toContain("private func lowerRouteArc(scale s: CGFloat) -> some View");
    expect(source).toContain("private func dashedRoute(scale s: CGFloat) -> some View {\n        Color.clear");
    expect(source).toContain("Color.clear");
    expect(source).toContain(".strokeBorder(Color.clear, lineWidth: 0)");
    expect(source).toContain(".minimumScaleFactor(0.72)");
    expect(source).toContain(".allowsTightening(true)");
    expect(source).toContain(".frame(height: 58 * s)");
    expect(source).toContain("步骤  1 / 3");
    expect(source).toContain("选择远征方向");
    expect(source).toContain("先确定你现在最想攻克的方向");
    expect(source).toContain("系统会为你生成专属行动路线");
    expect(source).toContain("事业 / 项目");
    expect(source).toContain("学习 / 考试");
    expect(source).toContain("财富 / 副业");
    expect(source).toContain("健康 / 习惯");
    expect(source).toContain("关系 / 情绪");
    expect(source).toContain("我还不确定");
    expect(source).toContain("下一步 ✦");
    expect(source).toContain("跳过，先随便看看");
    expect(source).toContain("Button(action: goToGoalStep) {\n                    Text(\"跳过，先随便看看\")");

    expect(source).not.toContain("欢迎来到 RMP Life OS");
    expect(source).not.toContain("按住录音");
    expect(source).not.toContain("生成任务");
  });

  it("keeps the selected direction state local and marks the project option selected by default", () => {
    expect(source).toContain("@State private var selectedDirectionID = \"project\"");
    expect(source).toContain("@State private var currentStep = 0");
    expect(source).toContain("private let directions: [StarterGuideDirection]");
    expect(source).toContain("id: \"project\"");
    expect(source).toContain("isSelected: direction.id == selectedDirectionID");
    expect(source).toContain("selectedDirectionID = direction.id");
    expect(source).toContain("Button(action: goToGoalStep)");
  });

  it("shows the current-goal page after tapping next on the direction page", () => {
    expect(source).toContain("private func goToGoalStep()");
    expect(source).toContain("currentStep = 2");
    expect(source).toContain("if currentStep == 2");
    expect(source).toContain("goalStepPage(width: width, height: fullHeight, scale: s, topInset: effectiveTopInset, bottomInset: bottomInset)");
    expect(source).toContain("Image(\"f42e\")");
    expect(source).toContain("第 2 步 / 共 4 步");
    expect(source).toContain("写下当前目标");
    expect(source).toContain("先说清你现在最想完成什么");
    expect(source).toContain("系统才能为你生成远征路线");
    expect(source).toContain("当前目标");
    expect(source).toContain("例如：30 天内打通产品闭环");
    expect(source).toContain("0 / 100");
    expect(source).toContain("越具体越好，后续会帮你拆成可执行步骤");
    expect(source).toContain("goalTitleBlock(scale: s)");
    expect(source).toContain(".padding(.top, 24 * s)");
    expect(source).not.toContain("private func goalInputTopPadding(scale s: CGFloat) -> CGFloat");
    expect(source).toContain(".offset(y: 312 * s)");
    expect(source).toContain(".offset(y: 532 * s)");
    expect(source).toContain(".offset(y: 642 * s)");
    expect(source).toContain(
      ".offset(y: goalUnderstandingFailureMessage == nil ? 756 * s : 740 * s)",
    );
    expect(source).not.toContain("goalSpeechBubble(scale: s)");
    expect(source).not.toContain('Image("8d3c")');
    expect(source).not.toContain(".offset(y: 18 * s)");
    expect(source).toContain("试试这些示例");
    expect(source).toContain("Text(\"试试这些示例\")\n                .font(.system(size: 11 * s, weight: .semibold))");
    expect(source).toContain("完成闭环\\nMVP");
    expect(source).toContain("有一笔\\n副业收入");
    expect(source).toContain("减重\\n5 公斤");
    expect(source).toContain("通过一门\\n考试");
    expect(source).toContain(".frame(width: width - 44 * s, alignment: .leading)");
    expect(source).toContain("HStack(spacing: 8 * s)");
    expect(source).toContain(".font(.system(size: 11 * s, weight: .black))");
    expect(source).toContain(".lineLimit(2)");
    expect(source).toContain(".minimumScaleFactor(0.72)");
    expect(source).toContain(".frame(height: 72 * s)");
    expect(source).toContain("预计周期");
    expect(source).toContain('ForEach(["7 天", "30 天", "90 天", "自定义"], id: \\.self)');
    expect(source).toContain("Stepper(value: $customPeriodDays, in: 1...365, step: 1)");
    expect(source).toContain("TextField(\"85\", text: customPeriodDaysTextBinding)");
    expect(source).toContain(".keyboardType(.numberPad)");
    expect(source).toContain('Text("天")');
    expect(source).toContain("private var selectedPeriodLabel: String");
    expect(source).toContain('selectedPeriod == "自定义" ? "\\(customPeriodDays) 天" : selectedPeriod');
    expect(source).toContain('return "AI理解目标"');
    expect(source).toContain("先跳过，稍后再写");
    expect(source).toContain("Button(action: skipGoalToBeginnerExpedition)");
    expect(source).toContain("Button(action: understandGoal)");
    expect(source).toContain("private var canGenerateRoute: Bool");
    expect(source).toContain("guard canGenerateRoute, !goalUnderstandingIsBusy else { return }");
    expect(source).toContain(".disabled(!canGenerateRoute || goalUnderstandingIsBusy)");
    expect(source).toContain("private func skipGoalToBeginnerExpedition()");
  });

  it("uses the custom day count instead of the literal custom period when generating routes", () => {
    expect(source).toContain("@State private var customPeriodDaysText = \"45\"");
    expect(source).toContain("private var customPeriodDaysTextBinding: Binding<String>");
    expect(source).toContain("let digits = newValue.filter(\\.isNumber)");
    expect(source).toContain("let clampedDays = min(365, max(1, parsedDays))");
    expect(source).toContain("customPeriodDaysText = \"\\(clampedDays)\"");
    expect(source).toContain("let period = selectedPeriodLabel");
    expect(source).toContain("userFeedbackSignals: [\"周期：\\(period)\"]");
    expect(source).toContain("dailyTimeInvestment: selectedPeriodLabel");
    expect(source).toContain("let completionTime = selectedPeriodLabel");
    expect(source).toContain("completionTime: completionTime");
    expect(source).toContain("希望在 \\(selectedPeriodLabel) 内推进。");
    expect(source).toContain("\"period\": selectedPeriodLabel");
    expect(source).not.toContain("dailyTimeInvestment: selectedPeriod,");
  });

  it("keeps the legacy progress UI available without routing the goal CTA through it", () => {
    expect(source).not.toContain("private func goToGeneratingStep()");
    expect(source).toContain("private func understandGoal()");
    expect(source).toContain("Button(action: understandGoal)");
    expect(source).toContain("else if currentStep == 3");
    expect(source).toContain("generatingStepPage(width: width, height: fullHeight, scale: s, topInset: effectiveTopInset, bottomInset: bottomInset)");
    expect(source).toContain("Image(\"7f11\")");
    expect(source).toContain("正在生成你的");
    expect(source).toContain("远征路线");
    expect(source).toContain("系统正在根据你的目标");
    expect(source).toContain("拆解关键步骤，请稍候几秒");
    expect(source).toContain("已确认远征方向");
    expect(source).toContain("方向已锁定，请备启程");
    expect(source).toContain("已理解当前目标");
    expect(source).toContain("目标已清晰，开始规划");
    expect(source).toContain("正在拆解关键步骤");
    expect(source).toContain("智能拆解中，请稍候");
    expect(source).toContain("正在生成里程碑证据");
    expect(source).toContain("形成可验证成果标准");
    expect(source).toContain("路线生成进度");
    expect(source).toContain("@State private var routeGenerationProgress: CGFloat = 0");
    expect(source).toContain("@State private var routeGenerationCompletedStageCount = 0");
    expect(source).toContain("private func startRouteGenerationAnimation()");
    expect(source).toContain("Text(\"\\(Int(routeGenerationProgress * 100))%\")");
    expect(source).toContain("min(1, routeGenerationProgress)");
    expect(source).toContain("routeGenerationCompletedStageCount = 4");
    expect(source).toContain("generationStageState(index: 3)");
    expect(source).toContain("font(.system(size: 26 * s, weight: .black))");
    expect(source).toContain("生成完成后，将进入你的人生路线");
    expect(source).toContain("Text(generationStatusText)");
    expect(source).toContain("generationPathPlanButton(scale: s)");
    expect(source).toContain("private func generatePathPlanningMap(summaryPath: SummaryGrowthPath? = nil)");
    expect(source).toContain("retryGoalDecomposition()");
    expect(source).toContain("生成路径规划图");
    expect(source).toContain(".offset(y: -54 * s)");
  });

  it("keeps goal understanding and route generation silent", () => {
    expect(source).not.toContain("@State private var routeCheckAudioPlayer: AVAudioPlayer?");
    expect(source).not.toContain("lastRouteGenerationSoundStageCount");
    expect(source).not.toContain("playRouteGenerationCheckSoundIfNeeded");
    expect(source).not.toContain("Bundle.main.url(forResource: \"shengxiao1\", withExtension: \"mp3\")");
  });

  it("shows the beginner completion dialog without a full-screen black mask", () => {
    const start = source.indexOf(
      "private func beginnerExpeditionCompletionDialog(",
    );
    const end = source.indexOf(
      "private var beginnerCompletionDividerGradient",
      Math.max(0, start),
    );
    const dialog = start >= 0 && end > start ? source.slice(start, end) : "";

    expect(start).toBeGreaterThanOrEqual(0);
    expect(dialog).toContain('Text("\u65b0\u624b\u8fdc\u5f81\u5b8c\u6210\uff01")');
    expect(dialog).not.toContain("Color.black.opacity(0.56)");
  });
});
