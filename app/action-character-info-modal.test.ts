import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const routePath = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift";
const modalPath = "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift";
const companionMenuPath = "mylifeos/mylifeos/Views/CompanionHelpMenuView.swift";
const layoutPath = "mylifeos/mylifeos/Views/ActionPageLayout.swift";

const routeSource = readFileSync(routePath, "utf8");
const modalSource = existsSync(modalPath) ? readFileSync(modalPath, "utf8") : "";
const companionMenuSource = readFileSync(companionMenuPath, "utf8");
const layoutSource = readFileSync(layoutPath, "utf8");

describe("action character info modal", () => {
  it("opens character information from the route character and closes through one local state", () => {
    expect(routeSource).toContain("@State private var showCharacterInfoModal = false");
    expect(routeSource).toContain("Button(action: presentCharacterInfoModal)");
    expect(routeSource).toContain("CharacterInfoModalReplica(");
    expect(routeSource).toContain("performanceModel: livePerformanceRecordModel");
    expect(routeSource).toContain("onClose: dismissCharacterInfoModal");
    expect(routeSource).toContain("private func presentCharacterInfoModal()");
    expect(routeSource).toContain("private func dismissCharacterInfoModal()");
    expect(routeSource).not.toContain(
      'Button(action: { presentFirstStepActionDialog(source: "route_character") })'
    );
    expect(modalSource).toContain(
      "static let referenceSize = CGSize(width: 1166, height: 1349)"
    );
    expect(modalSource).toContain("Button(action: onClose)");
  });

  it("exposes real-device touch checkpoints for the character and modal", () => {
    expect(routeSource).toContain(
      'print("[ActionExpeditionHomeReplica] presentCharacterInfoModal")'
    );
    expect(routeSource).toContain(
      '.accessibilityIdentifier("action.routeCharacter")'
    );
    expect(routeSource).toContain("guard !showCharacterInfoModal else { return }");
    expect(routeSource).toContain(
      "pathCharacterMarker(viewHeight: viewHeight)\n                .zIndex(14)"
    );
    expect(modalSource).toContain(
      '.accessibilityIdentifier("action.characterInfoModal")'
    );
    expect(modalSource).toContain(
      '.accessibilityIdentifier("action.characterInfoModal.close")'
    );
  });

  it("uses the thirteen approved assets in the fixed-coordinate replica", () => {
    const approvedAssets = [
      "1cfe1",
      "9f9a6",
      "ec76",
      "f0f2",
      "7c97",
      "67c16",
      "2e6f",
      "0a5b",
      "fc40",
      "09d7",
      "e9e9",
      "1cb",
      "f8d",
    ];

    for (const asset of approvedAssets) {
      expect(modalSource).toContain(`"${asset}"`);
    }
    expect(modalSource).toContain(
      ".frame(width: Self.referenceSize.width, height: Self.referenceSize.height, alignment: .topLeading)"
    );
  });

  it("assembles all character progress from existing live state", () => {
    expect(routeSource).toContain("var rankProgress: Double = 0");
    expect(routeSource).toContain("var milestoneCount: Int = 0");
    expect(routeSource).toContain("var accumulatedActiveDays: Int = 0");
    expect(routeSource).toContain("var hasCompletedAction: Bool = false");

    expect(layoutSource).toContain(
      "rankProgress: applicationIntent.actionGameState.currentRank.progress"
    );
    expect(layoutSource).toContain(
      "milestoneCount: applicationIntent.actionGameState.milestoneCount"
    );
    expect(layoutSource).toContain(
      "accumulatedActiveDays: applicationIntent.actionGameState.accumulatedActiveDays"
    );
    expect(layoutSource).toContain(
      "hasCompletedAction: taskRows.contains { $0.status == .completed }"
    );
  });

  it("hides the global companion while the character modal is active", () => {
    expect(layoutSource).toContain(
      "NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: active)"
    );
  });

  it("uses large readable typography and library-backed level and rank badges", () => {
    expect(modalSource).toContain(
      "CharacterAppearancePreview(selection: savedAppearance)"
    );
    expect(modalSource).toContain(".frame(width: 468, height: 648)");
    expect(modalSource).toContain('asset("0a5a", width: 120, height: 120)');
    expect(modalSource).toContain(
      "asset(rankBadgeAsset(forRankIndex: model.rankIndex), width: 122, height: 122)"
    );
    expect(modalSource).toContain(
      'modalTabButton(.character, assetName: "1cfe1", title: "角色"'
    );
    expect(modalSource).toContain("selected: selectedTab == tab");
    expect(modalSource).not.toContain("Text(characterName)");
    expect(modalSource).not.toContain("private var characterName: String");
    expect(modalSource).toContain(".font(.system(size: 31, weight: .black))");
    expect(modalSource).toContain("asset(assetName, width: 82, height: 82)");
    expect(modalSource).toContain("asset(assetName, width: 110, height: 110)");
    expect(modalSource).not.toContain("ShieldShape()");
  });

  it("keeps level, experience, rank, and right-side modules from overlapping", () => {
    expect(modalSource).toContain('leftProgressHeading("等级")');
    expect(modalSource).toContain('leftProgressHeading("段位")');
    expect(modalSource).toContain(".position(x: 100, y: 36)");
    expect(modalSource).toContain(".position(x: 510, y: 36)");
    expect(modalSource).toContain(".frame(width: 96, height: 50)");
    expect(modalSource).toContain("width: 260,");
    expect(modalSource).toContain(".position(x: 235, y: 136)");
    expect(modalSource).toContain(".position(x: 510, y: 145)");
    expect(modalSource).toContain(".position(x: 307, y: 1020)");
    expect(modalSource).toContain('sectionHeader("核心能力", y: 420)');
    expect(modalSource).toContain("abilityCard.position(x: 877, y: 570)");
    expect(modalSource).toContain('sectionHeader("成长印记", y: 760)');
    expect(modalSource).toContain("growthCard.position(x: 877, y: 870)");
    expect(modalSource).toContain(
      'sectionHeader("当前冒险", trailing: "进入冒险 ›", y: 1015)'
    );
    expect(modalSource).toContain("adventureCard.position(x: 877, y: 1125)");
  });

  it("matches the companion help menu display width", () => {
    expect(companionMenuSource).toContain("static let refW: CGFloat = 473");
    expect(companionMenuSource).toContain("min(w - 34 * s, 404 * s)");
    expect(modalSource).toContain("let companionScale = max(proxy.size.width / 473, 0.82)");
    expect(modalSource).toContain(
      "min(proxy.size.width - 34 * companionScale, 404 * companionScale)"
    );
  });

  it("enlarges the character page while respecting screen safety limits", () => {
    expect(modalSource).toMatch(
      /let baseScale = min\(\s*availableWidth \/ Self\.referenceSize\.width,\s*availableHeight \/ Self\.referenceSize\.height\s*\)/
    );
    expect(modalSource).toContain("let requestedScale = baseScale * 1.10");
    expect(modalSource).toContain(
      "let widthLimitedScale = max(1, proxy.size.width - 12) / Self.referenceSize.width"
    );
    expect(modalSource).toContain(
      "let heightLimitedScale = max(1, proxy.size.height - 16) / (Self.referenceSize.height * 1.12)"
    );
    expect(modalSource).toContain(
      "let scale = min(requestedScale, min(widthLimitedScale, heightLimitedScale))"
    );
    expect(modalSource).toContain("let verticalScale = scale * 1.12");
    expect(modalSource).toContain(
      ".scaleEffect(x: scale, y: verticalScale, anchor: .center)"
    );
    expect(modalSource).toContain("width: Self.referenceSize.width * scale");
    expect(modalSource).toContain(
      "height: Self.referenceSize.height * verticalScale"
    );
  });

  it("clamps experience, rank, and adventure progress before drawing bars", () => {
    expect(modalSource).toContain(
      "Double(max(0, model.xpCurrent)) / Double(max(1, model.xpRequired))"
    );
    expect(modalSource).toContain("min(1, max(0, model.rankProgress))");
    expect(modalSource).toContain(
      "min(1, max(0, Double(model.mainGoalProgressPercent) / 100))"
    );
  });
});
