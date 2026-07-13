import { describe, expect, test } from "vitest";

import { runResultClarificationPipeline } from "../../src/core/kernel";
import { runUnknownFallbackLayer } from "../../src/core/unknown-fallback-layer";

function labelsFor(rawInput: string): string[] {
  return runUnknownFallbackLayer({ rawInput }).candidates.map((candidate) => candidate.label);
}

describe("unknown fallback life-direction regression", () => {
  test("money without concrete direction does not show life direction fallback", () => {
    expect(labelsFor("我想赚钱但不知道做什么")).not.toContain("找到明确人生方向");
  });

  test("money without concrete direction shows wealth disambiguation candidates", () => {
    expect(labelsFor("我想赚钱但不知道做什么")).toEqual([
      "找副业方向",
      "提高主业收入",
      "做内容/自媒体变现",
      "找商业机会",
      "都不是，我自己说",
    ]);
  });

  test("study abroad does not show life direction fallback", () => {
    expect(labelsFor("我想出国留学")).not.toContain("找到明确人生方向");
  });

  test("grounding does not show life direction fallback", () => {
    expect(labelsFor("我想有底气")).not.toContain("找到明确人生方向");
  });

  test("only explicit life direction input may show life direction fallback", () => {
    expect(labelsFor("我想找到人生方向")).toContain("找到明确人生方向");
    expect(labelsFor("我想出国留学")).not.toContain("找到明确人生方向");
    expect(labelsFor("我想赚钱但不知道做什么")).not.toContain("找到明确人生方向");
  });

  test("unknown input enters unknown_disambiguation", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想出国留学",
      userChoice: "",
    });

    expect(result.state.currentStep).toBe("unknown_disambiguation");
  });

  test("unknown input does not enter result_selecting before fallback choice", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想出国留学",
      userChoice: "",
    });

    expect(result.state.currentStep).not.toBe("result_selecting");
    expect(result.turns.map((turn) => turn.engine)).not.toContain("result_retrieval");
  });
});
