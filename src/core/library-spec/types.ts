export interface LibraryItemBase<Metadata extends object = Record<string, unknown>> {
  id: string;
  domain: string;
  category: string;
  title: string;
  description: string;
  metadata: Metadata;
}

export interface LibraryValidation {
  ok: boolean;
  errors: string[];
}
