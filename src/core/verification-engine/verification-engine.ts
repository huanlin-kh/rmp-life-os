import {
  validateEngineResult,
  validatePatchFields,
  type EngineResult,
  type VerificationInput,
  type VerificationPatch,
} from "../engine-contract";
import { RESULT_LIBRARY, VERIFICATION_TEMPLATE_LIBRARY } from "../result-library";

type VerificationCandidate = {
  title: string;
  verificationTemplateId: string;
};

export function runVerificationEngine(input: VerificationInput): EngineResult<VerificationPatch> {
  const activeGoal = input.state.activeGoalId ? input.state.goals[input.state.activeGoalId] : undefined;

  if (!activeGoal) {
    return failure("NO_ACTIVE_GOAL", "No active goal exists for verification.", "no_active_goal");
  }

  if (!activeGoal.result) {
    return failure("NO_RESULT_SELECTED", "No result has been selected for verification.", "no_result_selected");
  }

  if (input.result !== activeGoal.result) {
    return failure("RESULT_MISMATCH", "Verification result does not match the active goal result.", "result_mismatch");
  }

  const candidate = findCandidate(activeGoal.resultCandidates ?? [], activeGoal.result);

  if (!candidate) {
    return failure("RESULT_CANDIDATE_NOT_FOUND", "No result candidate found for result.", "candidate_not_found");
  }

  const template = VERIFICATION_TEMPLATE_LIBRARY.find((item) => item.id === candidate.verificationTemplateId);

  if (!template) {
    return failure("NO_VERIFICATION_TEMPLATE", "No verification template found.", "template_not_found");
  }

  const patch: VerificationPatch = {
    verificationGoal: template.defaultGoal,
  };

  if (!validatePatchFields("verification", patch)) {
    throw new Error("Verification patch failed contract validation.");
  }

  return finalize({
    ok: true,
    engine: "verification",
    patch,
    meta: {
      confidence: 1,
      reason: "from_verification_template",
    },
  });
}

function findCandidate(activeCandidates: VerificationCandidate[], result: string): VerificationCandidate | undefined {
  return (
    RESULT_LIBRARY.find((candidate) => candidate.title === result) ??
    activeCandidates.find((candidate) => candidate.title === result)
  );
}

function failure(code: string, message: string, reason: string): EngineResult<VerificationPatch> {
  return finalize({
    ok: false,
    engine: "verification",
    error: {
      code,
      message,
    },
    meta: {
      reason,
    },
  });
}

function finalize(result: EngineResult<VerificationPatch>): EngineResult<VerificationPatch> {
  if (!validateEngineResult(result)) {
    throw new Error("Verification engine result failed contract validation.");
  }

  return result;
}
