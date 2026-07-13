import type { LibraryValidation } from "../library-spec";
import { CANDIDATE_LIBRARY } from "./candidate/candidate-library";
import { CATEGORY_LIBRARY, DOMAIN_LIBRARY, RESULT_LIBRARY, VERIFICATION_TEMPLATE_LIBRARY } from "./library";
import type { RawResultCandidate, ResultCandidate, ResultCategory, ResultDomain, VerificationTemplate } from "./types";

type ValidationInput = {
  domainLibrary?: readonly ResultDomain[];
  categoryLibrary?: readonly ResultCategory[];
  candidateLibrary?: readonly RawResultCandidate[];
  resultLibrary?: readonly ResultCandidate[];
  verificationTemplateLibrary?: readonly VerificationTemplate[];
};

export type ResultLibraryValidation = LibraryValidation;

export function validateLibrary(input: ValidationInput = {}): ResultLibraryValidation {
  const domainLibrary = input.domainLibrary ?? DOMAIN_LIBRARY;
  const categoryLibrary = input.categoryLibrary ?? CATEGORY_LIBRARY;
  const candidateLibrary = input.candidateLibrary ?? CANDIDATE_LIBRARY;
  const resultLibrary = input.resultLibrary ?? RESULT_LIBRARY;
  const verificationTemplateLibrary = input.verificationTemplateLibrary ?? VERIFICATION_TEMPLATE_LIBRARY;
  const errors: string[] = [];

  collectDuplicateIds("domain", domainLibrary, errors);
  collectDuplicateIds("category", categoryLibrary, errors);
  collectDuplicateIds("result", resultLibrary, errors);
  collectDuplicateIds("verification template", verificationTemplateLibrary, errors);

  const domainIds = new Set(domainLibrary.map((domain) => domain.id));
  const categoryById = new Map(categoryLibrary.map((category) => [category.id, category]));
  const templateIds = new Set(verificationTemplateLibrary.map((template) => template.id));
  const resultIds = new Set(resultLibrary.map((candidate) => candidate.id));

  for (const category of categoryLibrary) {
    if (!domainIds.has(category.domainId)) {
      errors.push(`Category ${category.id} belongs to missing domain: ${category.domainId}`);
    }
  }

  for (const candidate of resultLibrary) {
    validateBaseLibraryFields("Result", candidate, errors);

    if (candidate.domain !== candidate.domainId) {
      errors.push(`Candidate ${candidate.id} domain must mirror domainId`);
    }

    if (candidate.category !== candidate.categoryId) {
      errors.push(`Candidate ${candidate.id} category must mirror categoryId`);
    }

    if (candidate.metadata.verificationTemplateId !== candidate.verificationTemplateId) {
      errors.push(`Candidate ${candidate.id} metadata.verificationTemplateId must mirror verificationTemplateId`);
    }

    const category = categoryById.get(candidate.categoryId);

    if (!category) {
      errors.push(`Candidate ${candidate.id} belongs to missing category: ${candidate.categoryId}`);
    } else if (category.domainId !== candidate.domainId) {
      errors.push(`Candidate ${candidate.id} category ${candidate.categoryId} belongs to domain ${category.domainId}, not ${candidate.domainId}`);
    }

    if (!domainIds.has(candidate.domainId)) {
      errors.push(`Candidate ${candidate.id} belongs to missing domain: ${candidate.domainId}`);
    }

    if (!templateIds.has(candidate.verificationTemplateId)) {
      errors.push(`Candidate ${candidate.id} binds missing verification template: ${candidate.verificationTemplateId}`);
    }
  }

  for (const candidate of candidateLibrary) {
    if (!resultIds.has(candidate.id)) {
      errors.push(`Orphan candidate not included in RESULT_LIBRARY: ${candidate.id}`);
    }
  }

  return {
    ok: errors.length === 0,
    errors,
  };
}

export const validateResultLibrary = validateLibrary;

function validateBaseLibraryFields(label: string, record: ResultCandidate, errors: string[]): void {
  if (record.domain.trim().length === 0) {
    errors.push(`${label} ${record.id} must have domain`);
  }

  if (record.category.trim().length === 0) {
    errors.push(`${label} ${record.id} must have category`);
  }

  if (record.title.trim().length === 0) {
    errors.push(`${label} ${record.id} must have title`);
  }

  if (record.description.trim().length === 0) {
    errors.push(`${label} ${record.id} must have description`);
  }

  if (!record.metadata || typeof record.metadata.verificationTemplateId !== "string") {
    errors.push(`${label} ${record.id} must have valid metadata`);
  }
}

function collectDuplicateIds(label: string, records: readonly { id: string }[], errors: string[]): void {
  const seen = new Set<string>();

  for (const record of records) {
    if (seen.has(record.id)) {
      errors.push(`Duplicate ${label} id: ${record.id}`);
      continue;
    }

    seen.add(record.id);
  }
}
