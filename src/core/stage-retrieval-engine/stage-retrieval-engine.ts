import type { ConversationState, Gate, Stage } from "../conversation-state";
import {
  validateEngineResult,
  validatePatchFields,
  type EngineResult,
  type StagePatch,
} from "../engine-contract";
import { STAGE_LIBRARY, type StageDefinition } from "../stage-library";
import { validateStagePatch } from "../stage-contract";

export interface StageRetrievalInput {
  state: ConversationState;
  resultCandidateId?: string;
  verificationTemplateId?: string;
}

export function runStageRetrievalEngine(input: StageRetrievalInput): EngineResult<StagePatch> {
  const activeGoal = input.state.activeGoalId ? input.state.goals[input.state.activeGoalId] : undefined;

  if (!activeGoal) {
    return failure("NO_ACTIVE_GOAL", "No active goal exists for stage retrieval.", "no_active_goal");
  }

  if (!activeGoal.verificationGoal) {
    return failure("NO_VERIFICATION_GOAL", "No verification goal exists on the active goal.", "no_verification_goal");
  }

  if (isMissing(input.resultCandidateId)) {
    return failure("RESULT_CANDIDATE_ID_MISSING", "resultCandidateId is required.", "result_candidate_id_missing");
  }

  if (isMissing(input.verificationTemplateId)) {
    return failure(
      "VERIFICATION_TEMPLATE_ID_MISSING",
      "verificationTemplateId is required.",
      "verification_template_id_missing",
    );
  }

  const stageRoute = STAGE_LIBRARY.find(
    (route) =>
      route.resultCandidateId === input.resultCandidateId &&
      route.verificationTemplateId === input.verificationTemplateId,
  );

  if (!stageRoute) {
    return failure("STAGE_ROUTE_NOT_FOUND", "No StageRoute found in the Stage Library.", "stage_route_not_found");
  }

  const patch: StagePatch = {
    stages: stageRoute.stages.map(toStage),
  };

  if (!validatePatchFields("stage_retrieval", patch) || !validateStagePatch(patch)) {
    return failure("INVALID_STAGE_PATCH", "Stage patch failed contract validation.", "invalid_stage_patch");
  }

  return finalize({
    ok: true,
    engine: "stage_retrieval",
    patch,
    meta: {
      confidence: 1,
      reason: "retrieved_from_stage_library",
    },
  });
}

function isMissing(value: string | undefined): boolean {
  return typeof value !== "string" || value.trim().length === 0;
}

function toStage(stage: StageDefinition, index: number): Stage {
  const status = index === 0 ? "current" : "locked";

  return {
    stageId: stage.stageId,
    name: stage.name,
    evidenceGoal: stage.evidenceGoal,
    gates: stage.gates.map((gate, gateIndex): Gate => ({
      gateId: gate.gateId,
      name: gate.name,
      evidence: gate.evidence,
      status: index === 0 && gateIndex === 0 ? "current" : "locked",
    })),
    status,
  };
}

function failure(code: string, message: string, reason: string): EngineResult<StagePatch> {
  return finalize({
    ok: false,
    engine: "stage_retrieval",
    error: {
      code,
      message,
    },
    meta: {
      reason,
    },
  });
}

function finalize(result: EngineResult<StagePatch>): EngineResult<StagePatch> {
  if (!validateEngineResult(result)) {
    throw new Error("Stage Retrieval Engine result failed contract validation.");
  }

  return result;
}
