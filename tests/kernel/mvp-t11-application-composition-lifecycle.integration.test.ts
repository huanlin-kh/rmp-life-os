import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const read = (path: string) => readFileSync(path, "utf8");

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
    expect(app.match(/ApplicationCompositionRoot/g)).toHaveLength(2);
    expect(app).toMatch(/StateObject\(\s*wrappedValue: ApplicationCompositionRoot\.live\(\)\s*\)/);
    expect(app).toContain(".environmentObject(applicationCompositionRoot)");
    expect(app).toContain("await applicationCompositionRoot.start()");
    expect(app).toContain("applicationCompositionRoot.suspend()");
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
