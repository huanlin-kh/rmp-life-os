import type { PlanningAggregate, PlanningEvent } from "../planning-contract";

export interface PlanningTransitionSuccess {
  ok: true;
  aggregate: PlanningAggregate;
  events: PlanningEvent[];
}

export interface PlanningTransitionFailure {
  ok: false;
  code: string;
  message: string;
  aggregate: PlanningAggregate;
  events: [];
}

export type PlanningTransitionResult =
  | PlanningTransitionSuccess
  | PlanningTransitionFailure;
