import { describe, expect, test } from "vitest";

import {
  CATEGORY_LIBRARY,
  DOMAIN_LIBRARY,
  RESULT_LIBRARY,
  VERIFICATION_TEMPLATE_LIBRARY,
} from "./library";
import { validateLibrary } from "./validate-library";
import type { ResultCandidate } from "./types";

describe("RMP Result Library", () => {
  test("passes library integrity validation", () => {
    expect(validateLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("exports the four library layers", () => {
    expect(DOMAIN_LIBRARY.length).toBeGreaterThan(0);
    expect(CATEGORY_LIBRARY.length).toBeGreaterThan(0);
    expect(RESULT_LIBRARY.length).toBeGreaterThan(0);
    expect(VERIFICATION_TEMPLATE_LIBRARY.length).toBeGreaterThan(0);
  });

  test("each result candidate follows the Library Spec base shape", () => {
    expect(
      RESULT_LIBRARY.every(
        (candidate) =>
          candidate.id &&
          candidate.domain === candidate.domainId &&
          candidate.category === candidate.categoryId &&
          candidate.title &&
          candidate.description &&
          candidate.metadata.verificationTemplateId === candidate.verificationTemplateId,
      ),
    ).toBe(true);
  });

  test("detects duplicate ids", () => {
    const duplicate = RESULT_LIBRARY[0];

    expect(validateLibrary({ resultLibrary: [...RESULT_LIBRARY, { ...duplicate }] })).toEqual({
      ok: false,
      errors: [`Duplicate result id: ${duplicate.id}`],
    });
  });

  test("detects candidate/category/domain/template integrity errors", () => {
    const valid = RESULT_LIBRARY[0];
    const invalidCandidate: ResultCandidate = {
      ...valid,
      id: "invalid_candidate",
      domain: "missing_domain",
      domainId: "missing_domain",
      category: "missing_category",
      categoryId: "missing_category",
      verificationTemplateId: "missing_template",
      metadata: {
        verificationTemplateId: "missing_template",
      },
    };

    expect(validateLibrary({ resultLibrary: [...RESULT_LIBRARY, invalidCandidate] })).toEqual({
      ok: false,
      errors: [
        "Candidate invalid_candidate belongs to missing category: missing_category",
        "Candidate invalid_candidate belongs to missing domain: missing_domain",
        "Candidate invalid_candidate binds missing verification template: missing_template",
      ],
    });
  });
});
