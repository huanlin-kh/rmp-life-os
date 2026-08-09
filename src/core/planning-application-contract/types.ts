export const PLANNING_APPLICATION_CONTRACT_VERSION = "1.0.0" as const;
export const PLANNING_APPLICATION_CONTRACT_COMPATIBLE_VERSIONS = [
  PLANNING_APPLICATION_CONTRACT_VERSION,
] as const;

export type PlanningApplicationContractVersion = typeof PLANNING_APPLICATION_CONTRACT_VERSION;

type ContractEnvelope = {
  version: PlanningApplicationContractVersion;
  requestId: string;
};

export type PlanningIntent =
  | (ContractEnvelope & {
      kind: "startPlanning";
    })
  | (ContractEnvelope & {
      kind: "submitGoal";
      goalText: string;
    })
  | (ContractEnvelope & {
      kind: "resumePlanning";
      goalId: string;
    });

type ReadOnlyQueryEnvelope = ContractEnvelope & {
  effect: "read";
};

export type PlanningQuery =
  | (ReadOnlyQueryEnvelope & {
      kind: "getPlanningState";
      goalId?: string;
    })
  | (ReadOnlyQueryEnvelope & {
      kind: "getViewState";
      goalId?: string;
    });

export type PlanningViewStatus =
  | "idle"
  | "collectingGoal"
  | "planning"
  | "ready"
  | "unavailable"
  | "failed";

export type PlanningAvailableAction = "startPlanning" | "submitGoal" | "resumePlanning";

export type PlanningGoalSummary = {
  id: string;
  title: string;
};

export type PlanningViewState = {
  status: PlanningViewStatus;
  title: string;
  message?: string;
  availableActions: PlanningAvailableAction[];
  goal?: PlanningGoalSummary;
};

export type PlanningQueryResult =
  | {
      version: PlanningApplicationContractVersion;
      kind: "success";
      value: PlanningViewState;
    }
  | {
      version: PlanningApplicationContractVersion;
      kind: "loading";
      requestId: string;
    }
  | {
      version: PlanningApplicationContractVersion;
      kind: "empty";
      reason: string;
    }
  | {
      version: PlanningApplicationContractVersion;
      kind: "failure";
      error: {
        code: string;
        message: string;
        retryable: boolean;
      };
    };

export type ContractValidationResult<T> =
  | { ok: true; value: T }
  | { ok: false; error: string };
