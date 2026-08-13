import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T06 Application entry integration", () => {
  test("defines typed commands, read snapshots, and fail-closed authorization", () => {
    const source = readFileSync("mylifeos/mylifeos/Application/Legacy/LegacyRuntimeBoundary.swift", "utf8");
    expect(source).toContain("enum LegacyRuntimeCommand");
    expect(source).toContain("struct LegacyRuntimeSnapshot");
    expect(source).toContain("static func send(");
    expect(source).toContain("static func authorizeLegacyWrite(");
    expect(source).toContain("throw LegacyRuntimeBoundaryError.unknownKey");
    expect(source).not.toMatch(/import SwiftUI|SwiftData|PlanningCoordinator|AIService/);
  });
});
