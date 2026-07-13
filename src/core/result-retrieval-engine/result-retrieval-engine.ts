import type { EngineResult, ResultRetrievalInput, ResultRetrievalPatch } from "../engine-contract";
import { hasResultDomain, RESULT_LIBRARY } from "./result-library";

export function runResultRetrievalEngine(input: ResultRetrievalInput): EngineResult<ResultRetrievalPatch> {
  if (!hasResultDomain(input.domain)) {
    return {
      ok: false,
      engine: "result_retrieval",
      error: {
        code: "NO_RESULT_FOUND",
        message: "No result candidates found for unknown domain.",
      },
      meta: {
        reason: "unknown_domain",
      },
    };
  }

  const resultCandidates = RESULT_LIBRARY[input.domain].map((candidate) => ({ ...candidate }));

  if (resultCandidates.length === 0) {
    return {
      ok: false,
      engine: "result_retrieval",
      error: {
        code: "NO_RESULT_FOUND",
        message: `No result candidates found for domain: ${input.domain}.`,
      },
      meta: {
        reason: "empty_result_library_domain",
      },
    };
  }

  return {
    ok: true,
    engine: "result_retrieval",
    patch: {
      resultCandidates,
    },
    meta: {
      confidence: 1,
      reason: "retrieved_from_fixed_library",
    },
  };
}

export { RESULT_LIBRARY };
