import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const configSource = readFileSync("mylifeos/mylifeos/Models/APIConfig.swift", "utf8");
const decomposerSource = readFileSync(
  "mylifeos/mylifeos/Models/GoalDecomposerAIService.swift",
  "utf8",
);
const sopSource = readFileSync("mylifeos/mylifeos/Models/SOPAIService.swift", "utf8");

describe("Blueprint AI provider fallback", () => {
  it("uses the relay when configured and DeepSeek when a standalone app has no relay key", () => {
    expect(configSource).toMatch(
      /case \.blueprint:\s*return resolvedOpenAIAPIKey\(\) == nil \? \.deepSeek : \.openAI/,
    );
    expect(configSource).toContain("case .research: return .openAI");
    expect(configSource).toContain("case .general: return .deepSeek");
  });

  it("keeps both starter-guide AI stages behind the shared Blueprint resolver", () => {
    expect(decomposerSource).toContain("APIConfig.resolvedAPIKey(for: .blueprint)");
    expect(decomposerSource).toContain("APIConfig.chatCompletionsURL(for: .blueprint)");
    expect(decomposerSource).toContain("APIConfig.chatModel(for: .blueprint)");

    expect(sopSource).toContain("guard Self.apiKey(useCase: .blueprint) != nil else {");
    expect(sopSource).toContain("APIConfig.chatModel(for: .blueprint)");
    expect(sopSource).toContain("APIConfig.chatCompletionsURL(for: useCase)");
  });
});
