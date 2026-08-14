import type { SwiftUIIntent } from "../swiftui-intent-contract/types";
import { validateSwiftUIIntent } from "../swiftui-intent-contract/validate";
import type { ApplicationIntentExecutor, ApplicationIntentResult } from "./types";

export class ApplicationIntentHandler {
  constructor(private readonly executor: ApplicationIntentExecutor) {}

  async handle(value: unknown): Promise<ApplicationIntentResult> {
    const validation = validateSwiftUIIntent(value);
    const requestId = requestIdentity(value);
    if (!validation.ok) {
      return { status: "rejected", requestId, reasonCode: validation.error };
    }
    if (validation.value.operation === "cancel") {
      return { status: "cancelled", requestId: validation.value.requestId };
    }
    try {
      const result = await this.executor.execute(validation.value);
      return {
        status: "succeeded",
        requestId: validation.value.requestId,
        ...(Object.hasOwn(result, "outputVersion") ? { outputVersion: result.outputVersion } : {}),
      };
    } catch {
      return { status: "failed", requestId: validation.value.requestId, reasonCode: "operation_failed" };
    }
  }
}

function requestIdentity(value: unknown): string {
  if (typeof value === "object" && value !== null && "requestId" in value && typeof value.requestId === "string") {
    return value.requestId;
  }
  return "invalid-request";
}
