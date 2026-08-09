export const PLANNING_ENTRY_BOUNDARY_VERSION = "1.0.0" as const;

export type PlanningEntryBoundaryVersion = typeof PLANNING_ENTRY_BOUNDARY_VERSION;

export type PlanningEntryAuthorizationResult =
  | {
      boundaryVersion: PlanningEntryBoundaryVersion;
      status: "authorized";
      requestId: string;
      intentKind: "startPlanning";
      reason: "start_planning_entry_authorized";
    }
  | {
      boundaryVersion: PlanningEntryBoundaryVersion;
      status: "rejected";
      requestId: string;
      reason: "invalid_contract" | "duplicate_request";
    }
  | {
      boundaryVersion: PlanningEntryBoundaryVersion;
      status: "unavailable";
      requestId: string;
      intentKind: "submitGoal" | "resumePlanning";
      reason: "planning_unavailable";
    };

export type PlanningEntryValidationResult =
  | { ok: true; value: PlanningEntryAuthorizationResult }
  | { ok: false; error: string };
