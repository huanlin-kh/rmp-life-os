import {
  validateEngineResult,
  validatePatchFields,
  type EngineResult,
  type ResultConfirmInput,
  type ResultConfirmPatch,
} from "../engine-contract";
import { runResultDepthGate } from "../result-depth-gate";

type ChoiceResult =
  | { kind: "candidate"; index: number }
  | { kind: "none_of_above" }
  | { kind: "invalid" };

export function runResultConfirmEngine(input: ResultConfirmInput): EngineResult<ResultConfirmPatch> {
  const activeGoal = input.state.activeGoalId ? input.state.goals[input.state.activeGoalId] : undefined;

  if (!activeGoal) {
    return finalize({
      ok: false,
      engine: "result_confirm",
      error: {
        code: "NO_ACTIVE_GOAL",
        message: "No active goal exists for result confirmation.",
      },
      meta: {
        reason: "no_active_goal",
      },
    });
  }

  const candidateSet = input.state.activeCandidateSet ?? activeGoal.activeCandidateSet;

  if (!candidateSet) {
    return finalize({
      ok: false,
      engine: "result_confirm",
      error: {
        code: "NO_ACTIVE_CANDIDATE_SET",
        message: "No active candidate set exists for result confirmation.",
      },
      meta: {
        reason: "no_active_candidate_set",
      },
    });
  }

  if (candidateSet.consumed || candidateSet.status === "consumed") {
    return finalize({
      ok: false,
      engine: "result_confirm",
      error: {
        code: "CANDIDATE_SET_ALREADY_CONSUMED",
        message: "The active candidate set has already been consumed.",
      },
      meta: {
        reason: "candidate_set_already_consumed",
      },
    });
  }

  const choice = parseChoice(input.userChoice);

  if (choice.kind === "none_of_above") {
    return invalidChoice("free_text_pending");
  }

  if (choice.kind === "invalid") {
    return invalidChoice("invalid_result_choice");
  }

  const boundCandidate = candidateSet.candidates[choice.index];

  if (!boundCandidate?.result) {
    return invalidChoice("invalid_result_choice");
  }

  const depth = runResultDepthGate({
    rawInput: activeGoal.rawInput,
    candidateResult: boundCandidate.result,
    activeGoal,
  });

  if (depth.depth !== "actionable_result") {
    return finalize({
      ok: false,
      engine: "result_confirm",
      error: {
        code: "RESULT_DEPTH_NOT_ACTIONABLE",
        message: "Result must pass ResultDepthGate before confirmation.",
      },
      meta: {
        reason: depth.reason,
      },
    });
  }

  const patch: ResultConfirmPatch = {
    result: boundCandidate.result,
  };

  if (!validatePatchFields("result_confirm", patch)) {
    throw new Error("Result confirm patch failed contract validation.");
  }

  return finalize({
    ok: true,
    engine: "result_confirm",
    patch,
    meta: {
      confidence: 1,
      reason: "selected_from_result_candidates",
    },
  });
}

function parseChoice(userChoice: string): ChoiceResult {
  const normalized = userChoice.trim();
  const letterChoice = /^(?:选|选择)?([A-Ea-e])$/.exec(normalized)?.[1]?.toUpperCase();

  if (letterChoice) {
    if (letterChoice === "E") {
      return { kind: "none_of_above" };
    }

    return { kind: "candidate", index: letterChoice.charCodeAt(0) - "A".charCodeAt(0) };
  }

  switch (normalized) {
    case "第一个":
    case "1":
      return { kind: "candidate", index: 0 };
    case "第二个":
    case "2":
      return { kind: "candidate", index: 1 };
    case "第三个":
    case "3":
      return { kind: "candidate", index: 2 };
    case "第四个":
    case "4":
      return { kind: "candidate", index: 3 };
    case "都不是":
    case "以上都不是":
    case "我自己说":
      return { kind: "none_of_above" };
    default:
      return { kind: "invalid" };
  }
}

function invalidChoice(reason: string): EngineResult<ResultConfirmPatch> {
  return finalize({
    ok: false,
    engine: "result_confirm",
    error: {
      code: "INVALID_RESULT_CHOICE",
      message: "Result choice must select one of the active goal result candidates.",
    },
    meta: {
      reason,
    },
  });
}

function finalize(result: EngineResult<ResultConfirmPatch>): EngineResult<ResultConfirmPatch> {
  if (!validateEngineResult(result)) {
    throw new Error("Result confirm engine result failed contract validation.");
  }

  return result;
}
