import { describe, expect, test } from "vitest";

import { runUnknownFallbackLayer } from ".";

describe("Unknown Fallback Layer", () => {
  test("returns study abroad disambiguation for study abroad input", () => {
    const result = runUnknownFallbackLayer({ rawInput: "我想出国留学" });

    expect(result).toMatchObject({
      ok: true,
      fallbackType: "domain_disambiguation",
      questionId: "unknown_fallback_study_abroad",
    });
    expect(result.candidates.map((candidate) => candidate.label)).toContain("申请学校 / 留学规划");
  });

  test("does not default unknown input to only life direction", () => {
    const result = runUnknownFallbackLayer({ rawInput: "火星生活" });

    expect(result.candidates).toHaveLength(5);
    expect(result.candidates.map((candidate) => candidate.label)).not.toEqual(["找到明确人生方向"]);
  });
});
