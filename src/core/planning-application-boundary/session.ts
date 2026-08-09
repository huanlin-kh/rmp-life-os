import { validatePlanningIntent } from "../planning-application-contract";

import type { PlanningIntentHandling } from "./handler";
import type { PlanningEntryAuthorizationResult } from "./types";
import { validatePlanningEntryAuthorizationResult } from "./validate";

export class PlanningApplicationSession {
  private readonly inFlightRequestIds = new Set<string>();

  constructor(private readonly intentHandler: PlanningIntentHandling) {}

  async submit(value: unknown): Promise<PlanningEntryAuthorizationResult> {
    const requestId = extractRequestId(value);
    const validatedIntent = validatePlanningIntent(value);
    if (!validatedIntent.ok) {
      return rejected(requestId, "invalid_contract");
    }

    if (this.inFlightRequestIds.has(requestId)) {
      return rejected(requestId, "duplicate_request");
    }

    this.inFlightRequestIds.add(requestId);
    try {
      const result = await this.intentHandler.handle(validatedIntent.value);
      const validatedResult = validatePlanningEntryAuthorizationResult(result);
      return validatedResult.ok ? validatedResult.value : rejected(requestId, "invalid_contract");
    } catch {
      return rejected(requestId, "invalid_contract");
    } finally {
      this.inFlightRequestIds.delete(requestId);
    }
  }
}

function extractRequestId(value: unknown): string {
  if (
    typeof value === "object" &&
    value !== null &&
    !Array.isArray(value) &&
    "requestId" in value &&
    typeof value.requestId === "string" &&
    value.requestId.trim().length > 0
  ) {
    return value.requestId;
  }
  return "unknown-request";
}

function rejected(
  requestId: string,
  reason: "invalid_contract" | "duplicate_request",
): PlanningEntryAuthorizationResult {
  return {
    boundaryVersion: "1.0.0",
    status: "rejected",
    requestId,
    reason,
  };
}
