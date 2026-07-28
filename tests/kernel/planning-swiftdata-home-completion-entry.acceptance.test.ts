import { createHash } from "node:crypto";
import { readdirSync, readFileSync } from "node:fs";
import { join, relative, resolve } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();
const swiftRoot = resolve(root, "mylifeos/mylifeos");
const homePath = resolve(swiftRoot, "Views/HomeView.swift");
const starterPath = resolve(swiftRoot, "Views/StarterGuidePage.swift");

function swiftFiles(directory: string): string[] {
  return readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const path = join(directory, entry.name);
    if (entry.isDirectory()) return swiftFiles(path);
    return entry.isFile() && entry.name.endsWith(".swift") ? [path] : [];
  });
}

function functionBody(source: string, name: string): string {
  const declaration = new RegExp(`(?:private\\s+)?func\\s+${name}\\s*\\([^)]*\\)\\s*(?:async\\s*)?(?:throws\\s*)?(?:->[^\\{]+)?\\{`);
  const match = declaration.exec(source);
  expect(match, `missing function ${name}`).not.toBeNull();
  const opening = source.indexOf("{", match!.index);
  let depth = 0;
  for (let index = opening; index < source.length; index += 1) {
    if (source[index] === "{") depth += 1;
    if (source[index] === "}") {
      depth -= 1;
      if (depth === 0) return source.slice(opening + 1, index);
    }
  }
  throw new Error(`unclosed function ${name}`);
}

describe("Planning SwiftData Home completion entry", () => {
  test("active Starter completion closes the guide and navigates directly without legacy positioning", () => {
    const home = readFileSync(homePath, "utf8");
    const complete = functionBody(home, "completeStarterGuideRouteGeneration");

    expect(home).toContain("onRouteGenerated: completeStarterGuideRouteGeneration");
    expect(complete).toContain("hasSeenStarterGuide = true");
    expect(complete).toContain("showingStarterGuide = false");
    expect(complete).toMatch(/openSecondaryPage\s*\(\s*\.blueprint\s*,\s*source:\s*"starter_guide_completed"\s*\)/);
    expect(complete).not.toContain("startStarterGuideStartingPointAI");

    expect(home).not.toMatch(/pendingStarterGuidePositionEntryDialog/);
    expect(home).not.toMatch(/StartingPointAIService/);
    expect(home).not.toMatch(/finishStartingPointPositioning/);
    expect(home).not.toMatch(/updateStartingPointPosition\s*\([^)]*\.expedition/);
  });

  test("the active wrapper remains Coordinator-owned and the legacy body stays unreachable and byte-stable", () => {
    const starter = readFileSync(starterPath, "utf8");
    const legacyMarker = "struct LegacyStarterGuidePage: View";
    const legacyStart = starter.indexOf(legacyMarker);
    expect(legacyStart).toBeGreaterThan(0);

    const active = starter.slice(0, legacyStart);
    expect(active).toContain("PlanningMockFlowContainer(onTodayActionConfirmed: onRouteGenerated)");
    expect(active).not.toContain("ExpeditionBlueprintStore");

    const occurrences = swiftFiles(swiftRoot).flatMap((path) => {
      const source = readFileSync(path, "utf8");
      return [...source.matchAll(/\bLegacyStarterGuidePage\b/g)].map(() => relative(root, path));
    });
    expect(occurrences).toEqual(["mylifeos/mylifeos/Views/StarterGuidePage.swift"]);

    const legacyDigest = createHash("sha256").update(starter.slice(legacyStart)).digest("hex");
    expect(legacyDigest).toBe("58dfa860c3c2ca68c09e65805187de9087efd1e92c0c81a762974e46393abe4c");
  });
});
