import { validateLibrary } from "./validate-library";
import type { StageLibraryValidation } from "./types";

export function validateStageLibrary(): StageLibraryValidation {
  return validateLibrary();
}

export { validateLibrary };
