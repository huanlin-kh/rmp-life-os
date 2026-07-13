import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const starterSource = readFileSync(
  "mylifeos/mylifeos/Views/StarterGuidePage.swift",
  "utf8",
);
const confirmationSource = readFileSync(
  "mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift",
  "utf8",
);

function swiftFunctionBody(source: string, signature: string) {
  const start = source.indexOf(signature);
  expect(start).toBeGreaterThanOrEqual(0);
  const open = source.indexOf("{", start);
  let depth = 0;
  for (let index = open; index < source.length; index += 1) {
    if (source[index] === "{") depth += 1;
    if (source[index] === "}") depth -= 1;
    if (depth === 0) return source.slice(open + 1, index);
  }
  throw new Error(`Could not extract Swift function body for ${signature}`);
}

describe("starter guide four-step AI goal understanding flow", () => {
  it("labels goal entry as step 2/4 and the confirmation screen as step 3/4", () => {
    expect(starterSource).toContain('Text("第 2 步 / 共 4 步")');
    expect(starterSource).toContain('"AI理解目标"');
    expect(confirmationSource).toContain('Text("第 3 步 / 共 4 步")');
  });

  it("submits AI understanding without navigating to the legacy progress page", () => {
    const submitBody = swiftFunctionBody(
      starterSource,
      "private func understandGoal()",
    );
    expect(submitBody).toContain("startGoalDecomposition()");
    expect(submitBody).toContain("generatePathPlanningMap()");
    expect(submitBody).not.toContain("currentStep = 3");

    const buttonBody = swiftFunctionBody(
      starterSource,
      "private func goalNextButton(",
    );
    expect(buttonBody).toContain("Button(action: understandGoal)");
    expect(buttonBody).toContain("goalUnderstandingIsBusy");
  });

  it("automatically publishes only after the quality gate accepts the path", () => {
    const acceptanceBody = swiftFunctionBody(
      starterSource,
      "private func acceptGoalPath(",
    );
    const persistedIndex = acceptanceBody.indexOf(
      "updateAcceptedGoalPathArchitecture(",
    );
    const succeededIndex = acceptanceBody.indexOf(
      "goalDecompositionState = .succeeded(decomposition)",
    );
    const publishIndex = acceptanceBody.indexOf("generatePathPlanningMap(summaryPath: summaryPath)");
    expect(persistedIndex).toBeGreaterThanOrEqual(0);
    expect(succeededIndex).toBeGreaterThan(persistedIndex);
    expect(succeededIndex).toBeGreaterThanOrEqual(0);
    expect(publishIndex).toBeGreaterThan(succeededIndex);
  });

  it("keeps busy and retry states on goal entry", () => {
    expect(starterSource).toContain("private var goalUnderstandingIsBusy: Bool");
    expect(starterSource).toContain("private var goalUnderstandingButtonTitle: String");
    expect(starterSource).toContain("private var goalUnderstandingFailureMessage: String?");
    expect(starterSource).toContain('"AI正在分析目标..."');
    expect(starterSource).toContain('"重新理解目标"');
  });

  it("invalidates an in-flight or failed result when goal inputs change", () => {
    expect(starterSource).toContain(
      "private func invalidateGoalUnderstandingAfterInputChange()",
    );
    expect(starterSource).toContain(
      ".onChange(of: currentGoal) { _, _ in",
    );
    expect(starterSource).toContain(
      ".onChange(of: selectedPeriod) { _, _ in",
    );
    expect(starterSource).toContain(
      ".onChange(of: customPeriodDays) { _, _ in",
    );
  });
});
