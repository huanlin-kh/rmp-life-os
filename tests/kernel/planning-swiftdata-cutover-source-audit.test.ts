import { readdirSync, readFileSync } from "node:fs";
import { join, relative, resolve } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();
const swiftRoot = resolve(root, "mylifeos/mylifeos");

const exactProductScope = [
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowDependencies.swift",
  "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift",
  "mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift",
  "mylifeos/mylifeos/Models/TerritoryPlanningBlueprintBridge.swift",
  "mylifeos/mylifeos/Views/HomeView.swift",
  "mylifeos/mylifeos/Views/StarterGuidePage.swift",
  "mylifeos/mylifeos/Views/InsightPageLayout.swift",
  "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift",
  "mylifeos/mylifeos/Views/BlueprintPageLayout.swift",
  "mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift",
  "mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift",
] as const;

const mutators = [
  "updateDisplayName",
  "updatePlan",
  "updateGoalDecomposition",
  "updateGoalPathArchitecture",
  "updateAcceptedGoalPathArchitecture",
  "updateSummaryGrowthPath",
  "updateStartingPointPosition",
  "updateGoalResearchContext",
  "updateQuickDirectionJSON",
  "updateStrategicDiagnosisJSON",
  "updateRawBlueprintPlanJSON",
  "replaceChat",
  "appendChat",
  "replaceChatMessageContent",
  "setGeneratedLevels",
  "appendAdaptiveFeedback",
  "appendRouteGenerationAuditLog",
  "removeTerritory",
] as const;

type Classification =
  | "formal Planning Command migration"
  | "non-authoritative legacy projection"
  | "read-only-after-cutover UI";

const reviewedReachableWriters: Record<
  string,
  { expectedCalls: number; classification: Classification; evidence: string }
> = {
  "mylifeos/mylifeos/Views/BlueprintPageLayout.swift": {
    expectedCalls: 32,
    classification: "read-only-after-cutover UI",
    evidence: "creation, rename, delete, planning/chat, generation, feedback, and level editors",
  },
  "mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift": {
    expectedCalls: 15,
    classification: "read-only-after-cutover UI",
    evidence: "level/step edits, AI callbacks, chat extraction, bootstrap, and disappearance persistence",
  },
  "mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift": {
    expectedCalls: 1,
    classification: "read-only-after-cutover UI",
    evidence: "stop onAppear/onChange and Action-to-blueprint reverse synchronization",
  },
  "mylifeos/mylifeos/Models/TerritoryPlanningBlueprintBridge.swift": {
    expectedCalls: 2,
    classification: "read-only-after-cutover UI",
    evidence: "reject bridge-mediated expedition writes while retaining non-expedition behavior",
  },
};

const projectionClassification: Classification = "non-authoritative legacy projection";

const approvedStoreReceivers: Record<string, readonly string[]> = {
  "mylifeos/mylifeos/Views/StarterGuidePage.swift": ["ExpeditionBlueprintStore.shared", "store"],
  "mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift": ["store"],
  "mylifeos/mylifeos/Views/BlueprintPageLayout.swift": ["expeditionBlueprint", "blueprintStore"],
  "mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift": ["blueprintStore"],
  "mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift": ["blueprintStore"],
  "mylifeos/mylifeos/Models/TerritoryPlanningBlueprintBridge.swift": ["store"],
};

function swiftFiles(directory: string): string[] {
  return readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const path = join(directory, entry.name);
    if (entry.isDirectory()) return swiftFiles(path);
    return entry.isFile() && entry.name.endsWith(".swift") ? [path] : [];
  });
}

function callCount(source: string): number {
  return storeReferences(source).filter((reference) => reference.isCall).length;
}

function repoPath(path: string): string {
  return relative(root, path);
}

function escapeRegExp(value: string): string {
  return value.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function sanitizeSwiftLexically(source: string): string {
  const output = [...source];
  const blank = (index: number) => {
    if (output[index] !== "\n" && output[index] !== "\r") output[index] = " ";
  };
  const stringOpener = (index: number): { hashCount: number; quoteLength: 1 | 3 } | null => {
    let hashCount = 0;
    while (source[index + hashCount] === "#") hashCount += 1;
    const quoteIndex = index + hashCount;
    if (source.startsWith('"""', quoteIndex)) return { hashCount, quoteLength: 3 };
    if (source[quoteIndex] === '"') return { hashCount, quoteLength: 1 };
    return null;
  };
  const scanBlockComment = (start: number): number => {
    let index = start;
    let depth = 0;
    while (index < source.length) {
      if (source.startsWith("/*", index)) {
        blank(index++);
        blank(index++);
        depth += 1;
      } else if (source.startsWith("*/", index)) {
        blank(index++);
        blank(index++);
        depth -= 1;
        if (depth === 0) return index;
      } else {
        blank(index++);
      }
    }
    return index;
  };
  const scanString = (
    start: number,
    opener: { hashCount: number; quoteLength: 1 | 3 },
  ): number => {
    const openerLength = opener.hashCount + opener.quoteLength;
    for (let offset = 0; offset < openerLength; offset += 1) blank(start + offset);
    let index = start + openerLength;
    const closing = '"'.repeat(opener.quoteLength) + "#".repeat(opener.hashCount);
    const interpolationPrefix = "\\" + "#".repeat(opener.hashCount) + "(";
    while (index < source.length) {
      if (source.startsWith(closing, index)) {
        for (let offset = 0; offset < closing.length; offset += 1) blank(index + offset);
        return index + closing.length;
      }
      if (source.startsWith(interpolationPrefix, index)) {
        for (let offset = 0; offset < 1 + opener.hashCount; offset += 1) blank(index + offset);
        index += interpolationPrefix.length;
        index = scanCode(index, true);
        continue;
      }
      const escapePrefix = "\\" + "#".repeat(opener.hashCount);
      if (source.startsWith(escapePrefix, index)) {
        for (let offset = 0; offset < escapePrefix.length; offset += 1) blank(index + offset);
        index += escapePrefix.length;
        if (index < source.length) blank(index++);
        continue;
      }
      blank(index++);
    }
    return index;
  };
  const scanCode = (start: number, stopAtClosingParenthesis: boolean): number => {
    let index = start;
    let nestedParentheses = 0;
    while (index < source.length) {
      if (source.startsWith("//", index)) {
        while (index < source.length && source[index] !== "\n") blank(index++);
        continue;
      }
      if (source.startsWith("/*", index)) {
        index = scanBlockComment(index);
        continue;
      }
      const opener = stringOpener(index);
      if (opener) {
        index = scanString(index, opener);
        continue;
      }
      if (source[index] === "(") {
        nestedParentheses += 1;
        index += 1;
        continue;
      }
      if (source[index] === ")" && stopAtClosingParenthesis) {
        if (nestedParentheses === 0) return index + 1;
        nestedParentheses -= 1;
        index += 1;
        continue;
      }
      index += 1;
    }
    return index;
  };

  scanCode(0, false);
  return output.join("");
}

type StoreReference = {
  receiver: string;
  method: (typeof mutators)[number];
  isCall: boolean;
  index: number;
};

function storeReferences(source: string): StoreReference[] {
  const sanitized = sanitizeSwiftLexically(source);
  const pattern = new RegExp(
    `(ExpeditionBlueprintStore\\s*\\.\\s*shared|[A-Za-z_]\\w*)\\s*\\.\\s*(${mutators.join("|")})\\b`,
    "g",
  );
  return [...sanitized.matchAll(pattern)].map((match) => {
    const end = (match.index ?? 0) + match[0].length;
    return {
      receiver: match[1].replace(/\\s+/g, ""),
      method: match[2] as StoreReference["method"],
      isCall: sanitized.slice(end).trimStart().startsWith("("),
      index: match.index ?? 0,
    };
  });
}

function mutatorTokenCount(source: string): number {
  const sanitized = sanitizeSwiftLexically(source);
  return [...sanitized.matchAll(new RegExp(`\\b(${mutators.join("|")})\\b`, "g"))].length;
}

type SwiftFunction = { name: string; body: string; start: number; end: number };

function braceBody(source: string, declarationPattern: RegExp): string {
  const sanitized = sanitizeSwiftLexically(source);
  const match = declarationPattern.exec(sanitized);
  expect(match, `missing declaration ${declarationPattern}`).not.toBeNull();
  const opening = sanitized.indexOf("{", match!.index + match![0].length);
  expect(opening, `missing body for ${declarationPattern}`).toBeGreaterThanOrEqual(0);
  let depth = 0;
  for (let index = opening; index < sanitized.length; index += 1) {
    if (sanitized[index] === "{") depth += 1;
    if (sanitized[index] === "}") {
      depth -= 1;
      if (depth === 0) return sanitized.slice(opening + 1, index);
    }
  }
  throw new Error(`unclosed body for ${declarationPattern}`);
}

function swiftFunctions(source: string): SwiftFunction[] {
  const sanitized = sanitizeSwiftLexically(source);
  const declaration = /(?:^|\n)[ \t]*(?:(?:@\w+(?:\([^\n]*\))?)[ \t\n]*)*(?:(?:public|internal|private|fileprivate|open|final|static|class|nonisolated(?:\([^)]*\))?|override|mutating|nonmutating|convenience|required|distributed|package)[ \t]+)*func[ \t]+([A-Za-z_]\w*)[ \t]*\(/gm;
  const functions: SwiftFunction[] = [];
  for (const match of sanitized.matchAll(declaration)) {
    const opening = sanitized.indexOf("{", (match.index ?? 0) + match[0].length);
    if (opening < 0) continue;
    let depth = 0;
    for (let index = opening; index < sanitized.length; index += 1) {
      if (sanitized[index] === "{") depth += 1;
      if (sanitized[index] === "}") {
        depth -= 1;
        if (depth === 0) {
          functions.push({
            name: match[1],
            body: sanitized.slice(opening + 1, index),
            start: match.index ?? 0,
            end: index + 1,
          });
          break;
        }
      }
    }
  }
  return functions;
}

function functionBodies(source: string, name: string): string[] {
  return swiftFunctions(source).filter((item) => item.name === name).map((item) => item.body);
}

function functionCallCount(source: string, name: string): number {
  return functionBodies(source, name).reduce((total, body) => total + callCount(body), 0);
}

describe("Planning SwiftData cutover source audit", () => {
  test("lexical scan ignores comments and ordinary or multiline string contents", () => {
    const fixture = `
      store.updatePlan(ultimateGoal: goal, pathMilestones: [], for: source)
      // store.removeTerritory(for: source)
      /* store.setGeneratedLevels([], for: source) */
      let ordinary = "LegacyStarterGuidePage store.appendChat(message, for: source)"
      let multiline = """
        LegacyStarterGuidePage
        store.updateDisplayName("ignored", for: source)
      """
      let executable = "\\(store.updatePlan(ultimateGoal: goal, pathMilestones: [], for: source))"
      let legacyConstruction = "\\(LegacyStarterGuidePage(onRouteGenerated: callback))"
      let rawExecutable = #"prefix \\#(store.removeTerritory(for: source))"#
      let nested = "\\(condition ? store.setGeneratedLevels(makeLevels(foo(bar)), for: source) : "\\(store.appendChat(message, for: source))")"
    `;
    const sanitized = sanitizeSwiftLexically(fixture);
    expect(callCount(sanitized)).toBe(5);
    expect(sanitized.match(/\bLegacyStarterGuidePage\b/g)).toHaveLength(1);
  });

  test("brace-aware function extraction supports attributes and access or concurrency modifiers", () => {
    const fixture = `
      @MainActor
      public nonisolated static func attributed(value: String) {
        let fake = "} func decoy() {"
        if value.isEmpty { return }
      }
      @available(iOS 17, *)
      fileprivate mutating func second() {
        /* } */ store.updatePlan(ultimateGoal: goal, pathMilestones: [], for: source)
      }
    `;
    expect(swiftFunctions(fixture).map((item) => item.name)).toEqual(["attributed", "second"]);
    expect(functionCallCount(fixture, "second")).toBe(1);
  });

  test("ExpeditionBlueprintStore mutator vocabulary is the reviewed exact set", () => {
    const source = readFileSync(
      resolve(root, "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift"),
      "utf8",
    );
    const storeBody = braceBody(source, /final\s+class\s+ExpeditionBlueprintStore\s*:\s*ObservableObject/);
    const declaredFunctions = swiftFunctions(storeBody).map((item) => item.name);
    const knownNonMutators = new Set([
      "snapshot",
      "displayName",
      "recentAdaptiveFeedbackSignals",
      "persist",
    ]);
    const declaredMutators = declaredFunctions.filter((name) => !knownNonMutators.has(name));

    expect(declaredFunctions).toEqual([
      "snapshot",
      "displayName",
      ...mutators.slice(0, 16),
      "recentAdaptiveFeedbackSignals",
      ...mutators.slice(16),
      "persist",
    ]);
    expect(declaredMutators).toEqual(mutators);
  });

  test("all reachable legacy writer files remain inside the frozen Roadmap allowlist", () => {
    const roadmap = readFileSync(resolve(root, "docs/RMP-Roadmap.md"), "utf8");
    const review = readFileSync(
      resolve(root, "docs/PlanningCoordinatorCutoverExceptionArchitectureReview.md"),
      "utf8",
    );
    const scopeBlock = roadmap.match(
      /## Freeze Exception: CBP2-EX1[\s\S]*?^Scope:\n([\s\S]*?)^Restrictions:/m,
    )?.[1] ?? "";
    const roadmapScope = [...scopeBlock.matchAll(/^- (.+)$/gm)].map((match) => match[1]);
    expect(exactProductScope.every((path) => roadmapScope.includes(path))).toBe(true);
    expect(roadmap).toContain(
      "- mylifeos/mylifeos/Views/StarterGuidePage.swift::struct-StarterGuidePage-only",
    );
    expect(roadmap).toContain(
      "- mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift::preloaded-resume-seam-only",
    );
    const reviewScopeBlock = review.match(
      /## Exact Allowed Scope\n([\s\S]*?)\n## Required Guard/,
    )?.[1] ?? "";
    const reviewProductScope = [...reviewScopeBlock.matchAll(/^- `([^`]+\.swift)`/gm)].map(
      (match) => match[1],
    );
    expect(reviewProductScope).toEqual(exactProductScope);
    expect(reviewScopeBlock).toContain(
      "`mylifeos/mylifeos/Views/StarterGuidePage.swift` (active wrapper or callback signature only; the `LegacyStarterGuidePage` body remains unchanged)",
    );

    const discovered = Object.fromEntries(
      swiftFiles(swiftRoot)
        .map((path) => {
          const relativePath = repoPath(path);
          const source = readFileSync(path, "utf8");
          const references = storeReferences(source);
          const declarationCount = relativePath === "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift"
            ? mutators.length
            : 0;
          expect(
            mutatorTokenCount(source),
            `${relativePath} contains an unclassified mutator token`,
          ).toBe(references.length + declarationCount);
          expect(
            references.filter((reference) => !reference.isCall),
            `${relativePath} contains an unclassified Store method reference or alias`,
          ).toEqual([]);
          if (references.length > 0) {
            expect(approvedStoreReceivers[relativePath], `${relativePath} has no approved Store receiver list`).toBeDefined();
            expect(
              references.every((reference) => approvedStoreReceivers[relativePath].includes(reference.receiver)),
              `${relativePath} contains an unapproved Store receiver`,
            ).toBe(true);
          }
          return [relativePath, references.length] as const;
        })
        .filter(([, count]) => count > 0),
    );

    const starterPath = "mylifeos/mylifeos/Views/StarterGuidePage.swift";
    const starter = readFileSync(resolve(root, starterPath), "utf8");
    const legacyStart = starter.indexOf("struct LegacyStarterGuidePage: View");
    expect(legacyStart).toBeGreaterThan(0);
    expect(starter.slice(0, legacyStart)).not.toMatch(
      new RegExp(`\\.(${mutators.join("|")})\\s*\\(`),
    );
    expect(callCount(starter.slice(legacyStart))).toBe(7);

    delete discovered[starterPath];
    const insightPath = "mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift";
    const insight = readFileSync(resolve(root, insightPath), "utf8");
    const insightDecision = functionBodies(insight, "openDecision")[0];
    expect(storeReferences(insightDecision).map((item) => item.method)).toEqual([
      "updateDisplayName",
      "updatePlan",
      "setGeneratedLevels",
    ]);
    expect(insightDecision).toMatch(
      /guard\s+source\s*!=\s*\.expedition\s+else\s*\{\s*return\s+\.openCoordinator\s*\}/,
    );
    expect(insightDecision.indexOf("guard source != .expedition")).toBeLessThan(
      insightDecision.indexOf("store.updateDisplayName"),
    );
    delete discovered[insightPath];
    expect(Object.keys(discovered).every((path) => roadmapScope.includes(path))).toBe(true);
    expect(Object.values(discovered).reduce((total, count) => total + count, 0)).toBe(50);
    expect(discovered).toEqual(
      Object.fromEntries(
        Object.entries(reviewedReachableWriters).map(([path, item]) => [
          path,
          item.expectedCalls,
        ]),
      ),
    );
  });

  test("every approved Store receiver is bound to the reviewed shared instance or typed bridge input", () => {
    const source = (path: string) => sanitizeSwiftLexically(readFileSync(resolve(root, path), "utf8"));
    const starter = source("mylifeos/mylifeos/Views/StarterGuidePage.swift");
    const insight = source("mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift");
    const blueprint = source("mylifeos/mylifeos/Views/BlueprintPageLayout.swift");
    const dragon = source("mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift");
    const levelRoute = source("mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift");
    const bridge = source("mylifeos/mylifeos/Models/TerritoryPlanningBlueprintBridge.swift");

    expect(starter).toMatch(/let\s+store\s*=\s*ExpeditionBlueprintStore\s*\.\s*shared/);
    expect(insight).toMatch(/let\s+store\s*=\s*ExpeditionBlueprintStore\s*\.\s*shared/);
    expect(blueprint).toMatch(
      /@ObservedObject\s+private\s+var\s+expeditionBlueprint\s*=\s*ExpeditionBlueprintStore\s*\.\s*shared/,
    );
    expect(blueprint.match(/@ObservedObject\s+(?:private\s+)?var\s+blueprintStore\s*:\s*ExpeditionBlueprintStore|@ObservedObject\s+private\s+var\s+blueprintStore\s*=\s*ExpeditionBlueprintStore\s*\.\s*shared/g)).toHaveLength(3);
    expect(dragon.match(/@ObservedObject\s+private\s+var\s+blueprintStore\s*=\s*ExpeditionBlueprintStore\s*\.\s*shared/g)).toHaveLength(3);
    expect(levelRoute).toMatch(
      /@ObservedObject\s+private\s+var\s+blueprintStore\s*=\s*ExpeditionBlueprintStore\s*\.\s*shared/,
    );
    expect(functionBodies(bridge, "applyPreview")[0]).toBeDefined();
    expect(bridge).toMatch(/to\s+store\s*:\s*ExpeditionBlueprintStore/);
  });

  test("LegacyStarterGuidePage is unreachable while the active wrapper uses Coordinator flow", () => {
    const occurrences = swiftFiles(swiftRoot).flatMap((path) => {
      const sanitized = sanitizeSwiftLexically(readFileSync(path, "utf8"));
      return [...sanitized.matchAll(/\bLegacyStarterGuidePage\b/g)].map((match) => ({
        path: repoPath(path),
        index: match.index,
      }));
    });
    expect(occurrences).toEqual([
      {
        path: "mylifeos/mylifeos/Views/StarterGuidePage.swift",
        index: expect.any(Number),
      },
    ]);

    const source = readFileSync(resolve(root, occurrences[0].path), "utf8");
    const sanitized = sanitizeSwiftLexically(source);
    expect(sanitized.slice((occurrences[0].index ?? 0) - 7, occurrences[0].index)).toBe("struct ");
    const activeBody = braceBody(source, /struct\s+StarterGuidePage\s*:\s*View/);
    expect(activeBody).toContain("PlanningMockFlowContainer(onTodayActionConfirmed: onRouteGenerated)");
    expect(callCount(activeBody)).toBe(0);
  });

  test("brace-aware evidence closes Home while identifying every still-open cutover path", () => {
    const coordinator = readFileSync(
      resolve(root, "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift"),
      "utf8",
    );
    const home = readFileSync(resolve(root, "mylifeos/mylifeos/Views/HomeView.swift"), "utf8");
    const insight = readFileSync(
      resolve(root, "mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift"),
      "utf8",
    );
    const insightEntry = readFileSync(
      resolve(root, "mylifeos/mylifeos/Views/InsightPageLayout.swift"),
      "utf8",
    );
    const blueprint = readFileSync(
      resolve(root, "mylifeos/mylifeos/Views/BlueprintPageLayout.swift"),
      "utf8",
    );
    const dragon = readFileSync(
      resolve(root, "mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift"),
      "utf8",
    );
    const levelRoute = readFileSync(
      resolve(root, "mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift"),
      "utf8",
    );
    const territoryBridge = readFileSync(
      resolve(root, "mylifeos/mylifeos/Models/TerritoryPlanningBlueprintBridge.swift"),
      "utf8",
    );

    const factoryBodies = functionBodies(coordinator, "makeDefaultMockFlow");
    expect(factoryBodies).toHaveLength(1);
    expect(factoryBodies[0]).toContain("PlanningPersistenceProductionComposition.makeRepository()");
    expect(factoryBodies[0]).not.toMatch(/repository\s*:\s*PlanningFileRepository\s*\(\s*\)/);

    expect(functionBodies(home, "completeStarterGuideRouteGeneration")).toHaveLength(1);
    expect(functionBodies(home, "completeStarterGuideRouteGeneration")[0]).toMatch(
      /openSecondaryPage\s*\(\s*\.blueprint\s*,\s*source:/,
    );
    expect(home).toContain('openSecondaryPage(.blueprint, source: "starter_guide_completed")');
    expect(functionBodies(home, "startStarterGuideStartingPointAI")).toEqual([]);
    expect(functionBodies(home, "finishStartingPointPositioning")).toEqual([]);
    expect(storeReferences(home)).toEqual([]);

    expect(functionBodies(insightEntry, "goalPlanResultScreen")[0]).toContain(
      "InsightGoalBlueprintBridge.openDecision(",
    );
    expect(functionBodies(insightEntry, "goalPlanResultScreen")[0]).toMatch(
      /case\s+\.openCoordinator:\s*openPlanningGoalEntry\s*\(\s*\)/,
    );
    const insightDecision = functionBodies(insight, "openDecision")[0];
    expect(storeReferences(insightDecision).map((item) => item.method)).toEqual([
      "updateDisplayName",
      "updatePlan",
      "setGeneratedLevels",
    ]);
    expect(insightDecision).toMatch(
      /guard\s+source\s*!=\s*\.expedition\s+else\s*\{\s*return\s+\.openCoordinator\s*\}/,
    );
    expect(functionBodies(insightEntry, "planningGoalEntryScreen")[0]).toContain(
      "PlanningMockFlowContainer(",
    );
    expect(functionBodies(insightEntry, "openPlanningGoalEntry")[0]).toContain(
      "await coordinator.resumeLatest()",
    );
    expect(functionBodies(insight, "resolveSource")[0]).toContain("?? .expedition");
    expect(sanitizeSwiftLexically(insight)).toMatch(/slotSources\s*:[\s\S]*?\.expedition/);

    const blueprintFunctionInventory: Record<string, number> = {
      beginCreateTerritory: 1,
      bootstrapZeroTerritoryIfNeeded: 1,
      applyUnlockEmptyTerritoryMigrationIfNeeded: 1,
      deleteTerritory: 1,
      persistDirectionAnalysesToPendingSource: 3,
      commitCreateTerritoryFromPlanningDraft: 5,
      send: 6,
      extractPlan: 1,
      saveTerritoryInfo: 2,
      generateLevelsFromConversation: 3,
      regenerateFollowingLevels: 2,
      handleStageFeedback: 1,
      clearGeneratedLevelsForCurrentTerritory: 1,
      appendManualLevel: 1,
      commitEditLevel: 1,
      deleteLevel: 1,
    };
    for (const [name, count] of Object.entries(blueprintFunctionInventory)) {
      expect(functionCallCount(blueprint, name), `Blueprint writer function ${name}`).toBe(count);
    }
    const blueprintCallsInFunctions = Object.entries(blueprintFunctionInventory).reduce(
      (total, [, count]) => total + count,
      0,
    );
    expect(blueprintCallsInFunctions).toBe(31);
    expect(callCount(blueprint) - blueprintCallsInFunctions).toBe(1);
    expect(sanitizeSwiftLexically(blueprint)).toMatch(
      /\.alert\s*\([^)]*isPresented:\s*\$showRenameDialog[\s\S]*?expeditionBlueprint\s*\.\s*updateDisplayName/,
    );
    expect(sanitizeSwiftLexically(blueprint)).toContain(
      ".onAppear(perform: bootstrapZeroTerritoryIfNeeded)",
    );
    expect(sanitizeSwiftLexically(blueprint)).toContain(
      ".onAppear(perform: applyUnlockEmptyTerritoryMigrationIfNeeded)",
    );
    expect(blueprint).toMatch(/private func generateLevelsFromConversation\([^)]*\) async/);
    expect(blueprint).toMatch(/private func regenerateFollowingLevels\([^)]*\) async/);
    expect(functionBodies(blueprint, "generateLevelsFromConversation")[0]).toMatch(
      /await\s+ai\s*\.\s*expeditionGenerateLevels[\s\S]*?onAuditLog\s*:/,
    );

    const dragonFunctionInventory: Record<string, number> = {
      saveLevelOpsSheet: 1,
      applyStepsEdit: 1,
      applyLevelRename: 1,
      confirmDeletePendingLevel: 1,
      reloadFromStore: 1,
      applyGeneratedLevels: 1,
      persistStagedLevelsToStore: 1,
      send: 6,
      extractPlan: 1,
    };
    for (const [name, count] of Object.entries(dragonFunctionInventory)) {
      expect(functionCallCount(dragon, name), `Dragon writer function ${name}`).toBe(count);
    }
    const dragonCallsInFunctions = Object.values(dragonFunctionInventory).reduce(
      (total, count) => total + count,
      0,
    );
    expect(dragonCallsInFunctions).toBe(14);
    expect(callCount(dragon) - dragonCallsInFunctions).toBe(1);
    expect(sanitizeSwiftLexically(dragon)).toMatch(
      /onGenerateVisualBlueprint\s*:[\s\S]*?blueprintStore\s*\.\s*updateRawBlueprintPlanJSON/,
    );
    expect(sanitizeSwiftLexically(dragon)).toMatch(
      /\.onDisappear\s*\{\s*persistStagedLevelsToStore\s*\(\s*\)/,
    );
    expect(dragon).toMatch(/private func send\(\) async/g);
    expect(functionBodies(dragon, "generateLevels")[0]).toMatch(
      /await\s+ai\s*\.\s*expeditionGenerateLevels[\s\S]*?onGenerate\s*\(\s*levels\s*\)/,
    );
    expect(sanitizeSwiftLexically(dragon)).toMatch(
      /onGenerate\s*:\s*\{\s*levels\s+in[\s\S]*?applyGeneratedLevels\s*\(\s*levels/,
    );
    expect(functionBodies(dragon, "scheduleAIMilestoneRefinement")[0]).toMatch(
      /Task\s*\{[\s\S]*?await\s+svc\s*\.\s*expeditionGenerateLevelMilestones[\s\S]*?allTasks[\s\S]*?onPersist\s*\(\s*\)/,
    );

    const syncBody = functionBodies(levelRoute, "syncMilestoneStepsToBlueprintStore");
    expect(syncBody).toHaveLength(1);
    expect(storeReferences(syncBody[0]).map((item) => item.method)).toEqual(["setGeneratedLevels"]);
    const sanitizedLevelRoute = sanitizeSwiftLexically(levelRoute);
    expect(sanitizedLevelRoute).toMatch(/\.onAppear\s*\{\s*syncMilestoneStepsToBlueprintStore\s*\(\s*\)/);
    expect(sanitizedLevelRoute).toMatch(
      /\.onChange\s*\(\s*of:\s*allLevels\s*\)[\s\S]*?syncMilestoneStepsToBlueprintStore\s*\(\s*\)/,
    );
    expect(sanitizedLevelRoute).toMatch(
      /\.onChange\s*\(\s*of:\s*allTasks\s*\)[\s\S]*?syncMilestoneStepsToBlueprintStore\s*\(\s*\)/,
    );

    expect(storeReferences(functionBodies(territoryBridge, "applyPreview")[0]).map((item) => item.method)).toEqual([
      "updatePlan",
      "setGeneratedLevels",
    ]);
    const bridgeCallers = swiftFiles(swiftRoot).flatMap((path) => {
      const matches = sanitizeSwiftLexically(readFileSync(path, "utf8")).match(
        /TerritoryPlanningBlueprintBridge\s*\.\s*applyPreview\s*\(/g,
      );
      return Array(matches?.length ?? 0).fill(repoPath(path)) as string[];
    });
    expect(bridgeCallers.sort()).toEqual([
      "mylifeos/mylifeos/Views/BlueprintPageLayout.swift",
      "mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift",
    ]);

    expect([
      "default composition closed: lazy PlanningPersistenceBootstrap factory",
      "Home completion closed: direct Blueprint navigation without legacy positioning",
      "Insight entry closed: expedition resolves to Coordinator before three non-expedition store calls",
      "Blueprint UI: reachable legacy editors and async callbacks still write",
      "Dragon UI: reachable edits, callbacks, chat, and persistence still write",
      "BlueprintLevelRoute: lifecycle and Action changes reverse-sync to legacy store",
      "Territory bridge: mediated updatePlan/setGeneratedLevels remain reachable",
    ]).toHaveLength(7);
  });

  test("review and frozen Roadmap bind authorization while Dashboard advances to CBP4", () => {
    const review = readFileSync(
      resolve(root, "docs/PlanningCoordinatorCutoverExceptionArchitectureReview.md"),
      "utf8",
    );
    const dashboard = readFileSync(resolve(root, "docs/MilestoneDashboard.md"), "utf8");
    const roadmap = readFileSync(resolve(root, "docs/RMP-Roadmap.md"), "utf8");

    expect(review).toContain(
      "**Reviewed baseline:** `e5ec55df81fe0c32f0e6858f3e19d3e130420997`",
    );
    expect(review).toContain("**Status:** FAILED");
    expect(review).toContain("Architecture Review: **FAIL**.");
    expect(review).toContain("**54 reachable explicit legacy Store mutation expressions**");
    for (const [path, item] of Object.entries(reviewedReachableWriters)) {
      const file = path.split("/").at(-1);
      const rowPattern = new RegExp(
        "^\\| `" + escapeRegExp(file ?? "") + "` \\| " + item.expectedCalls
          + " \\|.*\\| \\*\\*" + escapeRegExp(item.classification) + "\\*\\*",
        "m",
      );
      expect(review.match(rowPattern), `${file} review row must bind count and classification`).toHaveLength(1);
    }
    expect(review).toContain(`**${projectionClassification}**`);
    expect(review).toContain("contains seven Store mutation expressions");
    expect(review).toContain("zero constructor references");
    expect(review).toContain("Task 17 entry verification additionally found");
    expect(review).toContain("This product-file scope expansion is blocked until Roadmap");
    expect(review).toContain("Any other Container byte change fails governance");

    const allowedNextStep = dashboard.match(/## Allowed Next Step\n([\s\S]*?)\n## Forbidden/)?.[1].trim();
    expect(allowedNextStep).toMatch(
      /^- (?:Growth Path AI \(CBP4\)|CBP4-CUTOVER-EX1: Growth Path AI Unique-Entry Cutover \+ Atomic Generation Audit \(Freeze Exception\)|NO_AUTHORIZED_NEXT_MILESTONE \(M7 locked\))$/,
    );
    expect(allowedNextStep).not.toContain("Feedback (M7)");
    expect(allowedNextStep).not.toMatch(/^- M7:/);
    expect(roadmap).toContain(
      "- mylifeos/mylifeos/Views/StarterGuidePage.swift::struct-StarterGuidePage-only",
    );
    expect(roadmap).toContain(
      "- mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift::preloaded-resume-seam-only",
    );
  });
});
