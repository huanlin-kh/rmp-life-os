import { CANDIDATE_LIBRARY } from "./candidate/candidate-library";
import { CATEGORY_LIBRARY } from "./category/category-library";
import { DOMAIN_LIBRARY } from "./domain/domain-library";
import type { ResultCandidate, ResultCategory, ResultDomain, VerificationTemplate } from "./types";
import { VERIFICATION_TEMPLATE_LIBRARY } from "./verification-template/verification-template-library";

export { CATEGORY_LIBRARY, DOMAIN_LIBRARY, VERIFICATION_TEMPLATE_LIBRARY };

export const RESULT_LIBRARY = CANDIDATE_LIBRARY.map((candidate) => ({
  ...candidate,
  domain: candidate.domainId,
  category: candidate.categoryId,
  metadata: {
    verificationTemplateId: candidate.verificationTemplateId,
  },
})) as readonly ResultCandidate[];

export type { ResultCandidate, ResultCategory, ResultDomain, VerificationTemplate };
