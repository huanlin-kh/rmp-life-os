import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

const root = process.cwd();
const read = (path: string) => readFileSync(join(root, path), "utf8");

const executionViews = [
  "BlueprintGoalAIResearchPage.swift",
  "BlueprintPageLayout.swift",
  "DragonLairTerritoryDetailPage.swift",
  "HomeView.swift",
  "InsightGoalSettingPage.swift",
  "SOPDetailView.swift",
  "TerritoryPlanningAIChatPage.swift",
  "TerritoryPlanningDeepDiagnosisPage.swift",
  "TerritoryPlanningPositionAnalysisChatPage.swift",
  "TerritoryPlanningQuickDirectionPage.swift",
  "TerritoryPlanningResultClarificationDeepPage.swift",
  "TerritoryPlanningSetSpecificGoalPage.swift",
];

const allowedPresentationDependencies: Record<string, string[]> = {
  "BlueprintPageLayout.swift": [],
  "__migratedBlueprintDependencies": [
    "EndpointRecommendationAIService.isInvalidCompletionProof",
    "EndpointRecommendationAIService.localCompletionProofSuggestions",
    "ResultClarificationAIService.ClarifiedResult",
    "ResultClarificationAIService.completionMessages",
    "ResultClarificationAIService.extractClarifiedResult",
    "ResultClarificationAIService.extractVagueWish",
    "SOPAIService.expeditionReadinessForLevelGeneration",
    "TerritoryPlanningPositionAnalysisAIService.openingMessage",
    "TerritoryPlanningStageAIService.localGoalStages",
    "TerritoryPlanningStepAIService.ActionResourcesRecommendation",
    "TerritoryPlanningStepAIService.GoalConfirmationResult",
    "TerritoryPlanningStepAIService.ObstacleRecommendation",
  ],
  "DragonLairTerritoryDetailPage.swift": [],
  "__migratedDragonDependencies": [
    "SOPAIService.expeditionReadinessForLevelGeneration",
    "SOPAIService.localExpeditionLevelMilestones",
  ],
  "HomeView.swift": [],
  "__migratedHomeDependencies": ["StartingPointAIService.localFallbackTurn"],
  "SOPDetailView.swift": [],
  "__migratedSOPDependencies": ["SOPAIService.localFallback"],
  "TerritoryPlanningAIChatPage.swift": [],
  "__migratedAIChatDependencies": [
    "ResultClarificationAIService.ClarifiedResult",
    "ResultClarificationAIService.TurnResult",
    "ResultClarificationAIService.displayContent",
    "ResultClarificationAIService.hardTimeoutTurn",
    "ResultClarificationAIService.immediateRCOGate",
    "ResultClarificationAIService.openingMessage",
    "ResultClarificationAIService.prepareForReview",
    "ResultClarificationAIService.rcoCompletionMessages",
    "ResultClarificationAIService.restoreRCOClarifiedState",
    "ResultClarificationAIService.syncPresentationFields",
  ],
  "TerritoryPlanningDeepDiagnosisPage.swift": [],
  "__migratedDeepDiagnosisDependencies": [
    "DeepDiagnosisAIService.ExtractedInsights",
    "DeepDiagnosisAIService.localFallbackReport",
    "DeepDiagnosisAIService.openingMessage",
  ],
  "TerritoryPlanningPositionAnalysisChatPage.swift": [],
  "__migratedPositionAnalysisDependencies": [
    "TerritoryPlanningPositionAnalysisAIService.openingMessage",
  ],
  "TerritoryPlanningQuickDirectionPage.swift": [],
  "__migratedQuickDirectionDependencies": [
    "QuickDirectionAIService.ExtractedInsights",
    "QuickDirectionAIService.localFallbackResult",
    "QuickDirectionAIService.maximumQuestionRounds",
    "QuickDirectionAIService.openingMessage",
  ],
  "TerritoryPlanningResultClarificationDeepPage.swift": [],
  "__migratedResultClarificationDependencies": [
    "ResultClarificationDeepAIService.maximumQuestionRounds",
    "ResultClarificationDeepAIService.openingMessage",
  ],
  "TerritoryPlanningSetSpecificGoalPage.swift": [
    "VerificationGoalAIService.AccuracyChoice",
    "VerificationGoalAIService.Result",
    "VerificationGoalAIService.TweakDimension",
  ],
  "__migratedSpecificGoalDependencies": [
    "TerritoryPlanningStepAIService.localSpecificGoalCandidates",
  ],
};

const directAIImplementationReferences = (source: string): string[] => {
  const references = source.matchAll(
    /\b([A-Za-z_]\w*(?:AIService|AIGenerator))\s*(?:\(\s*\)|\.\s*([A-Za-z_]\w*))/g,
  );
  return [...new Set(
    [...references].map((match) => `${match[1]}.${match[2] ?? "<construction>"}`),
  )].sort();
};

describe("Phase 0 Closure Gate 1 AI boundary", () => {
  it("provides one Application-owned capability, composition root, and terminal audit contract", () => {
    const capability = read(
      "mylifeos/mylifeos/Application/AI/ApplicationAICapability.swift",
    );
    const composition = read(
      "mylifeos/mylifeos/Application/AI/ApplicationAIComposition.swift",
    );

    expect(capability).toContain("final class ApplicationAICapability");
    expect(capability).toContain("struct ApplicationAIAuditEvent");
    expect(capability).toContain("let source:");
    expect(capability).toContain("let capability:");
    expect(capability).toContain("let status:");
    expect(composition).toContain("enum ApplicationAIComposition");
    expect(composition).toContain("static let live");
  });

  it("injects the Application capability at the product composition root", () => {
    const app = read("mylifeos/mylifeos/mylifeosApp.swift");
    expect(app).toContain(".environment(\\.applicationIntent, applicationCompositionRoot.intentRouter)");
    expect(app).not.toContain(".environment(\\.applicationAI");
    expect(app).toContain("ApplicationCompositionRoot.live()");
    expect(app).toContain(".environmentObject(applicationCompositionRoot)");
  });

  it("rejects every unclassified direct AI implementation reference in active Views", () => {
    for (const file of executionViews) {
      const source = read(`mylifeos/mylifeos/Views/${file}`);
      expect(directAIImplementationReferences(source), file).toEqual(
        [...(allowedPresentationDependencies[file] ?? [])].sort(),
      );
    }
    const intentRouter = read(
      "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift",
    );
    for (const [key, dependencies] of Object.entries(allowedPresentationDependencies)) {
      if (!key.startsWith("__migrated")) continue;
      for (const dependency of dependencies) {
        expect(intentRouter, dependency).toContain(dependency);
      }
    }
  });

  it("detects direct dependencies hidden by concurrency, callbacks, factories, aliases, or lazy state", () => {
    const hiddenForms = `
      DirectAIService.run()
      await AsyncAIService.run()
      Task { TaskAIService.run() }
      Task.detached { DetachedAIService.run() }
      callback { CallbackAIService.run() }
      let execute = AliasedAIService.run
      lazy var service = LazyAIService()
      let service = makeFactoryAIService()
    `;

    expect(directAIImplementationReferences(hiddenForms)).toEqual([
      "AliasedAIService.run",
      "AsyncAIService.run",
      "CallbackAIService.run",
      "DetachedAIService.run",
      "DirectAIService.run",
      "LazyAIService.<construction>",
      "TaskAIService.run",
      "makeFactoryAIService.<construction>",
    ]);
  });

  it("keeps all four Gates frozen after Phase 0 Final Freeze", () => {
    const registry = JSON.parse(
      read("docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
    );
    expect(registry.phase0Closure.gate2Status).toBe("complete_frozen");
    expect(registry.phase0Closure.gate3Status).toBe("complete_frozen");
    expect(registry.phase0Closure.gate4Status).toBe("complete_frozen");
    expect(registry.phase0Closure.ef0A4BProductionActivation).toBe(
      "not_authorized",
    );
    expect(registry.phase0Closure.phase075).toBe("not_complete");
    expect(registry.phase0Closure.phase0FinalFreeze).toBe("frozen_human_approved");
    expect(registry.phase0Closure.mvpDelivery.mvpT08).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT09).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT10).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT11).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT12).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT13).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT14).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT15).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT16).toBe("authorized_not_started");
    expect(registry.phase0Closure.mvpDelivery.mvpT17).toBe("not_authorized");
    expect(registry.phase0Closure.mvpDelivery.successorPolicy).toBe(
      "mvp_t16_only_no_mvp_t17_phase1_or_m7",
    );
    expect(registry.phase0Closure.allowedStep).toBe(
      "Product Integration and Necessary UI Closure — Consolidated Read-Only Admission Audit and Single Construction Package only",
    );
    expect(registry.phase0Closure.phase0FormalAcceptance.phase0FinalFreeze).toBe(
      "frozen_human_approved",
    );
    expect(registry.phase0Closure.phase0FormalAcceptance.phase05).toBe("not_authorized");
    expect(registry.phase0Closure.phase05Status).toBe("complete_frozen_green");
    expect(registry.phase0Closure.phase05IntegrationAcceptanceFinalFreeze).toMatchObject({
      authorizationStatus: "human_accepted",
      implementationStatus: "pass_human_accepted",
      finalFreeze: "frozen_human_approved",
      phase05: "complete_frozen_green",
    });
  });
});

describe("MVP-T13 AI error presentation exception", () => {
  it("does not expose provider, prompt or raw model diagnostics to SwiftUI", () => {
    const mapper = read("mylifeos/mylifeos/Application/Intent/ApplicationSafeErrorMapper.swift");
    const contract = read("mylifeos/mylifeos/Application/Intent/ApplicationViewStateContract.swift");
    expect(mapper).not.toContain("localizedDescription");
    expect(contract).not.toMatch(/prompt|provider|modelResponse|rawResponse/i);
    expect(contract).not.toMatch(/humanDecision|versionCommit/i);
  });
});

describe("MVP-T14 AI boundary preservation", () => {
  it("keeps production-flow migration free of a second AI entry", () => {
    const root = read("mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift");
    const router = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift");
    expect(root).toContain("intentRouter.productionFlowViewState");
    expect(router.match(/final class ApplicationIntentRouter/g)).toHaveLength(1);
    expect(router).not.toMatch(/ApplicationAIComposition\.live\(|\.environment\(\\\.applicationAI/);
  });
});
