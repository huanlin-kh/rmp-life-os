import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const actionPageSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionPageLayout.swift",
  "utf8",
);

describe("Action expedition world route", () => {
  it("delegates the world overview route to HomeView instead of presenting a nested cover", () => {
    expect(actionPageSource).toContain("let onOpenWorldOverview: (() -> Void)?");
    expect(actionPageSource).toContain("onOpenWorldOverview?()");
    expect(actionPageSource).not.toContain("@State private var showWorldOverviewPage = false");
    expect(actionPageSource).not.toContain(".fullScreenCover(isPresented: $showWorldOverviewPage)");
    expect(actionPageSource).not.toContain("MyWorldOverviewPage(");
    expect(actionPageSource).not.toContain("name: .baseRequestSelectMainTab");
  });
});
