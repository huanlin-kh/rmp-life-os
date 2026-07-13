import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync(
  "mylifeos/mylifeos/Views/TerritoryPlanningLocatePositionPage.swift",
  "utf8",
);

describe("TerritoryPlanningLocatePositionPage stage selection", () => {
  it("allows selecting any generated stage instead of locking selection to stage 2", () => {
    expect(source).not.toContain("static let maxSelectableStage = 2");
    expect(source).not.toContain("stage.id <= TPLP.maxSelectableStage");
    expect(source).not.toContain("if stageId > TPLP.maxSelectableStage { return .locked }");
  });

  it("uses one explicit tap target for each visible stage cluster", () => {
    const clusterBody = source.match(
      /private func stageMarkerCluster\([\s\S]*?\n    \}\n\n    private func stageTapTarget/,
    )?.[0];

    expect(clusterBody).toBeDefined();
    expect(clusterBody).toContain("stageTapTarget(stage: stage, scale: s)");
    expect(clusterBody).not.toContain(".onTapGesture");

    const tapTargetBody = source.match(
      /private func stageTapTarget\([\s\S]*?\n    \}\n\n    private func selectStage/,
    )?.[0];

    expect(tapTargetBody).toBeDefined();
    expect(tapTargetBody).toContain(".accessibilityLabel(\"查看阶段\\(stage.id)详情\")");
    expect(tapTargetBody).toContain("selectStage(stage.id)");
  });
});
