import type { PlanningIntent } from "../planning-application-contract";

import type { PlanningEntryAuthorizationResult } from "./types";

export interface PlanningIntentHandling {
  handle(intent: PlanningIntent): Promise<PlanningEntryAuthorizationResult>;
}

export class PlanningEntryHandler implements PlanningIntentHandling {
  async handle(intent: PlanningIntent): Promise<PlanningEntryAuthorizationResult> {
    if (intent.kind === "startPlanning") {
      return {
        boundaryVersion: "1.0.0",
        status: "authorized",
        requestId: intent.requestId,
        intentKind: "startPlanning",
        reason: "start_planning_entry_authorized",
      };
    }

    return {
      boundaryVersion: "1.0.0",
      status: "unavailable",
      requestId: intent.requestId,
      intentKind: intent.kind,
      reason: "planning_unavailable",
    };
  }
}
