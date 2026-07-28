import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const modalSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift",
  "utf8",
);

describe("character modal avatar position", () => {
  it("enlarges the current avatar from its feet without changing its position", () => {
    const start = modalSource.indexOf("CharacterAppearancePreview(selection: savedAppearance)");
    const end = modalSource.indexOf("Button(action: {})", start);
    const avatarBlock = modalSource.slice(start, end);

    expect(avatarBlock).toContain("CharacterAppearancePreview(selection: savedAppearance)");
    expect(avatarBlock).toContain(
      ".scaleEffect(x: 0.88, y: 0.88, anchor: .bottom)",
    );
    expect(avatarBlock).toContain(".frame(width: 468, height: 648)");
    expect(avatarBlock).toContain(".position(x: 262, y: 400)");
    expect(avatarBlock).not.toContain(".position(x: 262, y: 310)");
  });
});
