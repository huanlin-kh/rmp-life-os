import type { Domain } from "../../core/rmp-types";
import { createConversationState } from "../../../lib/rmp-conversation-state/conversation-state";
import {
  ResultRetrievalEngine,
  type ResultLibraryDomain,
} from "../../result-retrieval";

const LEGACY_DOMAIN_MAP: Partial<Record<Domain, ResultLibraryDomain | "health_legacy">> = {
  wealth: "wealth_income",
  health: "health_legacy",
};

const HEALTH_LEGACY_RESULTS = ["减重5kg", "减重10kg", "形成运动习惯"];

export function ResultEngine(domain: Domain): string[] {
  const retrievalDomain = LEGACY_DOMAIN_MAP[domain];
  if (!retrievalDomain) {
    return [];
  }

  if (retrievalDomain === "health_legacy") {
    return HEALTH_LEGACY_RESULTS.slice(0, 4);
  }

  const output = ResultRetrievalEngine({
    conversationState: createConversationState(),
    intentOutput: {
      domain: retrievalDomain,
      confidence: 1,
      normalizedKeywords: [],
    },
  });

  return output.status === "ok"
    ? output.candidates.map((candidate) => candidate.title)
    : [];
}

export { ResultRetrievalEngine };
export type {
  ResultCandidate,
  ResultInput,
  ResultLibrary,
  ResultLibraryDomain,
  ResultOutput,
} from "../../result-retrieval";
