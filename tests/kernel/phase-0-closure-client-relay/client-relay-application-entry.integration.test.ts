import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const config = readFileSync("mylifeos/mylifeos/Models/APIConfig.swift", "utf8");
const adapter = readFileSync("mylifeos/mylifeos/Infrastructure/Relay/RelayRequestAdapter.swift", "utf8");

describe("single application AI entry reaches Relay", () => {
  it("installs one URL loading boundary while preserving the existing APIConfig entry", () => {
    expect(config).toContain("configuration.protocolClasses = [RelayURLProtocol.self]");
    expect(config).toContain("static let aiURLSession");
    expect(config).toContain("chatCompletionsURL(for useCase: AIUseCase)");
    expect(config).toContain("return RelayURLProtocol.interceptURL.absoluteString");
  });

  it("adapts only a structured legacy request and validates the Relay result", () => {
    expect(adapter).toContain("func makeRelayRequest");
    expect(adapter).toContain("JSONDecoder().decode");
    expect(adapter).toContain("func makeLegacyResponse");
    expect(adapter).toContain("RelaySafeErrorCode");
  });
});
