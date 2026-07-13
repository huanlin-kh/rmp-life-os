import { BlueprintEngine } from "../modules/blueprint-engine";
import { IntentEngine } from "../modules/intent-engine";
import { ResultEngine } from "../modules/result-engine";
import { StateManager } from "../modules/state-manager";
import { VerificationEngine } from "../modules/verification-engine";
import { createConversationState } from "../../lib/rmp-conversation-state/conversation-state";
import type { Domain, RMPState } from "./rmp-types";

export function RMPOrchestrator(input: string, state: RMPState): RMPState {
  const intent = IntentEngine({ state: createConversationState(), userInput: input });
  const domain = toLegacyDomain(intent.domain);

  if (domain === "unknown" || domain === "vision") {
    return StateManager.update(state, {
      input,
      domain,
      result: null,
      verificationGoal: null,
      stages: [],
      currentStage: null,
      status: "clarify",
    });
  }

  const result = ResultEngine(domain)[0] ?? null;
  if (!result) {
    return StateManager.update(state, {
      input,
      domain,
      result: null,
      verificationGoal: null,
      stages: [],
      currentStage: null,
      status: "clarify",
    });
  }

  const verification = VerificationEngine(result);
  const blueprint = BlueprintEngine(verification);

  return StateManager.update(state, {
    input,
    domain,
    result,
    verificationGoal: verification,
    stages: blueprint.stages,
    currentStage: 0,
    status: "action",
  });
}

function toLegacyDomain(domain: string): Domain {
  switch (domain) {
    case "wealth_income":
      return "wealth";
    case "career_job":
      return "career";
    case "startup_business":
      return "startup";
    case "health_weight":
    case "appearance":
      return "health";
    case "life_direction":
    case "emotion_state":
      return "vision";
    default:
      return "unknown";
  }
}
