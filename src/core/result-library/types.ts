import type { LibraryItemBase } from "../library-spec";

export interface ResultDomain {
  id: string;
  title: string;
  description: string;
}

export interface ResultCategory {
  id: string;
  domainId: string;
  title: string;
  description: string;
}

export interface RawResultCandidate {
  id: string;
  domainId: string;
  categoryId: string;
  title: string;
  description: string;
  verificationTemplateId: string;
}

export interface ResultCandidateMetadata {
  verificationTemplateId: string;
}

export interface ResultCandidate extends RawResultCandidate, LibraryItemBase<ResultCandidateMetadata> {}

export interface VerificationTemplate {
  id: string;
  title: string;
  defaultGoal: string;
  variables: string[];
}
