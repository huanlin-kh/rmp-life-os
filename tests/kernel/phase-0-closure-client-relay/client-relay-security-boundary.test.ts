import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const authority = readFileSync("mylifeos/mylifeos/Infrastructure/Relay/RelaySessionAuthority.swift", "utf8");
const protocol = readFileSync("mylifeos/mylifeos/Infrastructure/Relay/RelayURLProtocol.swift", "utf8");
const config = readFileSync("mylifeos/mylifeos/Models/APIConfig.swift", "utf8");

describe("client relay security boundary", () => {
  it("keeps provider credentials and endpoints out of the client", () => {
    for (const forbidden of ["DEEPSEEK_API_KEY", "OPENAI_API_KEY", "NANPOWAN_API_KEY", "api.deepseek.com", "api.openai.com"]) {
      expect(config).not.toContain(forbidden);
      expect(authority).not.toContain(forbidden);
    }
    expect(authority).toContain("accessToken");
    expect(authority).toContain("publishableKey");
  });

  it("validates or generates one UUID correlation identity before forwarding", () => {
    expect(protocol).toContain("UUID(uuidString:");
    expect(protocol).toContain("UUID().uuidString.lowercased()");
    expect(protocol).toContain('setValue(correlationID, forHTTPHeaderField: "x-correlation-id")');
  });
});
