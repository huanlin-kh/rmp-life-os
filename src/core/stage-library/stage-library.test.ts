import { describe, expect, test } from "vitest";

import { STAGE_LIBRARY } from "./stage-library";
import { validateStageLibrary } from "./validate-stage-library";

describe("Stage Library", () => {
  test("validateStageLibrary returns ok", () => {
    expect(validateStageLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("each route has exactly 4 stages", () => {
    expect(STAGE_LIBRARY.every((route) => route.stages.length === 4)).toBe(true);
  });

  test("stage orders are 1, 2, 3, 4", () => {
    expect(STAGE_LIBRARY.every((route) => route.stages.map((stage) => stage.order).join(",") === "1,2,3,4")).toBe(true);
  });

  test("each stage has at least 1 gate", () => {
    expect(STAGE_LIBRARY.every((route) => route.stages.every((stage) => stage.gates.length > 0))).toBe(true);
  });

  test("route ids are unique", () => {
    const routeIds = STAGE_LIBRARY.map((route) => route.id);

    expect(new Set(routeIds).size).toBe(routeIds.length);
  });

  test("gate ids are unique", () => {
    const gateIds = STAGE_LIBRARY.flatMap((route) =>
      route.stages.flatMap((stage) => stage.gates.map((gate) => gate.gateId)),
    );

    expect(new Set(gateIds).size).toBe(gateIds.length);
  });

  test("each route has resultCandidateId", () => {
    expect(STAGE_LIBRARY.every((route) => route.resultCandidateId.trim().length > 0)).toBe(true);
  });

  test("each route has verificationTemplateId", () => {
    expect(STAGE_LIBRARY.every((route) => route.verificationTemplateId.trim().length > 0)).toBe(true);
  });

  test("each stage has purpose", () => {
    expect(STAGE_LIBRARY.every((route) => route.stages.every((stage) => stage.purpose.trim().length > 0))).toBe(true);
  });

  test("each stage has evidenceGoal", () => {
    expect(STAGE_LIBRARY.every((route) => route.stages.every((stage) => stage.evidenceGoal.trim().length > 0))).toBe(true);
  });

  test("each route has domain", () => {
    expect(STAGE_LIBRARY.every((route) => route.domain.trim().length > 0)).toBe(true);
  });

  test("each route has title", () => {
    expect(STAGE_LIBRARY.every((route) => route.title.trim().length > 0)).toBe(true);
  });

  test("each route has description", () => {
    expect(STAGE_LIBRARY.every((route) => route.description.trim().length > 0)).toBe(true);
  });

  test("stage routes keep only Stage Library route fields", () => {
    expect(STAGE_LIBRARY.every((route) => !("category" in route) && !("metadata" in route))).toBe(true);
  });
});
