import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const router = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift", "utf8",
);
const session = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentSession.swift", "utf8",
);
const state = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift", "utf8",
);

describe("MVP-T14 Intent to safe ViewState closure", () => {
  test("routes base, honor and companion operations through the existing Session", () => {
    for (const target of [".base", ".honor", ".companion"]) {
      expect(router).toContain(`target: ${target}`);
    }
    expect(router).toContain("session.dispatch");
    expect(session).toContain("viewState.beginRetry");
    expect(session).toContain("cancelledCorrelations");
  });

  test("keeps retry, cancel and resume inside safe Application state", () => {
    expect(state).toContain(".retrying");
    expect(state).toContain(".cancelled");
    expect(router).toContain("operation: .resume");
    expect(router).not.toContain("fatalError(");
  });
});
