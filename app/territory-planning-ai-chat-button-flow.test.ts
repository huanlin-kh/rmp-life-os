import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync(
  "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift",
  "utf8",
);
const blueprintSource = readFileSync(
  "mylifeos/mylifeos/Views/BlueprintPageLayout.swift",
  "utf8",
);
const homeSource = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");
const gameContainerSource = readFileSync(
  "mylifeos/mylifeos/Views/GamePageContainer.swift",
  "utf8",
);

describe("TerritoryPlanningAIChatPage composer hit testing", () => {
  it("uses 0Volu as the result clarification full screen background", () => {
    expect(source).toContain('Image("0Volu")');
    expect(source).not.toContain('Image("0a34")');
    expect(source).toContain(".resizable()");
    expect(source).toContain(".scaledToFill()");
    expect(source).toContain(".allowsHitTesting(false)");
  });

  it("removes the old dynamic button flow from the chat page", () => {
    expect(source).not.toContain("calibrationStack");
    expect(source).not.toContain("rebuildChoiceButtons");
    expect(source).not.toContain("addChoiceButton");
    expect(source).not.toContain("choiceATapped");
    expect(source).not.toContain("calibrationETapped");
    expect(source).not.toContain("statusConfirmButton");
    expect(source).not.toContain("statusHintLabel");
    expect(source).not.toContain("deepButton");
  });

  it("uses one SwiftUI submit path and runs heavy RCO work off the main thread", () => {
    expect(source).not.toContain("UIViewRepresentable");
    expect(source).not.toContain("UIButton(type: .system)");
    expect(source).not.toContain("sendButton.isUserInteractionEnabled");
    expect(source).toContain("ScrollViewReader");
    expect(source).toContain("ScrollView(.vertical");
    expect(source).toContain("LazyVStack");
    expect(source).toContain("scrollToBottom");
    expect(source).not.toContain("confirmationDialog");
    expect(source).not.toContain("showConfirmDialog");
    expect(source).not.toContain("composerHeight");
    expect(source).not.toContain("choiceBar");
    expect(source).not.toContain("choiceButton");
    expect(source).not.toContain("handleChoiceTap");
    expect(source).not.toContain("sendChoice");
    expect(source).not.toContain("enterFreeTextModeFromE");
    expect(source).not.toContain("submitMessage(\"E\")");
    expect(source).not.toContain("resultClarificationChoiceBar");
    expect(source).not.toContain("resultClarificationChoice");
    expect(source).not.toContain("A 就是这个");
    expect(source).not.toContain("B 更接近");
    expect(source).not.toContain("C 换一类");
    expect(source).not.toContain("D 继续问");
    expect(source).not.toContain("E 自己说");
    expect(source).not.toContain("不用担心点选项");
    expect(source).not.toContain("按钮和输入框现在都在独立交互层里");
    expect(source).not.toContain("TextField(\"直接输入你的判断…\", text: $draftText, axis: .vertical)");
    expect(source).not.toContain("VStack(spacing: 4) {\n                    Text(\"\\(currentStep)/\\(totalSteps) 结果澄清\")");
    expect(source).not.toContain("progressDots\n            Spacer(minLength: 0)");
    expect(source).not.toContain(".frame(minHeight: 52, maxHeight: 78)");
    expect(source).toContain("private var stepProgressBadge: some View");
    expect(source).toContain(".frame(maxWidth: .infinity, alignment: .center)");
    expect(source.indexOf("stepProgressBadge")).toBeLessThan(source.indexOf("Text(\"先压成一个可行动方向\")"));
    expect(source).toContain("TextEditor(text: $draftText)");
    expect(source).toContain("private var inputEditor: some View");
    expect(source).toContain(".scrollContentBackground(.hidden)");
    expect(source).toContain(".frame(height: 36)");
    expect(source).toContain(".frame(height: 52)");
    expect(source).toContain(".onTapGesture { inputFocused = true }");
    expect(source).toContain(".layoutPriority(1)");
    expect(source).toContain(".clipped()");
    expect(source).toContain("Button(action: sendDraft)");
    expect(source).toContain(".highPriorityGesture(TapGesture().onEnded { sendDraft() })");
    expect(source).toContain(".layoutPriority(2)");
    expect(source).toContain(".zIndex(10)");
    expect(source).toContain("private func runRCOConversationAsync(");
    expect(source).toContain("Task.detached(priority: .userInitiated)");
    expect(source).toContain("private func startTurnTimeoutGuard(");
    expect(source).toContain("private var stableInteractionSurface: some View");
    expect(source).toContain(".contentShape(Rectangle())");
  });

  it("keeps the full chat transcript scrollable instead of truncating history", () => {
    expect(source).not.toContain("Array(messages.suffix(4))");
    expect(source).toContain("ForEach(messages) { message in");
    expect(source).toContain(".id(message.id)");
    expect(source).toContain("Color.clear.frame(height: 1).id(chatBottomAnchorId)");
    expect(source).toContain(".scrollDismissesKeyboard(.interactively)");
    expect(source).toContain(".scrollBounceBehavior(.always, axes: .vertical)");
  });

  it("does not present the planning flow through fullScreenCover", () => {
    expect(blueprintSource).not.toContain("planningFlowCoverPresented");
    expect(blueprintSource).not.toContain("handlePlanningFlowCoverDismissed");
    expect(blueprintSource).not.toContain(
      ".fullScreenCover(\n            isPresented: planningFlowCoverPresented",
    );
    expect(blueprintSource).toContain("private var planningFlowOverlay: some View");
    expect(blueprintSource).toContain(".overlay { planningFlowOverlay }");
    expect(blueprintSource).toContain(".allowsHitTesting(isPlanningFlowCoverShown)");
  });

  it("hides global bottom chrome while the planning flow is visible", () => {
    expect(blueprintSource).toContain(
      "private func setPlanningFlowGlobalChromeHidden(_ hidden: Bool)",
    );
    expect(blueprintSource).toContain(
      "NotificationCenter.default.post(name: .insightOverlayModeChanged, object: hidden)",
    );
    expect(blueprintSource).toContain(
      "NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: hidden)",
    );
    expect(blueprintSource).toContain(".onChange(of: isPlanningFlowCoverShown)");
    expect(blueprintSource).toContain(".onDisappear { setPlanningFlowGlobalChromeHidden(false) }");
  });

  it("keeps the planning flow as the topmost local hit-test layer", () => {
    expect(blueprintSource).not.toContain(
      "        .overlay { planningFlowOverlay }\n        .overlay(alignment: .topTrailing)",
    );
    expect(blueprintSource).toContain("if !isPlanningFlowCoverShown {");
    expect(blueprintSource).toContain("Color.black.opacity(0.001)");
    expect(blueprintSource).toContain(".contentShape(Rectangle())");
    expect(blueprintSource).toContain(".zIndex(9_999)");

    const finalOverlayIndex = blueprintSource.lastIndexOf(".overlay { planningFlowOverlay }");
    const plusOverlayIndex = blueprintSource.indexOf(".overlay(alignment: .topTrailing)");
    const proOverlayIndex = blueprintSource.indexOf("if showProTerritoryUnlockSheet");
    expect(finalOverlayIndex).toBeGreaterThan(plusOverlayIndex);
    expect(finalOverlayIndex).toBeGreaterThan(proOverlayIndex);
  });

  it("drives global bottom chrome from a direct parent binding instead of notification timing", () => {
    expect(homeSource).toContain("@State private var suppressBlueprintGlobalChrome = false");
    expect(homeSource).toContain("forceHideGlobalChrome: suppressBlueprintGlobalChrome");
    expect(homeSource).toContain("onPlanningFlowVisibilityChanged: { hidden in");
    expect(homeSource).toContain("suppressBlueprintGlobalChrome = hidden");

    expect(gameContainerSource).toContain("let forceHideGlobalChrome: Bool");
    expect(gameContainerSource).toContain("forceHideGlobalChrome: Bool = false");
    expect(gameContainerSource).toContain("!forceHideGlobalChrome && !hideBottomBarForOverlay");
    expect(gameContainerSource).toContain("guard !forceHideGlobalChrome, cornerCompanionOrbUserEnabled");
    expect(gameContainerSource).toContain("forceHideGlobalChrome || hideBottomBarForOverlay");

    expect(blueprintSource).toContain("let onPlanningFlowVisibilityChanged: (Bool) -> Void");
    expect(blueprintSource).toContain("onPlanningFlowVisibilityChanged(hidden)");
  });
});
