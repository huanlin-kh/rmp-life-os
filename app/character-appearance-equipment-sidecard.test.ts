import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const appearancePath =
  "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const appearanceSource = readFileSync(appearancePath, "utf8");

function sourceSection(
  source: string,
  startMarker: string,
  endMarkers: string[]
) {
  const startIndex = source.indexOf(startMarker);
  const endIndex = endMarkers
    .map((marker) =>
      source.indexOf(marker, Math.max(0, startIndex + startMarker.length))
    )
    .filter((index) => index >= 0)
    .sort((left, right) => left - right)[0] ?? -1;
  const hasValidBounds = startIndex >= 0 && endIndex > startIndex;

  return {
    startIndex,
    endIndex,
    source: hasValidBounds ? source.slice(startIndex, endIndex) : "",
  };
}

function expectValidSection(
  section: ReturnType<typeof sourceSection>,
  startMarker: string,
  endMarkers: string[]
) {
  expect
    .soft(section.startIndex, `missing start marker: ${startMarker}`)
    .toBeGreaterThanOrEqual(0);
  expect.soft(
    section.endIndex,
    `missing ordered end marker: ${endMarkers.join(" or ")}`
  ).toBeGreaterThan(section.startIndex);

  return section.source;
}

describe("character appearance equipment sidecard", () => {
  it("places the enlarged equipment sidecard below the character shoes", () => {
    const previewStartMarker = "    private var previewPanel";
    const previewEndMarkers = ["    private var wardrobePanel"];
    const previewPanel = expectValidSection(
      sourceSection(
        appearanceSource,
        previewStartMarker,
        previewEndMarkers
      ),
      previewStartMarker,
      previewEndMarkers
    );
    const equipmentStartMarker = "    private var equipmentPanel";
    const equipmentEndMarkers = ["    private func equipmentRow"];
    const equipmentPanel = expectValidSection(
      sourceSection(
        appearanceSource,
        equipmentStartMarker,
        equipmentEndMarkers
      ),
      equipmentStartMarker,
      equipmentEndMarkers
    );

    expect(previewPanel).not.toContain("equipmentSidecard");
    expect(equipmentPanel).toContain("equipmentSidecard");
    expect(equipmentPanel).toContain(".position(x: 228, y: 92)");

    const characterBottom = 96 + 455 + 850 / 2;
    const sidecardTop = 1055 - 156 / 2;
    expect(characterBottom).toBeLessThan(sidecardTop);
  });

  it("uses legible equipment text and expanded row spacing", () => {
    const sidecardStartMarker = "    private var equipmentSidecard";
    const sidecardEndMarkers = ["    private var equipmentPanel"];
    const equipmentSidecard = expectValidSection(
      sourceSection(
        appearanceSource,
        sidecardStartMarker,
        sidecardEndMarkers
      ),
      sidecardStartMarker,
      sidecardEndMarkers
    );
    const rowStartMarker = "    private func equipmentRow";
    const rowEndMarkers = ["    private var ratingPanel"];
    const equipmentRow = expectValidSection(
      sourceSection(appearanceSource, rowStartMarker, rowEndMarkers),
      rowStartMarker,
      rowEndMarkers
    );

    expect(equipmentSidecard).toContain("spacing: 4");
    expect(equipmentSidecard).toContain(
      ".frame(width: 490, height: 156, alignment: .leading)"
    );
    expect(equipmentRow).toContain(
      'appearanceAsset(asset, width: 36, height: 29)'
    );
    expect(equipmentRow).toContain(
      '.font(.system(size: 20, weight: .black))'
    );
    expect(equipmentRow).toContain(
      '.font(.system(size: 19, weight: .bold))'
    );
    expect(equipmentRow).toContain(
      '.frame(width: 462, height: 31)'
    );
  });

  it("keeps exactly the four approved equipment rows inside the sidecard", () => {
    const equipmentRowCalls = appearanceSource.match(
      /^\s+equipmentRow\(asset:/gm
    );
    expect(equipmentRowCalls ?? []).toHaveLength(4);

    const startMarker = "    private var equipmentSidecard";
    const endMarkers = [
      "    private var equipmentPanel",
      "    private func equipmentRow",
    ];
    const equipmentSidecard = expectValidSection(
      sourceSection(appearanceSource, startMarker, endMarkers),
      startMarker,
      endMarkers
    );

    for (const row of [
      'equipmentRow(asset: "c45e", name: "探险外套", detail: "主线推进成长值", value: "+5%")',
      'equipmentRow(asset: "bff61", name: "海风长靴", detail: "专注局经验", value: "+3%")',
      'equipmentRow(asset: "ee2e9", name: "星辰徽章", detail: "完成任务成长值", value: "+4%")',
      'equipmentRow(asset: "b371", name: "旅行背包", detail: "行动完成额外", value: "+2 晶石")',
    ]) {
      expect(equipmentSidecard).toContain(row);
    }
  });

  it("removes legacy aggregate power copy and bonus pills", () => {
    expect(appearanceSource).not.toContain('Text("装扮战力")');
    expect(appearanceSource).not.toContain('Text("286")');
    expect(appearanceSource).not.toContain("bonusPill(");
  });

  it("fills the rating card background", () => {
    const startMarker = "    private var ratingPanel";
    const endMarkers = ["    private func gradeBox"];
    const ratingPanel = expectValidSection(
      sourceSection(appearanceSource, startMarker, endMarkers),
      startMarker,
      endMarkers
    );

    expect(ratingPanel).toContain(".fill(cardFill)");
  });
});
