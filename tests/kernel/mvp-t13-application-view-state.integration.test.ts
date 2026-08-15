import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

describe("MVP-T13 Intent to safe ViewState recovery closure", () => {
  it("updates ViewState inside Session and keeps recovery on existing intents", () => {
    const session = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentSession.swift", "utf8");
    expect(session).toContain("let viewState: ApplicationIntentViewState");
    expect(session).toContain("intent.operation == .retry");
    expect(session).toContain("viewState.beginRetry");
    expect(session).toContain("viewState.cancel");
    expect(session).toContain("viewState.fail");
    expect(session).toContain("viewState.succeed");
  });

  it("does not let ViewState create Human Decision or Version Commit", () => {
    for (const path of [
      "mylifeos/mylifeos/Application/Intent/ApplicationViewStateContract.swift",
      "mylifeos/mylifeos/Application/Intent/ApplicationSafeErrorMapper.swift",
      "mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift",
    ]) {
      const source = readFileSync(path, "utf8");
      expect(source, path).not.toMatch(/humanDecision|versionCommit|commitVersion/i);
    }
  });
});

describe("MVP-T14 production ViewState closure", () => {
  it("refreshes the safe projection only from the Application router", () => {
    const router = readFileSync("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift", "utf8");
    expect(router).toContain("private func refreshProductionFlowViewState()");
    expect(router).toContain("productionFlowViewState = ProductionFlowApplicationViewState(");
    expect(router).toContain("await session.dispatch(");
  });
});
