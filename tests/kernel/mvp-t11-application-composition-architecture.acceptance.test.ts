import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const read = (path: string) => readFileSync(path, "utf8");

describe("MVP-T11 application composition architecture", () => {
  it("prevents Views from constructing business sessions, coordinators or fallback Runtime", () => {
    const container = read(
      "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift",
    );
    expect(container).toContain("@EnvironmentObject private var applicationCompositionRoot");
    expect(container).toContain("applicationCompositionRoot.planningContext");
    expect(container).not.toMatch(
      /PlanningApplicationSession\(|PlanningCoordinator\(|makeDefaultRuntime|makeDefaultContext/,
    );
  });

  it("keeps the root a lifecycle owner rather than a second business authority", () => {
    const root = read("mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift");
    expect(root).toContain("final class ApplicationCompositionRoot: ObservableObject");
    expect(root).toContain("private let makePlanningContext");
    expect(root).toContain("func start() async");
    expect(root).toContain("func suspend()");
    expect(root).toContain("func restart() async");
    expect(root).toContain("func destroy()");
    expect(root).toContain("let intentRouter: ApplicationIntentRouter");
    expect(root).toContain("let problemArchiveStore: ProblemArchiveWorkspaceStore");
    expect(root.match(/UserDefaultsProblemArchiveRepository\(\)/g)).toHaveLength(1);
    expect(root).not.toMatch(/PlanningCoordinator\(|SwiftData|AIService|AIGateway|HumanDecision/);
  });
});
