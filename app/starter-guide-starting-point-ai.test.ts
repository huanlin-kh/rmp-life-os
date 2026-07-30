import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const servicePath = "mylifeos/mylifeos/Models/StartingPointAIService.swift";
const serviceSource = existsSync(servicePath) ? readFileSync(servicePath, "utf8") : "";
const homeSource = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");
const starterSource = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
const blueprintSource = readFileSync("mylifeos/mylifeos/Views/BlueprintPageLayout.swift", "utf8");
const storeSource = readFileSync("mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift", "utf8");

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

describe("starter guide starting point AI", () => {
  it("defines a dedicated Starting Point AI prompt that only locates and asks one evidence-based choice question", () => {
    expect(serviceSource).toContain("enum StartingPointAIPrompt");
    expect(serviceSource).toContain("RMP Life OS Starting Point AI");
    expect(serviceSource).toContain("找到真正的起点");
    expect(serviceSource).toContain("不要规划");
    expect(serviceSource).toContain("不要生成任务");
    expect(serviceSource).toContain("不要生成关卡");
    expect(serviceSource).toContain("二分定位");
    expect(serviceSource).toContain("一次只问一个问题");
    expect(serviceSource).toContain('"question"');
    expect(serviceSource).toContain('"options"');
    expect(serviceSource).toContain('"evidence"');
    expect(serviceSource).toContain('"currentPosition"');
  });

  it("calls the AI with the first AI decomposition, goal, completion time, and answer history", () => {
    expect(serviceSource).toContain("struct StartingPointAIService");
    expect(serviceSource).toContain("func start(");
    expect(serviceSource).toContain("decomposition: GoalDecomposition");
    expect(serviceSource).toContain("goal: String");
    expect(serviceSource).toContain("completionTime: String");
    expect(serviceSource).toContain("answers: [StartingPointAnswer]");
    expect(serviceSource).toContain("APIConfig.resolvedAPIKey(for: .blueprint)");
    expect(serviceSource).toContain("APIConfig.chatCompletionsURL(for: .blueprint)");
    expect(serviceSource).toContain("APIConfig.chatModel(for: .blueprint)");
    expect(serviceSource).toContain("GoalDecompositionAIInput");
  });

  it("routes active positioning through the Coordinator-backed planning flow", () => {
    const activeStarter = starterSource.slice(0, starterSource.indexOf("struct LegacyStarterGuidePage"));
    expect(activeStarter).toContain("PlanningMockFlowContainer(onTodayActionConfirmed: onRouteGenerated)");
    expect(homeSource).not.toContain("@State private var startingPointTurn: StartingPointTurn?");
    expect(homeSource).not.toContain("@State private var startingPointAnswers: [StartingPointAnswer] = []");
    expect(homeSource).not.toContain("startingPointQuestionDialog(width:");

    const completionBody = swiftFunctionBody(homeSource, "private func completeStarterGuideRouteGeneration()");
    expect(completionBody).toContain('openSecondaryPage(.blueprint, source: "starter_guide_completed")');
    expect(completionBody).not.toContain("startStarterGuideStartingPointAI()");
    expect(completionBody).not.toContain("starterGuidePositionEntryID = UUID()");
    expect(completionBody).not.toContain("ExpeditionBlueprintStore.shared");
  });

  it("does not render or submit a second Home-owned positioning questionnaire", () => {
    expect(homeSource).not.toContain("startingPointQuestionDialog");
    expect(homeSource).not.toContain("answerStartingPointQuestion");
    expect(homeSource).not.toContain("StartingPointAnswer(title:");
    expect(homeSource).not.toContain("StartingPointAIService().start(");
  });

  it("keeps legacy position storage guarded and unreachable from Home", () => {
    expect(storeSource).toContain("var startingPointPosition: StartingPointCurrentPosition?");
    expect(storeSource).toContain("func updateStartingPointPosition(");
    expect(storeSource).toContain('LegacyWriteRejection(operation: "updateStartingPointPosition", source: source)');
    expect(homeSource).not.toContain("finishStartingPointPositioning");
    expect(homeSource).not.toContain("updateStartingPointPosition");

    const entryBody = swiftFunctionBody(blueprintSource, "private func presentStarterGuidePositionEntryIfNeeded()");
    expect(entryBody).toContain("snapshot.startingPointPosition");
    expect(entryBody).toContain("draft.evidencePhaseLabel = position.currentMilestone");
    expect(entryBody).toContain("draft.positionEvidenceSummary = position.displaySummary");
    expect(entryBody).toContain("firstIndex(where: { $0.title == position.currentMilestone })");
  });
});
