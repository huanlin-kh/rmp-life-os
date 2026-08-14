import type { SwiftUIIntent } from "../swiftui-intent-contract/types";

export type ApplicationIntentExecution = { outputVersion?: number | null };
export type ApplicationIntentExecutor = {
  execute(intent: SwiftUIIntent): Promise<ApplicationIntentExecution>;
};

export type ApplicationIntentResult = {
  status: "succeeded" | "rejected" | "failed" | "cancelled";
  requestId: string;
  reasonCode?: string;
  outputVersion?: number | null;
};
