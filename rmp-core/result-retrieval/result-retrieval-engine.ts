import type { ConversationState } from "../../lib/rmp-conversation-state/conversation-state";
import type { Domain as IntentDomain } from "../modules/intent-engine";
import { assertJsonInput, needMoreInput, ok, type ModuleOutput } from "../shared-types/module-contract";

import appearance from "./library/appearance.json";
import examCertificate from "./library/exam_certificate.json";
import relationship from "./library/relationship.json";
import wealthIncome from "./library/wealth_income.json";

export const MODULE_NAME = "result-retrieval";

export type ResultLibraryDomain =
  | "wealth_income"
  | "appearance"
  | "exam_certificate"
  | "relationship";

export type ResultCandidate = {
  id: string;
  title: string;
};

export type ResultLibrary = Record<ResultLibraryDomain, ResultCandidate[]>;

export type ResultInput = {
  conversationState: ConversationState;
  intentOutput: {
    domain: IntentDomain;
    confidence: number;
    normalizedKeywords: string[];
  };
};

export type ResultOutput =
  | {
      status: "ok";
      domain: ResultLibraryDomain;
      candidates: ResultCandidate[];
      confidence: number;
      reason: "RESULT_LIBRARY_RETRIEVED";
    }
  | {
      status: "no_result";
      domain: IntentDomain;
      candidates: [];
      confidence: 0;
      reason: "NO_RESULT_FOUND";
    }
  | {
      status: "error";
      domain: IntentDomain;
      candidates: [];
      confidence: 0;
      reason: "Candidate Leakage";
    }
  | {
      status: "fallback";
      message: "请进一步说明";
    };

export const FIXED_RESULT_LIBRARY: ResultLibrary = {
  wealth_income: wealthIncome,
  appearance,
  exam_certificate: examCertificate,
  relationship,
};

const REQUIRED_CANDIDATE_COUNT = 4;

const DOMAIN_OWNERSHIP_MARKERS: Record<ResultLibraryDomain, string[]> = {
  wealth_income: ["副业", "收入", "第一桶金", "现金流"],
  appearance: ["皮肤", "减脂", "塑形", "穿搭", "形象"],
  exam_certificate: ["考试", "证书", "分数", "职业资格"],
  relationship: ["脱单", "稳定关系", "约会", "长期关系", "恋爱"],
};

const EXTERNAL_DOMAIN_MARKERS = ["Offer", "offer", "面试", "减肥", "减重"];

export function ResultRetrievalEngine(input: ResultInput): ResultOutput {
  return retrieveFromResultLibrary(input, FIXED_RESULT_LIBRARY);
}

export function runResultRetrieval(input: unknown): ModuleOutput<Extract<ResultOutput, { status: "ok" }>> {
  const validation = assertJsonInput(input, ["conversationState", "intentOutput"]);
  if (validation) {
    return { ...validation, module: MODULE_NAME };
  }

  const output = ResultRetrievalEngine(input as ResultInput);
  if (output.status === "fallback") {
    return needMoreInput(MODULE_NAME, output.message, ["intentOutput.domain"]);
  }

  if (output.status === "no_result" || output.status === "error") {
    return needMoreInput(MODULE_NAME, output.reason, ["intentOutput.domain"]);
  }

  return ok(MODULE_NAME, {
    domain: output.domain,
    resultCandidates: output.candidates,
    currentStage: "result_clarification",
  }, output);
}

export function retrieveFromResultLibrary(
  input: ResultInput,
  library: ResultLibrary,
): ResultOutput {
  void input.conversationState;
  void input.intentOutput.normalizedKeywords;

  const { domain, confidence } = input.intentOutput;
  if (domain === "unknown") {
    return {
      status: "fallback",
      message: "请进一步说明",
    };
  }

  if (!isResultLibraryDomain(domain)) {
    return noResult(domain);
  }

  const candidates = library[domain]?.slice(0, 4) ?? [];
  if (candidates.length !== REQUIRED_CANDIDATE_COUNT) {
    return noResult(domain);
  }

  if (hasCandidateLeakage(domain, candidates, library)) {
    return {
      status: "error",
      domain,
      candidates: [],
      confidence: 0,
      reason: "Candidate Leakage",
    };
  }

  return {
    status: "ok",
    domain,
    candidates,
    confidence,
    reason: "RESULT_LIBRARY_RETRIEVED",
  };
}

function isResultLibraryDomain(domain: IntentDomain): domain is ResultLibraryDomain {
  return domain in FIXED_RESULT_LIBRARY;
}

function noResult(domain: IntentDomain): ResultOutput {
  return {
    status: "no_result",
    domain,
    candidates: [],
    confidence: 0,
    reason: "NO_RESULT_FOUND",
  };
}

function hasCandidateLeakage(
  domain: ResultLibraryDomain,
  candidates: ResultCandidate[],
  library: ResultLibrary,
): boolean {
  const allowedIds = new Set(library[domain].map((candidate) => candidate.id));
  const allowedTitles = new Set(library[domain].map((candidate) => candidate.title));
  const forbiddenMarkers = forbiddenMarkersFor(domain);

  return candidates.some((candidate) => {
    if (!allowedIds.has(candidate.id) || !allowedTitles.has(candidate.title)) {
      return true;
    }

    if (forbiddenMarkers.some((marker) => candidate.title.includes(marker))) {
      return true;
    }

    return Object.entries(library).some(([otherDomain, otherCandidates]) => {
      if (otherDomain === domain) return false;
      return otherCandidates.some(
        (otherCandidate) =>
          otherCandidate.id === candidate.id || otherCandidate.title === candidate.title,
      );
    });
  });
}

function forbiddenMarkersFor(domain: ResultLibraryDomain): string[] {
  return [
    ...EXTERNAL_DOMAIN_MARKERS,
    ...Object.entries(DOMAIN_OWNERSHIP_MARKERS)
      .filter(([otherDomain]) => otherDomain !== domain)
      .flatMap(([, markers]) => markers),
  ];
}
