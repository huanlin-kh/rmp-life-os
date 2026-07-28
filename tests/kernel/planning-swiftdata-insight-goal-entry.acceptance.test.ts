import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();
const bridgePath = resolve(root, "mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift");
const entryPath = resolve(root, "mylifeos/mylifeos/Views/InsightPageLayout.swift");
const coordinatorContainerPath = resolve(
  root,
  "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift",
);

describe("Planning SwiftData Insight goal entry", () => {
  test("expedition routes before every legacy Store mutation while other slots stay writable", () => {
    const output = execFileSync(
      resolve(root, "scripts/run-planning-swiftdata-insight-goal-entry-tests.sh"),
      { cwd: root, encoding: "utf8", timeout: 120_000 },
    );
    expect(output).toContain("6 cases, 20 checks PASS");
  });

  test("Insight presents the Coordinator entry instead of inventing replace-goal behavior", () => {
    const entry = readFileSync(entryPath, "utf8");
    expect(entry).toContain("case planningGoalEntry");
    expect(entry).toContain("PlanningMockFlowContainer(");
    expect(entry).toContain("case .openCoordinator:");
    expect(entry).toContain("openPlanningGoalEntry()");
    expect(entry).toContain("@State private var planningGoalCoordinator: PlanningCoordinator?");
    expect(entry).toContain(
      "@State private var planningGoalEntryRequestState = InsightPlanningGoalEntryRequestState()",
    );
    expect(entry).toContain("let resolution = await coordinator.resumeLatest()");
    expect(entry).toMatch(
      /if planningGoalRecoveryUnavailable[\s\S]*?不会开放新目标提交[\s\S]*?else if planningGoalHasExistingMainline[\s\S]*?当前成长主线由规划系统管理[\s\S]*?else if let planningGoalCoordinator[\s\S]*?PlanningMockFlowContainer\([\s\S]*?coordinator: planningGoalCoordinator[\s\S]*?else[\s\S]*?ProgressView\("正在检查当前成长主线…"\)/,
    );
    expect(entry).toMatch(/case\s+\.noMainline:[\s\S]*?planningGoalCoordinator\s*=\s*coordinator/);
    expect(entry).toMatch(/case\s+\.resumed:[\s\S]*?planningGoalHasExistingMainline\s*=\s*true/);
    expect(entry).toMatch(/case\s+\.unavailable:[\s\S]*?planningGoalRecoveryUnavailable\s*=\s*true/);
    expect(entry).toMatch(
      /let requestID = UUID\(\)[\s\S]*?planningGoalEntryRequestState\.open\(requestID: requestID, coordinator: coordinator\)/,
    );
    expect(entry).toMatch(
      /guard case \.planningGoalEntry = flowState,[\s\S]*?planningGoalEntryRequestState\.accepts\([\s\S]*?requestID: requestID,[\s\S]*?coordinator: coordinator[\s\S]*?else \{ return \}/,
    );
    expect(entry).toContain("planningGoalEntryRequestState.accepts(");
    expect(entry).toMatch(
      /planningGoalEntryRequestState\.clear\(\)[\s\S]*?flowState = \.goalPlanResult/,
    );
    const container = readFileSync(coordinatorContainerPath, "utf8");
    expect(container).toContain("private let resumeLatestOnAppear: Bool");
    expect(container).toContain("self.resumeLatestOnAppear = true");
    expect(container).toContain("resumeLatestOnAppear: Bool = true");
    expect(container).toContain("self.resumeLatestOnAppear = resumeLatestOnAppear");
    expect(container).toMatch(
      /\.task \{\s*guard resumeLatestOnAppear else \{ return \}\s*await coordinator\.resumeLatest\(\)\s*\}/,
    );
    expect(entry).toMatch(
      /PlanningMockFlowContainer\([\s\S]*?coordinator: planningGoalCoordinator,[\s\S]*?resumeLatestOnAppear: false/,
    );
    expect(entry).not.toMatch(
      /PlanningAggregateRepository|PlanningPersistenceProductionComposition|snapshot\s*\(\s*for:\s*\.expedition/,
    );
    expect(entry).not.toMatch(/replaceGoal|replace_goal|\.replaceGoal/);
  });

  test("bridge keeps navigation payload construction but never mutates expedition", () => {
    const bridge = readFileSync(bridgePath, "utf8");
    expect(bridge).toContain("enum InsightGoalBlueprintOpenDecision");
    expect(bridge).toContain("case openCoordinator");
    expect(bridge).toContain("case openLegacyBlueprint([String: Any])");
    expect(bridge).toMatch(
      /guard\s+source\s*!=\s*\.expedition\s+else\s*\{\s*return\s+\.openCoordinator\s*\}[\s\S]*?store\.updateDisplayName/,
    );
    expect(bridge).not.toMatch(/replaceGoal|replace_goal/);
    expect(bridge).not.toMatch(
      /PlanningAggregateRepository|PlanningPersistenceProductionComposition|snapshot\s*\(\s*for:\s*\.expedition/,
    );
  });
});
