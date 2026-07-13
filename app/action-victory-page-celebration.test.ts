import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const layoutSource = readFileSync("mylifeos/mylifeos/Views/ActionPageLayout.swift", "utf8");
const crystalRewardSfxSource = readFileSync("mylifeos/mylifeos/Support/ActionCrystalRewardSFX.swift", "utf8");

function swiftFunctionBody(source: string, signature: string) {
  const start = source.indexOf(signature);
  expect(start).toBeGreaterThanOrEqual(0);
  const open = source.indexOf("{", start);
  let depth = 0;
  for (let i = open; i < source.length; i += 1) {
    const ch = source[i];
    if (ch === "{") depth += 1;
    if (ch === "}") {
      depth -= 1;
      if (depth === 0) return source.slice(open, i + 1);
    }
  }
  throw new Error(`Could not extract Swift function body for ${signature}`);
}

describe("action victory page celebration", () => {
  it("plays jiangli.mp3 and shows confetti at the moment the reward card flips", () => {
    const pageContentBody = swiftFunctionBody(
      layoutSource,
      "private var victoryPageContent: some View"
    );
    const triggerBody = swiftFunctionBody(
      layoutSource,
      "private func triggerVictoryPageRewardCelebration()"
    );
    const onAppearBody = pageContentBody.match(
      /\.onAppear \{[\s\S]*?\n            \}/,
    )?.[0];
    const flipMomentBlock = pageContentBody.match(
      /DispatchQueue\.main\.asyncAfter\(deadline: \.now\(\) \+ 0\.58\) \{[\s\S]*?cardFlipAngle = 180[\s\S]*?\n                    \}/,
    )?.[0];

    expect(layoutSource).toContain("@State private var showVictoryRewardConfetti = false");
    expect(pageContentBody).toContain("VictoryRewardConfettiOverlay(width: geo.size.width, height: geo.size.height, scale: s)");
    expect(onAppearBody).toBeDefined();
    expect(onAppearBody).toContain("resetVictoryCompletionPopupsForDisplay()");
    expect(onAppearBody).not.toContain("triggerVictoryPageRewardCelebration()");
    expect(flipMomentBlock).toBeDefined();
    expect(flipMomentBlock).toContain("triggerVictoryPageRewardCelebration()");
    expect(flipMomentBlock!.indexOf("triggerVictoryPageRewardCelebration()")).toBeLessThan(
      flipMomentBlock!.indexOf("cardFlipAngle = 180"),
    );
    expect(triggerBody).toContain("ActionCrystalRewardSFX.playVictoryRewardCelebration()");
    expect(triggerBody).toContain("showVictoryRewardConfetti = true");
    expect(triggerBody).toContain("DispatchQueue.main.asyncAfter(deadline: .now() + 3.6)");
    expect(layoutSource).toContain("private struct VictoryRewardConfettiOverlay: View");

    expect(crystalRewardSfxSource).toContain("private static var victoryRewardPlayer: AVAudioPlayer?");
    expect(crystalRewardSfxSource).toContain("static func playVictoryRewardCelebration()");
    expect(crystalRewardSfxSource).toContain("Bundle.main.url(forResource: \"jiangli\", withExtension: \"mp3\")");
    expect(crystalRewardSfxSource).toContain("victoryRewardPlayer = nextPlayer");
  });
});
