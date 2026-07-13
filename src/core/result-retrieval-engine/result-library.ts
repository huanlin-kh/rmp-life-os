import type { Domain, ResultCandidate } from "../engine-contract";
import {
  CATEGORY_LIBRARY,
  RESULT_LIBRARY as CORE_RESULT_LIBRARY,
  VERIFICATION_TEMPLATE_LIBRARY,
} from "../result-library";

const categoryById = new Map<string, (typeof CATEGORY_LIBRARY)[number]>(
  CATEGORY_LIBRARY.map((category) => [category.id, category]),
);

export const RESULT_LIBRARY = CORE_RESULT_LIBRARY.reduce<Record<string, ResultCandidate[]>>((library, candidate) => {
  const category = categoryById.get(candidate.categoryId);
  const engineCandidate: ResultCandidate = {
    id: candidate.id,
    domain: candidate.domainId,
    category: category?.id ?? candidate.categoryId,
    title: candidate.title,
    description: candidate.description,
    verificationTemplateId: candidate.verificationTemplateId,
  };

  library[engineCandidate.domain] ??= [];
  library[engineCandidate.domain].push(engineCandidate);

  return library;
}, {});

export const VERIFICATION_TEMPLATES = Object.fromEntries(
  VERIFICATION_TEMPLATE_LIBRARY.map((template) => [template.id, template]),
);

export function hasResultDomain(domain: Domain): domain is keyof typeof RESULT_LIBRARY {
  return Object.hasOwn(RESULT_LIBRARY, domain);
}
