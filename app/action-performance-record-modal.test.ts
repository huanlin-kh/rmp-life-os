import { describe, expect, it } from "vitest";
import { existsSync, readFileSync } from "node:fs";

const routePath = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift";
const characterPath = "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift";
const performancePath = "mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift";
const displayModelPath = "mylifeos/mylifeos/Models/PerformanceRecordDisplayModel.swift";

const routeSource = readFileSync(routePath, "utf8");
const characterSource = readFileSync(characterPath, "utf8");
const performanceSource = existsSync(performancePath) ? readFileSync(performancePath, "utf8") : "";
const displayModelSource = existsSync(displayModelPath) ? readFileSync(displayModelPath, "utf8") : "";

describe("action performance record modal", () => {
  it("switches inside the existing character modal", () => {
    expect(routeSource).toContain("@State private var showCharacterInfoModal = false");
    expect(routeSource).not.toContain("showPerformanceRecordModal");
    expect(characterSource).toContain("@State private var selectedTab: ModalTab = .character");
    expect(characterSource).toContain("PerformanceRecordModalReplica(");
    expect(characterSource).toContain("selectedTab = tab");
    expect(performanceSource).not.toContain("let onSelectCharacter: () -> Void");
  });

  it("uses only the approved performance assets and live display fields", () => {
    for (const asset of ["6393", "c99", "44ea", "2407", "82dd", "2e25", "09d2"]) {
      expect(performanceSource).toContain(`"${asset}"`);
    }
    expect(routeSource).toContain("private var livePerformanceRecordModel");
    expect(routeSource).toContain("recentRounds: liveRoundHistory");
    expect(routeSource).toContain("currentWinStreak: liveConsecutiveRounds");
    expect(routeSource).toContain("highestWinStreak: liveHighestConsecutiveRounds");
    expect(routeSource).toContain("let allTime = liveAllTimeWinRateSnapshot");
    expect(routeSource).toContain("totalMatches: liveTotalRounds");
    expect(routeSource).toContain("winRateMatches: allTime.focusTotal + allTime.contractTotal");
    expect(performanceSource).toContain("暂无战绩");
  });

  it("derives results from the immutable model instead of demo values", () => {
    expect(displayModelSource).toContain("struct PerformanceRecordDisplayModel: Equatable");
    expect(displayModelSource).toContain("FocusRoundStatsRules.winRatePercent");
    expect(displayModelSource).toContain("hasAnyPerfectContractWin");
    expect(displayModelSource).toContain("Array(sortedRounds.prefix(4))");
    expect(performanceSource).not.toContain('Text("68%")');
    expect(performanceSource).not.toContain('Text("42")');
    expect(performanceSource).not.toContain('Text("1280")');
  });

  it("uses 1cfe1 as the only portrait artwork", () => {
    expect(performanceSource).toContain('asset("1cfe1", width: 300, height: 300)');
    expect(performanceSource).not.toContain("asset(model.characterAssetName");
  });

  it("exposes stable controls for real-device verification", () => {
    expect(performanceSource).toContain('.accessibilityIdentifier("action.performanceRecordModal")');
    expect(performanceSource).toContain('.accessibilityIdentifier("action.performanceRecordModal.close")');
    expect(characterSource).toContain('"action.characterInfoModal.characterTab"');
    expect(characterSource).toContain('"action.characterInfoModal.performanceTab"');
  });

  it("enlarges the marked performance content and uses the character icon", () => {
    expect(performanceSource).toContain(
      'asset(assetName, width: 108, height: 97)'
    );
    expect(performanceSource).toContain(
      'asset("2407", width: 134, height: 115)'
    );
    expect(performanceSource).toContain(
      'Text(status.label)\n                .font(.system(size: 29, weight: .black))'
    );
    expect(performanceSource).toContain('.frame(width: 104, height: 52)');
    expect(performanceSource).toContain('return HStack(spacing: 10)');
    expect(performanceSource).toContain('.font(.system(size: 31, weight: .black))');
    expect(performanceSource).toContain('.minimumScaleFactor(0.58)');
    expect(performanceSource).toContain('.font(.system(size: 24, weight: .bold))');
    expect(performanceSource).toContain('.frame(width: 124, height: 20)');
    expect(performanceSource).toContain('asset("c99", width: 62, height: 62)');
    expect(characterSource).toContain(
      'modalTabButton(.character, assetName: "1cfe1", title: "角色", imageSize: CGSize(width: 84, height: 84))'
    );
    expect(characterSource).not.toContain(
      'modalTabButton(.character, assetName: "0579", title: "角色"'
    );
  });
});
