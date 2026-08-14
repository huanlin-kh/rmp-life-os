import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const servicePath = "mylifeos/mylifeos/Models/StartingPointAIService.swift";
const serviceSource = existsSync(servicePath) ? readFileSync(servicePath, "utf8") : "";
const homeSource = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");
const blueprintSource = readFileSync("mylifeos/mylifeos/Views/BlueprintPageLayout.swift", "utf8");
const storeSource = readFileSync("mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift", "utf8");
const intentRouterSource = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift",
  "utf8",
);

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

  it("starts the AI question popup after route generation instead of jumping straight to the locate-position page", () => {
    expect(homeSource).toContain("@State private var startingPointTurn: StartingPointTurn?");
    expect(homeSource).toContain("@State private var startingPointAnswers: [StartingPointAnswer] = []");
    expect(homeSource).toContain("if startingPointTurn != nil || isStartingPointLoading");
    expect(homeSource).toContain("startingPointQuestionDialog(width: proxy.size.width, height: proxy.size.height)");

    const completionBody = swiftFunctionBody(homeSource, "private func completeStarterGuideRouteGeneration()");
    expect(completionBody).toContain("startStarterGuideStartingPointAI()");
    expect(completionBody).not.toContain("starterGuidePositionEntryID = UUID()");
    expect(completionBody).not.toContain('openSecondaryPage(.blueprint, source: "starter_guide_position_entry")');

    const startBody = swiftFunctionBody(homeSource, "private func startStarterGuideStartingPointAI()");
    expect(startBody).toContain("applicationIntent.startingPointContext()");
    expect(startBody).not.toContain("ExpeditionBlueprintStore.shared");
    expect(intentRouterSource).toContain("let snapshot = ExpeditionBlueprintStore.shared.snapshot(for: .expedition)");
    expect(intentRouterSource).toContain("guard let decomposition = snapshot.goalDecomposition");
    expect(startBody).toContain("applicationIntent.startPositioning(");
    expect(startBody).not.toContain("applicationAI.startPositioning(");
    expect(startBody).not.toContain("StartingPointAIService().start(");
    expect(startBody).toContain("completionTime: completionTime");
    expect(intentRouterSource).toContain('return (decomposition, snapshot.ultimateGoal, snapshot.dailyTimeInvestment ?? "")');
  });

  it("renders selectable options and sends the selected title plus evidence back to the Starting Point AI", () => {
    const dialogBody = swiftFunctionBody(homeSource, "private func startingPointQuestionDialog(width: CGFloat, height: CGFloat) -> some View");
    expect(dialogBody).toContain("turn.question");
    expect(dialogBody).toContain("ForEach(Array(turn.options.enumerated())");
    expect(dialogBody).toContain("Text(option.title)");
    expect(dialogBody).toContain("Text(option.evidence)");
    expect(dialogBody).toContain("answerStartingPointQuestion(option)");

    const answerBody = swiftFunctionBody(homeSource, "private func answerStartingPointQuestion(_ option: StartingPointOption)");
    expect(answerBody).toContain("StartingPointAnswer(title: option.title, evidence: option.evidence)");
    expect(answerBody).toContain("answers: startingPointAnswers");
    expect(answerBody).toContain("applicationIntent.startPositioning(");
    expect(answerBody).not.toContain("applicationAI.startPositioning(");
    expect(answerBody).not.toContain("StartingPointAIService().start(");
  });

  it("persists the final current position so the blueprint flow uses the located start instead of asking again", () => {
    expect(storeSource).toContain("var startingPointPosition: StartingPointCurrentPosition?");
    expect(storeSource).toContain("func updateStartingPointPosition(");

    const finalBody = swiftFunctionBody(homeSource, "private func finishStartingPointPositioning(_ position: StartingPointCurrentPosition)");
    expect(finalBody).toContain("applicationIntent.commitStartingPointPosition(position)");
    expect(finalBody).not.toContain("ExpeditionBlueprintStore.shared");
    expect(intentRouterSource).toContain("ExpeditionBlueprintStore.shared.updateStartingPointPosition(position, for: .expedition)");
    expect(finalBody).toContain("starterGuidePositionEntryID = UUID()");
    expect(finalBody).toContain('openSecondaryPage(.blueprint, source: "starter_guide_position_entry_ai_located")');

    const entryBody = swiftFunctionBody(blueprintSource, "private func presentStarterGuidePositionEntryIfNeeded()");
    expect(entryBody).toContain("snapshot.startingPointPosition");
    expect(entryBody).toContain("draft.evidencePhaseLabel = position.currentMilestone");
    expect(entryBody).toContain("draft.positionEvidenceSummary = position.displaySummary");
    expect(entryBody).toContain("firstIndex(where: { $0.title == position.currentMilestone })");
  });
});
