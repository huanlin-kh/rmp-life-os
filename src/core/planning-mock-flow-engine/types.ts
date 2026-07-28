import type {
  PlanningMockFlowEffect,
  PlanningMockFlowError,
  PlanningMockFlowRoute,
  PlanningMockFlowState,
} from "../planning-mock-flow-contract";

export type PlanningMockFlowEngineEvent =
  | {
      readonly type: "goal_analysis_ready";
      readonly requestId: string;
      readonly requestFingerprint: string;
    }
  | {
      readonly type: "position_follow_up_required";
      readonly requestId: string;
      readonly requestFingerprint: string;
    }
  | {
      readonly type: "position_confirmed";
      readonly requestId: string;
      readonly requestFingerprint: string;
      readonly currentStageId: string;
    }
  | {
      readonly type: "current_quest_confirmed";
      readonly requestId: string;
      readonly requestFingerprint: string;
    }
  | {
      readonly type: "milestones_confirmed";
      readonly requestId: string;
      readonly requestFingerprint: string;
    }
  | {
      readonly type: "steps_confirmed";
      readonly requestId: string;
      readonly requestFingerprint: string;
      readonly milestoneId: string;
    }
  | {
      readonly type: "today_link_confirmed";
      readonly requestId: string;
      readonly stepId: string;
    }
  | {
      readonly type: "request_failed";
      readonly requestId: string;
      readonly requestFingerprint: string;
      readonly error: PlanningMockFlowError;
    }
  | {
      readonly type: "response_stale";
      readonly requestId: string;
      readonly requestFingerprint: string;
    };

export interface PlanningMockFlowTransitionResult {
  readonly accepted: boolean;
  readonly code: string;
  readonly state: PlanningMockFlowState;
  readonly nextRoute: PlanningMockFlowRoute | null;
  readonly effects: readonly PlanningMockFlowEffect[];
}
