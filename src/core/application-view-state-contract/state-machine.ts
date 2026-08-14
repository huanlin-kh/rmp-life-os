import type { ApplicationViewStateStatus } from "./types";

const transitions: Readonly<Record<ApplicationViewStateStatus, readonly ApplicationViewStateStatus[]>> = {
  idle: ["loading", "cancelled"],
  loading: ["success", "empty", "recoverableFailure", "blockingFailure", "cancelled"],
  success: ["loading", "idle"],
  empty: ["loading", "idle"],
  recoverableFailure: ["retrying", "cancelled"],
  retrying: ["success", "empty", "recoverableFailure", "blockingFailure", "cancelled"],
  blockingFailure: ["loading", "idle"],
  cancelled: ["idle", "loading"],
};

export function canTransitionApplicationViewState(
  from: ApplicationViewStateStatus,
  to: ApplicationViewStateStatus,
): boolean {
  return transitions[from].includes(to);
}
