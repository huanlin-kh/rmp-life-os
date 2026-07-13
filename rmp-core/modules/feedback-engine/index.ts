export type RMPFeedback = {
  completed: true;
  evidence: unknown;
  nextStage: "advance";
  confidenceUpdate: 0.1;
};

export function FeedbackEngine(result: unknown): RMPFeedback {
  return {
    completed: true,
    evidence: result,
    nextStage: "advance",
    confidenceUpdate: 0.1,
  };
}
