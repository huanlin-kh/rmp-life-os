import { describe, expect, test } from "vitest";

import { createConversationState, createGoal } from "../conversation-state";
import { validateEngineResult, validatePatchFields } from "../engine-contract";
import { RESULT_LIBRARY, VERIFICATION_TEMPLATES, runResultRetrievalEngine } from ".";

const SUPPORTED_DOMAINS = [
  "wealth_income",
  "career_job",
  "startup_business",
  "health_weight",
  "appearance",
  "relationship",
  "execution",
  "life_direction",
  "exam_certificate",
  "family_harmony",
  "emotion_state",
] as const;

describe("result retrieval engine", () => {
  test.each(SUPPORTED_DOMAINS)("%s returns exactly 4 fixed candidates", (domain) => {
    const state = createGoal(createConversationState(), "我想达成一个目标");

    const result = runResultRetrievalEngine({ state, domain });

    expect(result.ok).toBe(true);
    expect(result.engine).toBe("result_retrieval");
    expect(result.patch?.resultCandidates).toHaveLength(4);
    expect(result.patch?.resultCandidates).toEqual(RESULT_LIBRARY[domain]);
    expect(result.meta).toEqual({
      confidence: 1,
      reason: "retrieved_from_fixed_library",
    });
  });

  test("unknown returns NO_RESULT_FOUND and does not guess", () => {
    const state = createGoal(createConversationState(), "今天外面下雨了");

    const result = runResultRetrievalEngine({ state, domain: "unknown" });

    expect(result).toEqual({
      ok: false,
      engine: "result_retrieval",
      error: {
        code: "NO_RESULT_FOUND",
        message: "No result candidates found for unknown domain.",
      },
      meta: {
        reason: "unknown_domain",
      },
    });
    expect(validateEngineResult(result)).toBe(true);
  });

  test.each(SUPPORTED_DOMAINS)("all returned candidate domains equal the input domain for %s", (domain) => {
    const state = createGoal(createConversationState(), "混合输入：赚钱、变美、脱单、拿Offer");

    const result = runResultRetrievalEngine({ state, domain });

    expect(result.ok).toBe(true);
    expect(result.patch?.resultCandidates.every((candidate) => candidate.domain === domain)).toBe(true);
  });

  test.each(SUPPORTED_DOMAINS)("all returned candidates include category and verification template for %s", (domain) => {
    const state = createGoal(createConversationState(), "我想达成一个目标");

    const result = runResultRetrievalEngine({ state, domain });

    expect(result.ok).toBe(true);
    expect(result.patch?.resultCandidates).toEqual(
      expect.arrayContaining([
        expect.objectContaining({
          category: expect.any(String),
          verificationTemplateId: expect.any(String),
        }),
      ]),
    );
    expect(
      result.patch?.resultCandidates.every(
        (candidate) =>
          candidate.category.length > 0 && Object.hasOwn(VERIFICATION_TEMPLATES, candidate.verificationTemplateId),
      ),
    ).toBe(true);
  });

  test("wealth income retrieval stays inside category before returning candidates", () => {
    const state = createGoal(createConversationState(), "我想提高收入");

    const result = runResultRetrievalEngine({ state, domain: "wealth_income" });

    expect(result.ok).toBe(true);
    expect(result.patch?.resultCandidates.map((candidate) => candidate.category)).toEqual([
      "income",
      "income",
      "income",
      "income",
    ]);
  });

  test("all verification templates have default goals and declared variables", () => {
    const templates = Object.values(VERIFICATION_TEMPLATES);

    expect(templates.length).toBeGreaterThan(0);
    expect(
      templates.every(
        (template) =>
          template.id.length > 0 &&
          template.title.length > 0 &&
          template.defaultGoal.length > 0 &&
          Array.isArray(template.variables),
      ),
    ).toBe(true);
  });

  test("all candidate ids are unique across the fixed library", () => {
    const ids = Object.values(RESULT_LIBRARY).flatMap((candidates) => candidates.map((candidate) => candidate.id));

    expect(new Set(ids).size).toBe(ids.length);
  });

  test.each(SUPPORTED_DOMAINS)("patch only contains resultCandidates and passes contract validation for %s", (domain) => {
    const state = createGoal(createConversationState(), "我想达成一个目标");

    const result = runResultRetrievalEngine({ state, domain });

    expect(Object.keys(result.patch ?? {})).toEqual(["resultCandidates"]);
    expect(validateEngineResult(result)).toBe(true);
    expect(validatePatchFields("result_retrieval", result.patch)).toBe(true);
  });

  test("engine does not mutate the provided conversation state", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const before = structuredClone(state);

    runResultRetrievalEngine({ state, domain: "wealth_income" });

    expect(state).toEqual(before);
  });

  test("returned patch does not share mutable candidate references with the fixed library", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    const result = runResultRetrievalEngine({ state, domain: "wealth_income" });

    expect(result.ok).toBe(true);
    expect(result.patch?.resultCandidates).not.toBe(RESULT_LIBRARY.wealth_income);
    expect(result.patch?.resultCandidates[0]).not.toBe(RESULT_LIBRARY.wealth_income[0]);
  });
});
