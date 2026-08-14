import type { SwiftUIIntent } from "../swiftui-intent-contract/types";
import type { ApplicationIntentResult } from "./types";
import { ApplicationIntentHandler } from "./handler";

export class ApplicationIntentSession {
  private readonly completed = new Map<string, ApplicationIntentResult>();
  private readonly inFlight = new Map<string, Promise<ApplicationIntentResult>>();
  private readonly cancelledCorrelations = new Set<string>();

  constructor(private readonly handler: ApplicationIntentHandler) {}

  async dispatch(intent: SwiftUIIntent): Promise<ApplicationIntentResult> {
    const completed = this.completed.get(intent.requestId);
    if (completed) return completed;
    const inFlight = this.inFlight.get(intent.requestId);
    if (inFlight) return inFlight;
    if (intent.operation === "cancel") {
      this.cancelledCorrelations.add(intent.correlationId);
      const result = await this.handler.handle(intent);
      this.completed.set(intent.requestId, result);
      return result;
    }

    const execution = this.handler.handle(intent).then((result) => {
      const delivered = this.cancelledCorrelations.has(intent.correlationId)
        ? { status: "cancelled" as const, requestId: intent.requestId }
        : result;
      this.completed.set(intent.requestId, delivered);
      this.inFlight.delete(intent.requestId);
      return delivered;
    });
    this.inFlight.set(intent.requestId, execution);
    return execution;
  }
}
