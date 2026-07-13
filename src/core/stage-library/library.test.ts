import { describe, expect, test } from "vitest";

import { STAGE_LIBRARY } from "./library";
import { validateStageLibrary } from "./validate-stage-library";

describe("RMP Stage Library", () => {
  test("passes library integrity validation", () => {
    expect(validateStageLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("each route has 4 stages", () => {
    expect(STAGE_LIBRARY.every((route) => route.stages.length === 4)).toBe(true);
  });

  test("each stage has at least 1 gate", () => {
    expect(STAGE_LIBRARY.every((route) => route.stages.every((stage) => stage.gates.length > 0))).toBe(true);
  });

  test("stage orders are 1, 2, 3, 4", () => {
    expect(STAGE_LIBRARY.every((route) => route.stages.map((stage) => stage.order).join(",") === "1,2,3,4")).toBe(true);
  });
});
