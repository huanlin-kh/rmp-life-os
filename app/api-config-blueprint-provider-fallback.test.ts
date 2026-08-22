import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const configSource = readFileSync("mylifeos/mylifeos/Models/APIConfig.swift", "utf8");
const decomposerSource = readFileSync(
  "mylifeos/mylifeos/Models/GoalDecomposerAIService.swift",
  "utf8",
);
const sopSource = readFileSync("mylifeos/mylifeos/Models/SOPAIService.swift", "utf8");

describe("Blueprint canonical Relay boundary", () => {
  it("routes every AI use case through the one client Relay entry", () => {
    expect(configSource).toContain('NSClassFromString("RMPRelayURLProtocol")');
    expect(configSource).toContain("configuration.protocolClasses = [relayProtocolClass]");
    expect(configSource).toContain("return relayInterceptURL.absoluteString");
    expect(configSource).toContain('preconditionFailure("Relay URL loading boundary is unavailable.")');
    expect(configSource).not.toContain("API_KEY");
    expect(configSource).not.toContain("api.deepseek.com");
    expect(configSource).not.toContain("api.openai.com");
  });

  it("keeps both starter-guide AI stages behind the shared APIConfig entry", () => {
    expect(decomposerSource).toContain("APIConfig.resolvedAPIKey(for: .blueprint)");
    expect(decomposerSource).toContain("APIConfig.chatCompletionsURL(for: .blueprint)");
    expect(decomposerSource).toContain("APIConfig.chatModel(for: .blueprint)");

    expect(sopSource).toContain("guard Self.apiKey(useCase: .blueprint) != nil else {");
    expect(sopSource).toContain("APIConfig.chatModel(for: .blueprint)");
    expect(sopSource).toContain("APIConfig.chatCompletionsURL(for: useCase)");
  });
});
