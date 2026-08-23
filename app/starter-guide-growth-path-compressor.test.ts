import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const blueprintSource = readFileSync(
  "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift",
  "utf8",
);
const starterSource = readFileSync(
  "mylifeos/mylifeos/Views/StarterGuidePage.swift",
  "utf8",
);
const apiConfigSource = readFileSync(
  "mylifeos/mylifeos/Models/APIConfig.swift",
  "utf8",
);
const serviceSource = readFileSync(
  "mylifeos/mylifeos/Models/GrowthPathCompressorAIService.swift",
  "utf8",
);
const modelsSource = readFileSync(
  "mylifeos/mylifeos/Models/SummaryGrowthPathModels.swift",
  "utf8",
);
const architectSource = readFileSync(
  "mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift",
  "utf8",
);
const architectureModelsSource = readFileSync(
  "mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift",
  "utf8",
);

function swiftFunctionBody(source: string, signature: string) {
  const start = source.indexOf(signature);
  expect(start).toBeGreaterThanOrEqual(0);
  const open = source.indexOf("{", start);
  let depth = 0;
  for (let index = open; index < source.length; index += 1) {
    if (source[index] === "{") depth += 1;
    if (source[index] === "}") depth -= 1;
    if (depth === 0) return source.slice(open + 1, index);
  }
  throw new Error(`Could not extract Swift function body for ${signature}`);
}

describe("starter guide Growth Path Compressor integration", () => {
  it("uses the canonical Relay profile without a client provider fallback", () => {
    expect(apiConfigSource).toContain("case growthPath");
    expect(apiConfigSource).toContain('case .growthPath: return "growth-path"');
    expect(apiConfigSource).toContain("relayInterceptURL.absoluteString");
    expect(apiConfigSource).toContain('NSClassFromString("RMPRelayURLProtocol")');
    expect(apiConfigSource).not.toContain("API_KEY");
    expect(serviceSource).toContain("resolvedAPIKey(for: .growthPath)");
    expect(serviceSource).toContain("chatCompletionsURL(for: .growthPath)");
    expect(serviceSource).toContain("chatModel(for: .growthPath)");
  });

  it("requires dynamic goal-specific stages and strict evidence", () => {
    expect(architectSource).toContain("路径结构必须选择");
    expect(architectSource).toContain("最少 3 个，最多 8 个");
    expect(architectSource).toContain("具体、可观察");
    expect(architectureModelsSource).toContain("vagueEvidence");
    expect(modelsSource).toContain('"明确边界"');
    expect(modelsSource).toContain('"产出成果"');
    expect(modelsSource).toContain('"验收稳定"');
    expect(modelsSource).toContain("(2 ... 6).contains(node.title.count)");
    expect(modelsSource).toContain("(4 ... 18).contains(node.description.count)");
  });

  it("persists the validated summary path through one store entry", () => {
    expect(blueprintSource).toContain(
      "var summaryGrowthPath: SummaryGrowthPath?",
    );
    expect(blueprintSource).toContain("summaryGrowthPath: nil");

    const updateBody = swiftFunctionBody(
      blueprintSource,
      "func updateSummaryGrowthPath(",
    );
    expect(updateBody).toContain("snap.summaryGrowthPath = path");
    expect(updateBody).toContain("root.territories[source.rawValue] = snap");
    expect(updateBody).toContain("persist()");
  });

  it("derives the summary from the one authoritative architecture call", () => {
    const generationBody = swiftFunctionBody(
      starterSource,
      "private func generateAndReviewGoalPath(",
    );
    const acceptanceBody = swiftFunctionBody(
      starterSource,
      "private func acceptGoalPath(",
    );
    expect(generationBody).toContain("GoalPathArchitectAIService().generate(");
    expect(generationBody).toContain("GoalPathQualityGate().evaluate(");
    expect(acceptanceBody).toContain("LegacyGoalDecompositionAdapter.makeSummary(from: architecture)");
    expect(acceptanceBody).toContain("updateAcceptedGoalPathArchitecture(");
    expect(starterSource).not.toContain("GrowthPathCompressorAIService().compress(");
    expect(starterSource).not.toContain("GoalDecomposerAIService().decompose(");
  });

  it("passes the validated summary directly into route generation", () => {
    const acceptanceBody = swiftFunctionBody(
      starterSource,
      "private func acceptGoalPath(",
    );
    expect(acceptanceBody).toContain(
      "generatePathPlanningMap(summaryPath: summaryPath)",
    );

    const routeEntryBody = swiftFunctionBody(
      starterSource,
      "private func generatePathPlanningMap(",
    );
    expect(routeEntryBody).toContain(
      "generatePathPlanningMapWithAI(precomputedSummaryPath: summaryPath)",
    );

    const routeGenerationBody = swiftFunctionBody(
      starterSource,
      "private func generatePathPlanningMapWithAI(",
    );
    expect(routeGenerationBody).toContain(
      "precomputedSummaryPath ?? compressedGrowthPath",
    );
  });

  it("waits for a validated summary before presenting the generated route", () => {
    const generationBody = swiftFunctionBody(
      starterSource,
      "private func generatePathPlanningMapWithAI(",
    );
    expect(generationBody).toContain(
      "await waitForSummaryGrowthPathWithinBudget(startedAt: clickStartedAt)",
    );
    expect(generationBody).toContain("guard let summaryPath else");
    expect(generationBody).toContain("routePublishRequestID = nil");
    expect(generationBody).toContain("summaryPath: summaryPath");

    const presentationBody = swiftFunctionBody(
      starterSource,
      "private func presentGrowthPathConfirmation(",
    );
    expect(starterSource).toContain("summaryPath: SummaryGrowthPath");
    expect(presentationBody).toContain("growthPathSummary = summaryPath");
    expect(presentationBody).not.toContain("levels.map(\\.title)");
  });

  it("validates the architecture twice and projects its summary without another wait", () => {
    expect(architectSource).toContain("for attempt in 0 ..< 2");
    expect(architectSource).toContain("urlRequest.timeoutInterval = 12");

    const waitBody = swiftFunctionBody(
      starterSource,
      "private func waitForSummaryGrowthPathWithinBudget(",
    );
    expect(waitBody).toContain("return compressedGrowthPath");
    expect(waitBody).not.toContain("Task.sleep");
    expect(starterSource).not.toContain("startGrowthPathCompressorPrefetch(");
  });

  it("passes only Summary Growth Path into the confirmation view", () => {
    expect(starterSource).toContain(
      "summaryPath: growthPathSummary",
    );
    expect(starterSource).not.toContain(
      "levels: growthPathLevels",
    );
  });
});
