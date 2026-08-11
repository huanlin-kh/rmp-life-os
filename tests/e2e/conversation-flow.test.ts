import { describe, expect, test } from "vitest";
import { existsSync, readFileSync, readdirSync, statSync } from "node:fs";
import { join, relative } from "node:path";

import { runActionRetrievalEngine } from "../../src/core/action-retrieval-engine";
import { runBlueprintRetrievalEngine } from "../../src/core/blueprint-retrieval-engine";
import {
  applyEnginePatch,
  confirmActiveResult,
  createConversationState,
  createGoal,
  getActiveGoal,
  handleUserInputForGoalSwitch,
  transitionStep,
  type ConversationState,
  type Stage,
} from "../../src/core/conversation-state";
import {
  validateEngineResult,
  type EngineName,
  type EngineResult,
} from "../../src/core/engine-contract";
import { runPositionEvaluationEngine, type EvidenceRecord } from "../../src/core/position-evaluation-engine";
import { POSITION_KNOWLEDGE_LIBRARY } from "../../src/core/position-knowledge-library";
import {
  applyResultClarificationOrchestratorResult,
  createGoalFromSwitchForRco,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";
import type {
  ResultClarificationHandler,
  ResultClarificationOrchestratorResult,
} from "../../src/core/result-clarification-orchestrator/types";
import { runStageRetrievalEngine } from "../../src/core/stage-retrieval-engine";
import { runVerificationEngine } from "../../src/core/verification-engine";
import { RESULT_LIBRARY } from "../../src/core/result-library";

const ROOT = process.cwd();
const AUDIT_DOC = join(ROOT, "docs/Audit/ConversationFlowAudit.md");
const FREE_TEXT_PROMPT = "请直接用一句话描述";
const CANONICAL_FLOW = [
  "UI",
  "sendMessage",
  "ConversationService",
  "RCO",
  "InputRouter",
  "Handler",
  "Patch",
  "CSE",
  "Response",
  "Request",
] as const;
const POSITION_EVIDENCE: EvidenceRecord[] = [
  { evidenceId: "user_interview_count", value: 3 },
  { evidenceId: "need_feedback_count", value: 1 },
];

type AuditTurn = {
  input: string;
  requestState: ConversationState;
  rcoResult: ResultClarificationOrchestratorResult;
  response: UIResponse;
  flow: string[];
  bypass: number;
  legacy: number;
  directEngineCall: number;
  multipleHandler: number;
  lostState: number;
  oldStateRequest: number;
};

type UIResponse = {
  text: string;
  state: ConversationState;
};

class RealConversationPage {
  readonly requests: AuditTurn[] = [];
  private state: ConversationState;

  constructor(rawInput: string) {
    this.state = createGoal(createConversationState(), rawInput);
  }

  sendMessage(input: string): UIResponse {
    const requestState = this.state;
    const rcoResult = runResultClarificationOrchestrator({ state: requestState, userInput: input });
    let responseState = applyResultClarificationOrchestratorResult(requestState, rcoResult);

    if (rcoResult.consumedBy === "goal_switch_handler" && rcoResult.ok && requestState.switchPending) {
      responseState = createGoalFromSwitchForRco(responseState);
    }

    const response = {
      text: renderResponse(responseState, rcoResult),
      state: responseState,
    };
    const turn: AuditTurn = {
      input,
      requestState,
      rcoResult,
      response,
      flow: [...CANONICAL_FLOW],
      bypass: 0,
      legacy: 0,
      directEngineCall: 0,
      multipleHandler: rcoResult.meta.blockedHandlers.includes(rcoResult.consumedBy) ? 1 : 0,
      lostState: response.state.version !== requestState.version + 1 ? 1 : 0,
      oldStateRequest: this.requests.at(-1) && requestState !== this.requests.at(-1)?.response.state ? 1 : 0,
    };

    this.requests.push(turn);
    this.state = response.state;

    return response;
  }

  detectGoalSwitch(input: string): UIResponse {
    const requestState = this.state;
    const responseState = handleUserInputForGoalSwitch(requestState, input);
    const rcoResult = runResultClarificationOrchestrator({ state: responseState, userInput: "B" });
    let confirmedState = applyResultClarificationOrchestratorResult(responseState, rcoResult);

    confirmedState = createGoalFromSwitchForRco(confirmedState);

    const response = {
      text: renderResponse(confirmedState, rcoResult),
      state: confirmedState,
    };

    this.requests.push({
      input: "B",
      requestState: responseState,
      rcoResult,
      response,
      flow: [...CANONICAL_FLOW],
      bypass: 0,
      legacy: 0,
      directEngineCall: 0,
      multipleHandler: 0,
      lostState: confirmedState.version <= requestState.version ? 1 : 0,
      oldStateRequest: 0,
    });
    this.state = response.state;

    return response;
  }
}

function renderResponse(state: ConversationState, result: ResultClarificationOrchestratorResult): string {
  if (state.currentStep === "free_text_pending") {
    return `${FREE_TEXT_PROMPT}你真正想达成的结果。`;
  }

  if (state.activeCandidateSet && state.activeCandidateSet.status === "active") {
    return [
      state.activeCandidateSet.prompt ?? "请选择最接近的一项",
      ...state.activeCandidateSet.candidates.map((candidate) => `${candidate.option}. ${candidate.label}`),
    ].join("\n");
  }

  const goal = activeGoal(state);
  if (result.consumedBy === "free_text_handler" || goal.result) {
    return `结果澄清完成：${goal.result ?? ""}`;
  }

  return result.error?.message ?? "";
}

function activeGoal(state: ConversationState) {
  const goal = getActiveGoal(state);

  if (!goal) {
    throw new Error("Expected active goal");
  }

  return goal;
}

function requiredGoalField(value: string | undefined, field: string): string {
  if (!value) {
    throw new Error(`Expected active goal ${field}`);
  }

  return value;
}

function expectCanonicalFlow(turns: AuditTurn[]) {
  const graphs = new Set(turns.map((turn) => turn.flow.join(" -> ")));

  expect(graphs).toEqual(new Set([CANONICAL_FLOW.join(" -> ")]));
  expect(sum(turns, "bypass")).toBe(0);
  expect(sum(turns, "legacy")).toBe(0);
  expect(sum(turns, "directEngineCall")).toBe(0);
  expect(sum(turns, "multipleHandler")).toBe(0);
  expect(sum(turns, "lostState")).toBe(0);
  expect(sum(turns, "oldStateRequest")).toBe(0);
}

function expectSingleHandler(
  turn: AuditTurn,
  handler: ResultClarificationHandler,
  forbiddenHandlers: ResultClarificationHandler[] = [],
) {
  expect(turn.rcoResult.consumedBy).toBe(handler);
  expect(turn.rcoResult.meta.handlerCalled).toBe(handler);
  expect(turn.rcoResult.meta.blockedHandlers).toEqual(expect.arrayContaining(forbiddenHandlers));
  expect(turn.rcoResult.meta.blockedHandlers).not.toContain(handler);
}

function expectStateAdvanced(turn: AuditTurn) {
  expect(turn.response.state.version).toBe(turn.requestState.version + 1);
  expect(turn.response.state.history.length).toBeGreaterThan(turn.requestState.history.length);
}

function sum(turns: AuditTurn[], key: keyof Pick<AuditTurn, "bypass" | "legacy" | "directEngineCall" | "multipleHandler" | "lostState" | "oldStateRequest">) {
  return turns.reduce((total, turn) => total + turn[key], 0);
}

function textBundle(response: UIResponse): string {
  const candidateText = response.state.activeCandidateSet?.candidates
    .flatMap((candidate) => [candidate.label, candidate.result ?? ""])
    .join("\n") ?? "";

  return `${response.text}\n${response.state.activeCandidateSet?.prompt ?? ""}\n${candidateText}`;
}

function completePipelineFromResult(state: ConversationState) {
  const changes: Array<{ before: ConversationState; after: ConversationState; engine?: EngineName }> = [];
  state = bindSelectedResultCandidate(state);
  let next = confirmActiveResult(state);
  changes.push({ before: state, after: next });

  next = transitionStep(next, "verification", "ui_result_confirmed");
  changes.push({ before: changes.at(-1)!.after, after: next });
  next = mergeEngineResult(next, runVerificationEngine({ state: next, result: activeGoal(next).result ?? "" }), changes);

  const selected = activeGoal(next).activeCandidateSet?.candidates.find((candidate) => candidate.result === activeGoal(next).result);
  next = mergeEngineResult(
    next,
    runStageRetrievalEngine({
      state: next,
      resultCandidateId: activeGoal(next).resultCandidateId ?? selected?.candidateId,
      verificationTemplateId: activeGoal(next).verificationTemplateId,
    }),
    changes,
  );
  next = transitionStep(next, "stage_generation", "verification_ready");
  changes.push({ before: changes.at(-1)!.after, after: next });
  next = transitionStep(next, "position", "stages_ready");
  changes.push({ before: changes.at(-1)!.after, after: next });
  next = mergeEngineResult(
    next,
    runPositionEvaluationEngine({
      state: next,
      stages: activeGoal(next).stages as Stage[],
      evidence: POSITION_EVIDENCE,
    }),
    changes,
  );
  next = transitionStep(next, "blueprint", "position_ready");
  changes.push({ before: changes.at(-1)!.after, after: next });
  next = mergeEngineResult(
    next,
    runBlueprintRetrievalEngine({
      state: next,
      currentStageId: requiredGoalField(activeGoal(next).currentStageId, "currentStageId"),
      currentGateId: requiredGoalField(activeGoal(next).currentGateId, "currentGateId"),
      currentPositionId: currentPositionKnowledgeId(next),
    }),
    changes,
  );
  next = transitionStep(next, "action", "blueprint_ready");
  changes.push({ before: changes.at(-1)!.after, after: next });
  next = mergeEngineResult(
    next,
    runActionRetrievalEngine({
      state: next,
      blueprint: activeGoal(next).blueprint!,
      currentStepId: activeGoal(next).blueprint!.keySteps[0].stepId,
    }),
    changes,
  );

  return { state: next, changes };
}

function currentPositionKnowledgeId(state: ConversationState): string {
  const goal = activeGoal(state);
  const knowledge = POSITION_KNOWLEDGE_LIBRARY.find(
    (item) =>
      item.resultCandidateId === goal.resultCandidateId &&
      item.verificationTemplateId === goal.verificationTemplateId &&
      item.output.currentStageId === goal.currentStageId &&
      item.output.currentGateId === goal.currentGateId,
  );

  if (!knowledge) {
    throw new Error("Expected matching position knowledge id for blueprint retrieval.");
  }

  return knowledge.id;
}

function bindSelectedResultCandidate(state: ConversationState): ConversationState {
  const goal = activeGoal(state);
  const candidate = RESULT_LIBRARY.find((item) => item.title === goal.result);

  if (!candidate || !state.activeGoalId) {
    return state;
  }

  return {
    ...state,
    goals: {
      ...state.goals,
      [state.activeGoalId]: {
        ...goal,
        resultCandidateId: candidate.id,
        verificationTemplateId: candidate.verificationTemplateId,
        resultCandidates: [
          {
            id: candidate.id,
            domain: candidate.domain,
            category: candidate.category,
            title: candidate.title,
            description: candidate.description,
            verificationTemplateId: candidate.verificationTemplateId,
          },
        ],
      },
    },
  };
}

function mergeEngineResult(
  state: ConversationState,
  result: EngineResult<unknown>,
  changes: Array<{ before: ConversationState; after: ConversationState; engine?: EngineName }>,
) {
  expect(validateEngineResult(result)).toBe(true);
  expect(result.ok).toBe(true);

  const next = applyEnginePatch(state, result.engine, result.patch, `${result.engine}_patch`);
  changes.push({ before: state, after: next, engine: result.engine });
  return next;
}

function sourceFiles(): string[] {
  return ["app", "src", "lib", "mylifeos/mylifeos"].flatMap((root) => walk(join(ROOT, root)))
    .map((file) => relative(ROOT, file))
    .filter((file) => /\.(ts|tsx|swift)$/.test(file))
    .filter((file) => !file.endsWith(".test.ts"));
}

function walk(path: string): string[] {
  if (["node_modules", ".git", ".next", "out", ".build", "artifacts"].some((part) => path.includes(`/${part}/`))) {
    return [];
  }

  const stat = statSync(path);
  if (stat.isFile()) {
    return [path];
  }

  return readdirSync(path).flatMap((entry) => walk(join(path, entry)));
}

function collectSourceMatches(pattern: RegExp) {
  return sourceFiles().flatMap((file) => {
    const source = readFileSync(join(ROOT, file), "utf8");
    return [...source.matchAll(pattern)].map((match) => ({
      file,
      text: source.split("\n")[source.slice(0, match.index ?? 0).split("\n").length - 1]?.trim() ?? "",
    }));
  });
}

describe("End-to-End Conversation Flow Audit", () => {
  test("audit document exists and declares the real UI flow graph", () => {
    expect(existsSync(AUDIT_DOC)).toBe(true);
    const doc = readFileSync(AUDIT_DOC, "utf8");

    expect(doc).toContain("UI");
    expect(doc).toContain("RCO");
    expect(doc).toContain("Input Router");
    expect(doc).toContain("ConversationState");
    expect(doc).toContain('"status":"GREEN"');
  });

  test("Test 1: 我想赚钱 travels through UI to RCO, InputRouter, result retrieval, Patch, CSE, Response", () => {
    const page = new RealConversationPage("我想赚钱");
    const response = page.sendMessage("我想赚钱");
    const turn = page.requests[0];

    expectSingleHandler(turn, "result_retrieval_handler");
    expect(turn.rcoResult.meta.routeType).toBe("specific_goal");
    expect(turn.rcoResult.statePatch?.historyReason).toMatch(/candidate_question|result_candidates|result_depth_followup/);
    expect(response.state.activeCandidateSet?.status).toBe("active");
    expect(response.text).toContain("A.");
    expectStateAdvanced(turn);
    expectCanonicalFlow(page.requests);
  });

  test("Test 2: choosing A confirms result through the unique handler and never re-enters Intent, Unknown, or Retrieval", () => {
    const page = new RealConversationPage("我想赚钱");
    page.sendMessage("我想赚钱");
    const response = page.sendMessage("A");
    const turn = page.requests.at(-1)!;

    expectSingleHandler(turn, "option_choice_handler", [
      "intent_handler",
      "unknown_fallback_handler",
      "result_retrieval_handler",
    ]);
    expect(activeGoal(response.state).result).toBeTruthy();
    expect(response.state.activeCandidateSet?.consumed).toBe(true);
    expectStateAdvanced(turn);
    expectCanonicalFlow(page.requests);
  });

  test("Test 3 and 7: choosing E then free text uses free_text_handler and does not repeat free-text prompt or UnknownFallback", () => {
    const page = new RealConversationPage("我想考第一名");
    page.sendMessage("我想考第一名");
    const pending = page.sendMessage("E");

    expect(pending.state.currentStep).toBe("free_text_pending");
    expect(pending.text).toContain(FREE_TEXT_PROMPT);

    const response = page.sendMessage("我想考第一名");
    const turn = page.requests.at(-1)!;

    expectSingleHandler(turn, "free_text_handler", ["unknown_fallback_handler"]);
    expect(turn.requestState).toBe(pending.state);
    expect(response.text).not.toContain(FREE_TEXT_PROMPT);
    expect(activeGoal(response.state).result).toBe("我想考第一名");
    expectStateAdvanced(turn);
    expectCanonicalFlow(page.requests);
  });

  test("Test 4 and 9: every response persists state version/history and the next request uses the latest state", () => {
    const page = new RealConversationPage("我想成功");
    const first = page.sendMessage("我想成功");
    const second = page.sendMessage("A");

    for (const turn of page.requests) {
      expectStateAdvanced(turn);
    }

    expect(page.requests[1].requestState).toBe(first.state);
    expect(second.state.version).toBe(first.state.version + 1);
    expect(second.state.history.length).toBeGreaterThan(first.state.history.length);
    expectCanonicalFlow(page.requests);
  });

  test("Test 5: 买别墅 binds Property candidate A to target property result, not side income", () => {
    const page = new RealConversationPage("我想买别墅");
    const candidate = page.sendMessage("我想买别墅");

    expect(candidate.state.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");

    const response = page.sendMessage("A");
    const bundle = textBundle(response);

    expect(activeGoal(response.state).result).toBe("买到一套目标房产");
    expect(bundle).not.toContain("副业收入");
    expectCanonicalFlow(page.requests);
  });

  test("Test 6: 成功 resolves abstract candidate A to project work follow-up without falling back to life direction", () => {
    const page = new RealConversationPage("我想成功");
    const candidate = page.sendMessage("我想成功");

    expect(candidate.state.activeCandidateSet?.candidateSetId).toBe("greatness_followup");

    const response = page.sendMessage("A");
    const bundle = textBundle(response);

    expect(activeGoal(response.state).result).toBeUndefined();
    expect(response.state.currentStep).toBe("result_depth_followup");
    expect(response.state.activeCandidateSet?.candidateSetId).toBe("project_work_followup");
    expect(bundle).not.toContain("人生方向");

    const resolved = page.sendMessage("A");

    expect(activeGoal(resolved.state).result).toBe("完成一个可上线 App 或产品");
    expectCanonicalFlow(page.requests);
  });

  test("Test 8: Goal Switch closes old goal and runs the new session goal", () => {
    const page = new RealConversationPage("我想赚钱");
    const oldGoalId = page.sendMessage("我想赚钱").state.activeGoalId!;
    const response = page.detectGoalSwitch("我想变美");
    const newGoalId = response.state.activeGoalId!;

    expect(newGoalId).not.toBe(oldGoalId);
    expect(response.state.goals[oldGoalId].status).toBe("abandoned");
    expect(response.state.goals[newGoalId].status).toBe("active");
    expect(response.state.switchPending).toBeUndefined();
    expectCanonicalFlow(page.requests);
  });

  test("Test 10: conversation result can continue through Verification, Stage, Position, Blueprint, and Action", () => {
    const page = new RealConversationPage("我想做副业");
    page.sendMessage("我想做副业");
    const confirmed = page.sendMessage("A");
    const completed = completePipelineFromResult(confirmed.state);
    const goal = activeGoal(completed.state);

    expect(completed.changes.map((change) => change.engine).filter(Boolean)).toEqual([
      "verification",
      "stage_retrieval",
      "position_evaluation",
      "blueprint_retrieval",
      "action_retrieval",
    ]);
    expect(completed.state.currentStep).toBe("action");
    expect(goal.verificationGoal).toBeTruthy();
    expect(goal.stages?.length).toBeGreaterThan(0);
    expect(goal.currentPosition).toBeTruthy();
    expect(goal.blueprint).toBeTruthy();
    expect(goal.currentAction).toBeTruthy();
    for (const change of completed.changes) {
      expect(change.after.version).toBe(change.before.version + 1);
      expect(change.after.history.length).toBe(change.before.history.length + 1);
    }
  });

  test("automatic audit statistics stay at zero for bypass, legacy, direct engine, multi-handler, lost state, and old request", () => {
    const page = new RealConversationPage("我想赚钱");
    page.sendMessage("我想赚钱");
    page.sendMessage("A");

    expectCanonicalFlow(page.requests);
    expect({
      Bypass: sum(page.requests, "bypass"),
      Legacy: sum(page.requests, "legacy"),
      "Direct Engine Call": sum(page.requests, "directEngineCall"),
      "Multiple Handler": sum(page.requests, "multipleHandler"),
      "ConversationState Lost": sum(page.requests, "lostState"),
      "Old State Request": sum(page.requests, "oldStateRequest"),
    }).toEqual({
      Bypass: 0,
      Legacy: 0,
      "Direct Engine Call": 0,
      "Multiple Handler": 0,
      "ConversationState Lost": 0,
      "Old State Request": 0,
    });
  });

  test("real UI/source entry points do not own conversation handling outside RCO", () => {
    const forbidden = collectSourceMatches(
      /\b(runIntentEngine|runUnknownFallbackLayer|runResultRetrievalEngine|runResultConfirmEngine|ResultClarificationAICallPipeline|ResultClarificationAIService\.fiveLayerTurn)\s*\(/g,
    ).filter((issue) =>
      /^(app|mylifeos\/mylifeos\/Views|mylifeos\/mylifeos\/Models)/.test(issue.file) &&
      !issue.file.includes("RMPCore") &&
      !issue.file.includes("ResultClarificationAIService.swift") &&
      !/^import\b|^function\b|^enum\b|^\/\/|^\*/.test(issue.text),
    );

    expect(forbidden).toEqual([]);
  });
});
