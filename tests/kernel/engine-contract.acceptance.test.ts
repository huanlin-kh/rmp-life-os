import { describe, expect, test } from "vitest";

import { validatePatchFields } from "../../src/core/engine-contract";

describe("Kernel Acceptance B: EngineContract permissions", () => {
  test("B1 allows a legal intent patch", () => {
    expect(validatePatchFields("intent", { domain: "wealth_income" })).toBe(true);
  });

  test("B2 blocks an overreaching intent patch", () => {
    expect(validatePatchFields("intent", { domain: "wealth_income", result: "获得副业收入" })).toBe(false);
  });

  test("B3 allows a legal result retrieval patch", () => {
    expect(validatePatchFields("result_retrieval", { resultCandidates: [] })).toBe(true);
  });

  test("B4 blocks an overreaching result retrieval patch", () => {
    expect(validatePatchFields("result_retrieval", { verificationGoal: "30天获得1000元副业收入" })).toBe(false);
  });

  test("B5 allows a legal result confirm patch", () => {
    expect(validatePatchFields("result_confirm", { result: "获得副业收入" })).toBe(true);
  });

  test("B6 blocks result confirm from modifying currentStep", () => {
    expect(validatePatchFields("result_confirm", { result: "获得副业收入", currentStep: "verification" })).toBe(false);
  });

  test("B7 blocks goalId in any patch", () => {
    expect(validatePatchFields("verification", { goalId: "goal_123", verificationGoal: "30天获得1000元副业收入" })).toBe(false);
  });

  test("B8 blocks version, history, and goals in patches", () => {
    expect(validatePatchFields("blueprint", { blueprint: {}, version: 99, history: [], goals: {} })).toBe(false);
  });

  test("B9 blocks stitched results", () => {
    expect(validatePatchFields("result_confirm", { result: "考过电工证 · 赚到1000万" })).toBe(false);
  });
});
