import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const read = (path: string) => readFileSync(path, "utf8");

function sanitizeSwiftStructure(source: string): string {
  let output = "";
  let index = 0;
  let blockDepth = 0;
  let mode: "code" | "line" | "block" | "string" = "code";

  while (index < source.length) {
    const current = source[index];
    const next = source[index + 1] ?? "";
    if (mode === "code") {
      if (current === "/" && next === "/") {
        mode = "line";
        output += "  ";
        index += 2;
        continue;
      }
      if (current === "/" && next === "*") {
        mode = "block";
        blockDepth = 1;
        output += "  ";
        index += 2;
        continue;
      }
      if (current === '"') {
        mode = "string";
        output += " ";
        index += 1;
        continue;
      }
      output += current;
      index += 1;
      continue;
    }
    if (mode === "line") {
      if (current === "\n") {
        mode = "code";
        output += "\n";
      } else {
        output += " ";
      }
      index += 1;
      continue;
    }
    if (mode === "block") {
      if (current === "/" && next === "*") {
        blockDepth += 1;
        output += "  ";
        index += 2;
        continue;
      }
      if (current === "*" && next === "/") {
        blockDepth -= 1;
        output += "  ";
        index += 2;
        if (blockDepth === 0) mode = "code";
        continue;
      }
      output += current === "\n" ? "\n" : " ";
      index += 1;
      continue;
    }
    if (current === "\\") {
      output += "  ";
      index += 2;
      continue;
    }
    if (current === '"') {
      mode = "code";
      output += " ";
      index += 1;
      continue;
    }
    output += current === "\n" ? "\n" : " ";
    index += 1;
  }
  return output;
}

function matchingBrace(source: string, opening: number): number {
  let depth = 0;
  for (let index = opening; index < source.length; index += 1) {
    if (source[index] === "{") depth += 1;
    if (source[index] === "}") depth -= 1;
    if (depth === 0) return index;
  }
  return -1;
}

function compositionOwnershipFailures(source: string): string[] {
  const code = sanitizeSwiftStructure(source);
  const failures: string[] = [];
  const stateRoots = [...code.matchAll(
    /@StateObject\s+private\s+var\s+([A-Za-z_]\w*)\s*:\s*ApplicationCompositionRoot\b/g,
  )].map((match) => match[1]);
  if (stateRoots.length !== 1 || stateRoots[0] !== "applicationCompositionRoot") {
    failures.push("exactly one App-owned @StateObject ApplicationCompositionRoot is required");
  }

  const liveEntries = [...code.matchAll(
    /\bApplicationCompositionRoot\s*\.\s*live\s*\(\s*\)/g,
  )];
  if (liveEntries.length !== 1) failures.push("exactly one formal .live() entry is required");
  if (!/_applicationCompositionRoot\s*=\s*StateObject\s*\(\s*wrappedValue:\s*ApplicationCompositionRoot\s*\.\s*live\s*\(\s*\)\s*\)/.test(code)) {
    failures.push("the formal .live() entry must initialize the App-owned StateObject");
  }
  if (/\bApplicationCompositionRoot\s*\(/.test(code)) {
    failures.push("direct Composition Root construction is forbidden");
  }

  const environmentInjections = [...code.matchAll(
    /\.environmentObject\s*\(\s*applicationCompositionRoot\s*\)/g,
  )];
  if (environmentInjections.length !== 1) failures.push("the App-owned Root must be injected exactly once");

  const startOwners = [...code.matchAll(
    /\b([A-Za-z_]\w*)\s*\.\s*start\s*\(\s*\)/g,
  )].map((match) => match[1]);
  if (startOwners.length !== 2 || startOwners.some((owner) => owner !== "applicationCompositionRoot")) {
    failures.push("startup lifecycle must have exactly one Root owner");
  }
  const suspendOwners = [...code.matchAll(
    /\b([A-Za-z_]\w*)\s*\.\s*suspend\s*\(\s*\)/g,
  )].map((match) => match[1]);
  if (suspendOwners.length !== 2 || suspendOwners.some((owner) => owner !== "applicationCompositionRoot")) {
    failures.push("suspend lifecycle must have exactly one Root owner");
  }

  for (const declaration of code.matchAll(/struct\s+([A-Za-z_]\w*)\s*:\s*View\s*\{/g)) {
    const opening = code.indexOf("{", declaration.index);
    const closing = matchingBrace(code, opening);
    const body = closing < 0 ? code.slice(opening) : code.slice(opening, closing + 1);
    if (/\bApplicationCompositionRoot\b/.test(body)) {
      failures.push(`View ${declaration[1]} must not construct or retain a Composition Root`);
    }
  }
  return failures;
}

describe("MVP-T11 production lifecycle integration", () => {
  it("mirrors the formal Bridge Void resume signature without inventing a result", () => {
    const bridge = read(
      "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift",
    );
    const root = read("mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift");
    const harness = read(
      "tests/kernel/mvp-t11-application-composition-swift-main.swift",
    );
    expect(bridge).toContain("func resumeLatest() async {");
    expect(root).toContain("await context.existingFlow.resumeLatest()");
    expect(root).not.toMatch(/resumeLatest\(\)\s*(?:!=|==)|resumeLatest\(\)[^\n]*\.unavailable/);
    expect(harness).toContain("func resumeLatest() async {");
    expect(harness).not.toContain("PlanningCoordinatorEntryResumeResult");
  });

  it("makes the App own and drive exactly one composition root", () => {
    const app = read("mylifeos/mylifeos/mylifeosApp.swift");
    expect(compositionOwnershipFailures(app)).toEqual([]);
    expect(app).toContain("ApplicationCompositionRoot.resetStaleActionTabChromeFlagsOnColdLaunch()");
  });

  it("rejects second roots, entries, owners, missing injection and lexical decoys", () => {
    const app = read("mylifeos/mylifeos/mylifeosApp.swift");
    const invalidSources = [
      app.replace(
        "@StateObject private var applicationCompositionRoot: ApplicationCompositionRoot",
        "@StateObject private var applicationCompositionRoot: ApplicationCompositionRoot\n    @StateObject private var duplicateRoot: ApplicationCompositionRoot",
      ),
      app.replace(
        "ApplicationCompositionRoot.resetStaleActionTabChromeFlagsOnColdLaunch()",
        "ApplicationCompositionRoot.resetStaleActionTabChromeFlagsOnColdLaunch()\n        _ = ApplicationCompositionRoot.live()",
      ),
      `${app}\nstruct RogueRootView: View { let root = ApplicationCompositionRoot.live() }`,
      app.replace(".environmentObject(applicationCompositionRoot)", ""),
      app.replace(
        "await applicationCompositionRoot.start()",
        "await applicationCompositionRoot.start(); await applicationCompositionRoot.start()",
      ),
      app.replace(
        "applicationCompositionRoot.suspend()",
        "applicationCompositionRoot.suspend(); applicationCompositionRoot.suspend()",
      ),
      app.replace(
        "@StateObject private var applicationCompositionRoot: ApplicationCompositionRoot",
        "// @StateObject private var applicationCompositionRoot: ApplicationCompositionRoot\n    private let lure = \"@StateObject private var applicationCompositionRoot: ApplicationCompositionRoot\"\n    @StateObject private var applicationCompositionRootPreview: ApplicationCompositionRootPreview",
      ),
    ];
    for (const invalid of invalidSources) {
      expect(compositionOwnershipFailures(invalid)).not.toEqual([]);
    }
  });

  it("routes default dependency creation through the frozen Assembly", () => {
    const composition = read(
      "mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift",
    );
    expect(composition).toContain("PlanningApplicationAssembly(");
    expect(composition).toContain("PlanningCompositionDependencies(");
    expect(composition).toContain("assembly.makeContext()");
    expect(composition).not.toContain("makeDefaultRuntime");
  });
});

describe("MVP-T13 composition preservation", () => {
  it("attaches one ViewState to the existing unique Application Session", () => {
    const session = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentSession.swift");
    const router = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift");
    expect(session.match(/final class ApplicationIntentSession/g)).toHaveLength(1);
    expect(session).toContain("let viewState: ApplicationIntentViewState");
    expect(router).toContain("self.operationViewState = session.viewState");
  });
});

describe("MVP-T14 composition preservation", () => {
  it("publishes production ViewState without adding a second root or session", () => {
    const root = read("mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift");
    const router = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift");
    expect(root.match(/final class ApplicationCompositionRoot/g)).toHaveLength(1);
    expect(root).toContain("intentRouter.productionFlowViewState");
    expect(router.match(/final class ApplicationIntentRouter/g)).toHaveLength(1);
  });
});
