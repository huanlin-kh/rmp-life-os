import { describe, expect, test } from "vitest";

import { GROWTH_PATH_AI_CUTOVER_KNOWLEDGE } from "../../src/core/growth-path-ai-cutover-knowledge-library";
import { GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS } from "../../src/core/growth-path-ai-cutover-contract";

describe("Growth Path AI cutover contract acceptance", () => {
  test("keeps one atomic payload and one reviewed responsibility", () => {
    expect(GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS).toContain("candidate");
    expect(GROWTH_PATH_AI_CUTOVER_COMMIT_FIELDS).toContain("audit");
    expect(GROWTH_PATH_AI_CUTOVER_KNOWLEDGE.responsibilities.filter(({ owner }) => owner === "growth_path_ai")).toEqual([{ responsibility: "goal_analysis", owner: "growth_path_ai" }]);
  });
});
