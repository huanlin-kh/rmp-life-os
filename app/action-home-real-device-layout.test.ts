import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const homeSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift",
  "utf8",
);
const modalSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift",
  "utf8",
);

describe("action home real-device layout", () => {
  it("keeps growth labels and values complete on one line", () => {
    const start = homeSource.indexOf("private func growthStat(");
    const end = homeSource.indexOf("private var statDivider", start);
    const body = homeSource.slice(start, end);

    expect(body).toContain("let compactIconScale: CGFloat = 0.82");
    expect(body).toContain("w * compactIconScale");
    expect(body).toContain("h * compactIconScale");
    expect(body).toContain("HStack(spacing: AEHR.pt(3, width: screenWidth))");
    expect(body).toContain(".layoutPriority(1)");
    expect(body).toContain(".minimumScaleFactor(0.62)");
    expect(body).toContain(".minimumScaleFactor(0.65)");
    expect(body.match(/\.lineLimit\(1\)/g)).toHaveLength(2);
  });

  it("extends the character island background to the title bar", () => {
    const start = modalSource.indexOf("private var leftIdentityPanel");
    const end = modalSource.indexOf("private var leftProgressPanel", start);
    const body = modalSource.slice(start, end);

    expect(body).toContain('Image("67c16")');
    expect(body).toContain(".frame(width: 587, height: 892)");
    expect(body).toContain(".position(x: 307, y: 446)");
    expect(body).not.toContain(".frame(width: 587, height: 790)");
    expect(body).not.toContain(".position(x: 307, y: 497)");
  });
});
