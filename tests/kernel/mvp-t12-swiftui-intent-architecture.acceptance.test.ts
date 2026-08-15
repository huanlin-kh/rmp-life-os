import { readFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { describe, expect, it } from "vitest";

const views = [
  "BlueprintGoalAIResearchPage.swift", "BlueprintPageLayout.swift",
  "DragonLairTerritoryDetailPage.swift", "HomeView.swift", "InsightGoalSettingPage.swift",
  "SOPDetailView.swift", "TerritoryPlanningAIChatPage.swift",
  "TerritoryPlanningDeepDiagnosisPage.swift", "TerritoryPlanningPositionAnalysisChatPage.swift",
  "TerritoryPlanningQuickDirectionPage.swift", "TerritoryPlanningResultClarificationDeepPage.swift",
  "TerritoryPlanningSetSpecificGoalPage.swift", "ProblemArchiveWorkspacePage.swift",
  "ActionPageLayout.swift", "InsightPageLayout.swift", "InsightSOPTacticsAdjustView.swift",
  "GamePageContainer.swift",
];

const viewPath = (name: string) => `mylifeos/mylifeos/Views/${name}`;

function swiftParseTree(name: string): string {
  const parsed = spawnSync(
    "xcrun",
    ["swiftc", "-frontend", "-enable-bare-slash-regex", "-dump-parse", viewPath(name)],
    { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 },
  );
  expect(parsed.status, `${name}\n${parsed.stderr}`).toBe(0);
  return parsed.stdout
    .split("\n")
    .filter((line) => !line.includes("string_literal_expr"))
    .join("\n");
}

const forbiddenAuthorityNames = [
  "UserDefaults",
  "LegacyRuntimeBoundary",
  "ActionSOPAssistPersistence",
  "ActionCompletedTaskSOPSnapshot",
  "InsightGoalBlueprintBridge",
  "MainLineTaskFocusPrefsStore",
  "CommittedActionStore",
  "FocusRoundStatsStore",
  "ExpeditionLevelFocusTargetStore",
  "ProMembershipStore",
  "ExpeditionBlueprintStore",
  "ProblemArchiveWorkspaceStore",
  "GameState",
  "CognitionViewModel",
  "ActionExpeditionSemanticStateAuthority",
  "StartingPointAIService",
  "ResultClarificationAIService",
  "ResultClarificationDeepAIService",
  "DeepDiagnosisAIService",
  "QuickDirectionAIService",
  "TerritoryPlanningPositionAnalysisAIService",
  "TerritoryPlanningStepAIService",
  "EndpointRecommendationAIService",
  "TerritoryPlanningStageAIService",
  "SOPAIService",
  "replaceMonsterSOPSummaries",
  "appendProcessLog",
  "syncMonsterSOPToActionTab",
  "openMonsterChatThread",
  "processLogs",
] as const;

describe("MVP-T12 SwiftUI authority boundary", () => {
  it.each(views)("uses the Swift parser to reject concrete authorities in %s", (name) => {
      const tree = swiftParseTree(name);
      const source = readFileSync(viewPath(name), "utf8");
      const uiOnlyKeys = new Set([
        "ui_show_corner_companion_v1", "app_skin_v1",
        "companion_orb_offset_x_v1", "companion_orb_offset_y_v1",
      ]);
      for (const match of source.matchAll(/@AppStorage\("([^"]+)"\)/g)) {
        expect(uiOnlyKeys.has(match[1]), `${name}: business @AppStorage ${match[1]}`).toBe(true);
      }
      for (const authority of forbiddenAuthorityNames) {
        expect(
          new RegExp(`(?:name|id)=\"${authority}\"`).test(tree),
          `${name}: ${authority}`,
        ).toBe(false);
      }
  });

  it("removes direct AI and repository construction from the Exact core Views", () => {
    for (const name of views) {
      const source = readFileSync(`mylifeos/mylifeos/Views/${name}`, "utf8");
      expect(source, name).toContain("applicationIntent");
      expect(source, name).not.toContain("@Environment(\\.applicationAI)");
      expect(source, name).not.toMatch(/\b(UserDefaultsProblemArchiveRepository|ApplicationAICapability)\s*\(/);
    }
  });

  it("routes tactics projection, confirmation, and chat resume through the Application boundary", () => {
    const view = readFileSync(viewPath("InsightSOPTacticsAdjustView.swift"), "utf8");
    const router = readFileSync(
      "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift",
      "utf8",
    );
    const state = readFileSync(
      "mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift",
      "utf8",
    );

    expect(view).toContain("applicationIntent.tacticsAdjustmentViewState");
    expect(view).toContain("applicationIntent.confirmCognitionTactics");
    expect(view).toContain("applicationIntent.resumeCognitionMonsterChat");
    expect(view).not.toContain("CognitionViewModel");
    expect(state).toContain("struct TacticsAdjustmentApplicationViewState");
    expect(router).toContain("intent(operation: .confirm, target: .sop");
    expect(router).toContain("intent(operation: .resume, target: .evidence");
    expect(router).toContain("ApplicationIntentExecutionResult<Bool>");
  });

  it("injects one application-owned Intent router from the Composition Root", () => {
    const app = readFileSync("mylifeos/mylifeos/mylifeosApp.swift", "utf8");
    const root = readFileSync("mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift", "utf8");
    expect(app).toContain(".environment(\\.applicationIntent, applicationCompositionRoot.intentRouter)");
    expect(app).not.toContain(".environment(\\.applicationAI");
    expect(root).toContain("let intentRouter: ApplicationIntentRouter");
  });

  it("isolates every audit-capable P1 Swift Harness from the formal user audit store", () => {
    const harnesses = [
      "scripts/run-planning-swiftdata-repository-swiftc.sh",
      "scripts/run-planning-swiftdata-bootstrap-swiftc.sh",
      "scripts/run-planning-legacy-migration-swiftc.sh",
      "scripts/run-planning-swiftdata-coordinator-composition-tests.sh",
      "tests/kernel/ef0-a3-application-boundary/swift-boundary.test.ts",
      "tests/kernel/ef0-a4-b-runtime-coordination/runtime-coordination.test.ts",
    ];

    for (const harness of harnesses) {
      const source = readFileSync(harness, "utf8");
      expect(source, harness).toContain("CFFIXED_USER_HOME");
      expect(source, harness).toContain("GOVERNANCE_AUDIT_ISOLATION");
      expect(source, harness).toMatch(/mktemp|mkdtempSync/);
      expect(source, harness).not.toContain("/dev/null");
    }
  });

  it("keeps LegacyStarterGuidePage outside the new entry", () => {
    const legacy = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
    expect(legacy).not.toContain("applicationIntent");
  });
});

describe("MVP-T13 safe presentation exception", () => {
  it("extends the T12 entry without adding a second Router, Session or Handler", () => {
    const router = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift", "utf8");
    const session = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentSession.swift", "utf8");
    const handler = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentHandler.swift", "utf8");
    expect(router.match(/final class ApplicationIntentRouter/g)).toHaveLength(1);
    expect(session.match(/final class ApplicationIntentSession/g)).toHaveLength(1);
    expect(handler.match(/final class ApplicationIntentHandler/g)).toHaveLength(1);
    expect(router).toContain("safeErrorMessage(for error: Error)");
  });
});

describe("MVP-T14 production-flow Intent exception", () => {
  it("keeps migrated production Views on the T12 router", () => {
    for (const name of ["ActionExpeditionHomeReplica.swift", "BasePageLayout.swift", "HonorHallPageLayout.swift"]) {
      const source = readFileSync(viewPath(name), "utf8");
      expect(source, name).toContain("@Environment(\\.applicationIntent)");
      expect(source, name).not.toContain("UserDefaults.standard");
    }
  });
});
