import { describe, expect, test } from "vitest";
import { readFileSync } from "node:fs";

import {
  createConversationState,
  createGoal,
  type ConversationState,
} from "../../src/core/conversation-state";
import { routeInput } from "../../src/core/input-router";
import {
  handleResultClarificationInput,
  runResultClarificationPipeline,
} from "../../src/core/kernel";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";
import type { ResultClarificationHandler } from "../../src/core/result-clarification-orchestrator/types";

const FREE_TEXT_PROMPT = "请直接用一句话描述";
const LIFE_DIRECTION_TEXT = "找到明确人生方向";
const SIDE_INCOME_TEXT = "副业收入";
const SIDE_INCOME_QUESTION = "你更想通过它获得哪种收入";
const EXECUTION_RESULT = "连续执行计划30天";

type KnownBugMetadata = {
  bugId: string;
  rawInput?: string;
  flow: string[];
  expectedState: string;
  forbiddenTexts: string[];
  expectedHandler: ResultClarificationHandler | "runResultClarificationOrchestrator";
  expectedStep: string;
  reason: string;
};

function metadata(meta: KnownBugMetadata): KnownBugMetadata {
  expect(meta.bugId).toMatch(/^Bug \d+$/);
  expect(meta.flow.length).toBeGreaterThan(0);
  expect(meta.expectedState.length).toBeGreaterThan(0);
  expect(meta.forbiddenTexts).toBeDefined();
  expect(meta.expectedHandler.length).toBeGreaterThan(0);
  expect(meta.expectedStep.length).toBeGreaterThan(0);
  expect(meta.reason.length).toBeGreaterThan(0);

  return meta;
}

function activeGoal(state: ConversationState) {
  if (!state.activeGoalId) {
    throw new Error("Expected active goal");
  }

  return state.goals[state.activeGoalId];
}

function stateText(state: ConversationState): string {
  const candidateText = state.activeCandidateSet?.candidates
    .flatMap((candidate) => [candidate.label, candidate.result ?? "", candidate.mappedDomain ?? "", candidate.intentType ?? ""])
    .join("\n") ?? "";
  const goal = state.activeGoalId ? state.goals[state.activeGoalId] : undefined;

  return [
    state.currentStep,
    state.activeCandidateSet?.candidateSetId ?? "",
    state.activeCandidateSet?.prompt ?? "",
    goal?.domain ?? "",
    goal?.intentType ?? "",
    goal?.result ?? "",
    candidateText,
  ].join("\n");
}

function expectForbiddenTextsAbsent(text: string, forbiddenTexts: string[]) {
  for (const forbiddenText of forbiddenTexts) {
    expect(text).not.toContain(forbiddenText);
  }
}

function startRealUISession(rawInput: string) {
  let state = createGoal(createConversationState(), rawInput);
  const requests: Array<{
    input: string;
    requestState: ConversationState;
    rcoResult: ReturnType<typeof runResultClarificationOrchestrator>;
    response: { state: ConversationState; text: string };
  }> = [];

  function sendMessage(input: string) {
    const requestState = state;
    const rcoResult = runResultClarificationOrchestrator({ state: requestState, userInput: input });
    const nextState = applyResultClarificationOrchestratorResult(requestState, rcoResult);
    const response = {
      state: nextState,
      text: renderUIFromState(nextState, rcoResult.consumedBy),
    };

    requests.push({ input, requestState, rcoResult, response });
    state = response.state;

    return response;
  }

  return { requests, sendMessage };
}

function renderUIFromState(state: ConversationState, consumedBy: ResultClarificationHandler): string {
  if (state.currentStep === "free_text_pending") {
    return `${FREE_TEXT_PROMPT}你真正想达成的结果。`;
  }

  if (state.activeCandidateSet?.status === "active") {
    return [
      state.activeCandidateSet.prompt ?? "请选择最接近的一项",
      ...state.activeCandidateSet.candidates.map((candidate) => `${candidate.option}. ${candidate.label}`),
    ].join("\n");
  }

  if (consumedBy === "free_text_handler" || activeGoal(state).result) {
    return `结果澄清完成：${activeGoal(state).result ?? ""}`;
  }

  return "";
}

function runRcoTurn(state: ConversationState, input: string) {
  const result = runResultClarificationOrchestrator({ state, userInput: input });
  return {
    result,
    state: applyResultClarificationOrchestratorResult(state, result),
  };
}

function expectPromptStateClosed(response: { state: ConversationState; text: string }) {
  if (response.text.includes(FREE_TEXT_PROMPT)) {
    expect(response.state.currentStep).toBe("free_text_pending");
  }
}

describe("Known Bug Regression Suite: result clarification", () => {
  test("Bug 1: Unknown 默认人生方向", () => {
    const spec = metadata({
      bugId: "Bug 1",
      rawInput: "我想成功",
      flow: ["我想成功"],
      expectedState: "greatness_followup candidates, no default life_direction",
      forbiddenTexts: [LIFE_DIRECTION_TEXT],
      expectedHandler: "unknown_fallback_handler",
      expectedStep: "result_depth_followup",
      reason: "abstract success must branch to candidates instead of defaulting to life direction.",
    });

    const route = routeInput({ state: createConversationState(), userInput: spec.rawInput! });
    const result = runResultClarificationPipeline({ rawInput: spec.rawInput!, userChoice: "" });

    expect(route.routeType).toBe("abstract_wish");
    expect(route.candidateSetId).toBe("abstract_success");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    expect(result.state.currentStep).toBe(spec.expectedStep);
    expect(result.state.history.at(-1)?.patch).toMatchObject({ historyReason: "result_depth_followup_asked" });
    expectForbiddenTextsAbsent(stateText(result.state), spec.forbiddenTexts);
  });

  test("Bug 2: 没有案例库时乱兜底", () => {
    const spec = metadata({
      bugId: "Bug 2",
      rawInput: "我想出国留学",
      flow: ["我想出国留学"],
      expectedState: "study_abroad candidate set",
      forbiddenTexts: [LIFE_DIRECTION_TEXT],
      expectedHandler: "result_retrieval_handler",
      expectedStep: "unknown_disambiguation",
      reason: "study abroad must resolve to留学 candidates instead of life direction.",
    });

    const route = routeInput({ state: createConversationState(), userInput: spec.rawInput! });
    const result = runResultClarificationPipeline({ rawInput: spec.rawInput!, userChoice: "" });

    expect(route.routeType).toBe("specific_goal");
    expect(route.candidateSetId).toBe("study_abroad");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("study_abroad");
    expect(result.state.currentStep).toBe(spec.expectedStep);
    expect(result.state.activeCandidateSet?.candidates.some((candidate) => candidate.mappedDomain === "study_abroad")).toBe(true);
    expectForbiddenTextsAbsent(stateText(result.state), spec.forbiddenTexts);
  });

  test("Bug 3: 有底气重复提问", () => {
    const spec = metadata({
      bugId: "Bug 3",
      rawInput: "我想有底气",
      flow: ["我想有底气", "A"],
      expectedState: "selected result without consecutive duplicate questionId",
      forbiddenTexts: [],
      expectedHandler: "option_choice_handler",
      expectedStep: "result_confirming",
      reason: "option selection must consume the active question instead of asking it again.",
    });

    const initial = runResultClarificationPipeline({ rawInput: spec.rawInput!, userChoice: "" }).state;
    const { result, state } = runRcoTurn(initial, "A");
    const questionAskedIds = state.history
      .filter((item) => item.reason === "candidate_question_asked")
      .map((item) => item.questionId)
      .filter(Boolean);

    expect(result.consumedBy).toBe(spec.expectedHandler);
    expect(state.currentStep).toBe(spec.expectedStep);
    expect(activeGoal(state).result).toBeTruthy();
    expect(state.lastError?.code).not.toBe("REPEATED_QUESTION");
    for (let index = 1; index < questionAskedIds.length; index += 1) {
      expect(questionAskedIds[index]).not.toBe(questionAskedIds[index - 1]);
    }
  });

  test("Bug 4: E 后自由输入没有被消费", () => {
    const spec = metadata({
      bugId: "Bug 4",
      rawInput: "我想考第一名",
      flow: ["我想考第一名", "E", "我想考第一名"],
      expectedState: "activeGoal.result is the second sentence and step leaves free_text_pending",
      forbiddenTexts: [FREE_TEXT_PROMPT],
      expectedHandler: "free_text_handler",
      expectedStep: "result_confirming",
      reason: "free text after E must be consumed by free_text_handler.",
    });

    const ui = startRealUISession(spec.rawInput!);
    ui.sendMessage("我想考第一名");
    ui.sendMessage("E");
    const response = ui.sendMessage("我想考第一名");
    const request = ui.requests.at(-1)!;

    expect(request.rcoResult.consumedBy).toBe(spec.expectedHandler);
    expect(activeGoal(response.state).result).toBe("我想考第一名");
    expect(response.state.currentStep).toBe(spec.expectedStep);
    expect(response.state.currentStep).not.toBe("free_text_pending");
    expectForbiddenTextsAbsent(response.text, spec.forbiddenTexts);
  });

  test("Bug 5: 我想收获爱情 E 后死循环", () => {
    const spec = metadata({
      bugId: "Bug 5",
      rawInput: "我想收获爱情",
      flow: ["我想收获爱情", "E", "我想收获爱情"],
      expectedState: "relationship free text is still too broad and asks depth follow-up",
      forbiddenTexts: [FREE_TEXT_PROMPT],
      expectedHandler: "free_text_handler",
      expectedStep: "result_depth_followup",
      reason: "relationship flow must exit free_text_pending after the next sentence.",
    });

    const ui = startRealUISession(spec.rawInput!);
    ui.sendMessage("我想收获爱情");
    ui.sendMessage("E");
    const response = ui.sendMessage("我想收获爱情");
    const request = ui.requests.at(-1)!;

    expect(request.rcoResult.consumedBy).toBe(spec.expectedHandler);
    expect(activeGoal(response.state).result).toBeUndefined();
    expect(response.state.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    expect(response.state.currentStep).toBe(spec.expectedStep);
    expectForbiddenTextsAbsent(response.text, spec.forbiddenTexts);
  });

  test("Bug 6: A/B/C/D 选择失效", () => {
    const spec = metadata({
      bugId: "Bug 6",
      rawInput: "我想有选择权",
      flow: ["activeCandidateSet: A 经济选择权 -> 获得经济选择权", "A"],
      expectedState: "candidate A result saved and candidate set consumed",
      forbiddenTexts: [],
      expectedHandler: "option_choice_handler",
      expectedStep: "result_confirming",
      reason: "option choice must bind to the active candidate result.",
    });

    const initial = runResultClarificationPipeline({ rawInput: spec.rawInput!, userChoice: "" }).state;
    expect(initial.activeCandidateSet?.candidates[0]).toMatchObject({
      option: "A",
      label: "经济选择权",
      result: "获得经济选择权",
    });

    const { result, state } = runRcoTurn(initial, "A");

    expect(result.consumedBy).toBe(spec.expectedHandler);
    expect(activeGoal(state).result).toBe("获得经济选择权");
    expect(state.activeCandidateSet?.consumed).toBe(true);
    expect(state.currentStep).toBe(spec.expectedStep);
  });

  test("Bug 7: 选择权被映射成执行力目标", () => {
    const spec = metadata({
      bugId: "Bug 7",
      rawInput: "我想有选择权",
      flow: ["我想有选择权", "A 经济选择权"],
      expectedState: "result is 获得经济选择权",
      forbiddenTexts: [EXECUTION_RESULT],
      expectedHandler: "option_choice_handler",
      expectedStep: "result_confirming or verification",
      reason: "agency option A must not fall through to the old execution target.",
    });

    const result = runResultClarificationPipeline({ rawInput: spec.rawInput!, userChoice: "A" });

    expect(activeGoal(result.state).result).toBe("获得经济选择权");
    expect(["result_confirming", "verification"]).toContain(result.state.currentStep);
    expectForbiddenTextsAbsent(stateText(result.state), spec.forbiddenTexts);
  });

  test("Bug 8: 买别墅被转成副业收入", () => {
    const spec = metadata({
      bugId: "Bug 8",
      rawInput: "我想买别墅",
      flow: ["我想买别墅"],
      expectedState: "property_goal/asset_purchase candidates",
      forbiddenTexts: [SIDE_INCOME_TEXT, SIDE_INCOME_QUESTION],
      expectedHandler: "result_retrieval_handler",
      expectedStep: "result_selecting",
      reason: "property purchase must enter asset_purchase candidates, not income candidates.",
    });

    const result = runResultClarificationPipeline({ rawInput: spec.rawInput!, userChoice: "" });
    const goal = activeGoal(result.state);

    expect(goal.domain).toBe("asset_purchase");
    expect(goal.intentType).toBe("property_goal");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(result.state.currentStep).toBe(spec.expectedStep);
    expect(result.state.activeCandidateSet?.candidates.map((candidate) => candidate.result)).toContain("买到一套目标房产");
    expectForbiddenTextsAbsent(stateText(result.state), spec.forbiddenTexts);
  });

  test("Bug 9: 买别墅选择 A 后又问收入来源", () => {
    const spec = metadata({
      bugId: "Bug 9",
      rawInput: "我想买别墅",
      flow: ["我想买别墅", "A"],
      expectedState: "property result selected, no income candidate set",
      forbiddenTexts: [SIDE_INCOME_TEXT, SIDE_INCOME_QUESTION],
      expectedHandler: "option_choice_handler",
      expectedStep: "result_confirming",
      reason: "property option A must confirm the property result directly.",
    });

    const result = runResultClarificationPipeline({ rawInput: spec.rawInput!, userChoice: "A" });

    expect(activeGoal(result.state).result).toBe("买到一套目标房产");
    expect(["result_confirming", "verification"]).toContain(result.state.currentStep);
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(result.state.activeCandidateSet?.consumed).toBe(true);
    expectForbiddenTextsAbsent(stateText(result.state), spec.forbiddenTexts);
  });

  test("Bug 10: 真实 UI 绕过 RCO", () => {
    const spec = metadata({
      bugId: "Bug 10",
      rawInput: "我想成功",
      flow: ["real UI sendMessage"],
      expectedState: "sendMessage requests pass through runResultClarificationOrchestrator",
      forbiddenTexts: ["runUnknownFallbackLayer", "runResultRetrievalEngine(", "LLM fallback"],
      expectedHandler: "runResultClarificationOrchestrator",
      expectedStep: "result_depth_followup",
      reason: "UI result clarification must use RCO as the single entry.",
    });
    const source = readFileSync("src/core/kernel/pipeline.ts", "utf8");
    const resultClarificationSection = source.slice(
      source.indexOf("export function runResultClarificationPipeline"),
      source.indexOf("function runResultRetrievalTurn"),
    );
    const ui = startRealUISession(spec.rawInput!);
    const response = ui.sendMessage("我想成功");
    const request = ui.requests.at(-1)!;

    expect(resultClarificationSection).toContain("runResultClarificationOrchestrator");
    expectForbiddenTextsAbsent(resultClarificationSection, spec.forbiddenTexts);
    expect(request.rcoResult.meta.handlerCalled).toBe("unknown_fallback_handler");
    expect(response.state.history.at(-1)?.patch).toMatchObject({ historyReason: "result_depth_followup_asked" });
    expect(response.state.currentStep).toBe(spec.expectedStep);
  });

  test("Bug 11: 文案显示进入 free_text_pending，但 state 没有保存", () => {
    const spec = metadata({
      bugId: "Bug 11",
      rawInput: "我想考第一名",
      flow: ["我想考第一名", "E"],
      expectedState: "visible free text prompt implies state.currentStep free_text_pending",
      forbiddenTexts: [],
      expectedHandler: "option_choice_handler",
      expectedStep: "free_text_pending",
      reason: "free text UI prompt must be state backed.",
    });

    const ui = startRealUISession(spec.rawInput!);
    ui.sendMessage("我想考第一名");
    const response = ui.sendMessage("E");

    expect(ui.requests.at(-1)?.rcoResult.consumedBy).toBe(spec.expectedHandler);
    expect(response.text).toContain(FREE_TEXT_PROMPT);
    expect(response.state.currentStep).toBe(spec.expectedStep);
    expectPromptStateClosed(response);
  });

  test("Bug 12: 下一轮请求使用旧 state", () => {
    const spec = metadata({
      bugId: "Bug 12",
      rawInput: "我想成功",
      flow: ["Request 1: E", "Request 2: free text"],
      expectedState: "Request 2 uses Request 1 response.state",
      forbiddenTexts: [],
      expectedHandler: "free_text_handler",
      expectedStep: "result_confirming",
      reason: "state must persist across requests so free text is consumed.",
    });

    const ui = startRealUISession(spec.rawInput!);
    ui.sendMessage("我想成功");
    const response1 = ui.sendMessage("E");
    const response2 = ui.sendMessage("我想成为能独立交付产品的人");
    const request2 = ui.requests.at(-1)!;

    expect(response1.state.currentStep).toBe("free_text_pending");
    expect(request2.requestState).toBe(response1.state);
    expect(request2.requestState.currentStep).toBe("free_text_pending");
    expect(request2.rcoResult.consumedBy).toBe(spec.expectedHandler);
    expect(activeGoal(response2.state).result).toBe("我想成为能独立交付产品的人");
    expect(response2.state.currentStep).toBe(spec.expectedStep);
  });

  test("Bug 13: 候选被覆盖", () => {
    const spec = metadata({
      bugId: "Bug 13",
      rawInput: "我想有选择权",
      flow: ["generate candidateSetId=set_1", "A"],
      expectedState: "A confirms the original candidate set",
      forbiddenTexts: [],
      expectedHandler: "option_choice_handler",
      expectedStep: "result_confirming",
      reason: "option selection must not regenerate a new candidate set before binding.",
    });

    const initial = runResultClarificationPipeline({ rawInput: spec.rawInput!, userChoice: "" }).state;
    const originalSetId = initial.activeCandidateSet?.candidateSetId;
    const originalCandidateA = initial.activeCandidateSet?.candidates.find((candidate) => candidate.option === "A");
    const { result, state } = runRcoTurn(initial, "A");

    expect(originalSetId).toBe("abstract_agency");
    expect(result.consumedBy).toBe(spec.expectedHandler);
    expect(state.activeCandidateSet?.candidateSetId).toBe(originalSetId);
    expect(state.activeCandidateSet?.consumed).toBe(true);
    expect(activeGoal(state).resultCandidateId).toBe(originalCandidateA?.candidateId);
    expect(activeGoal(state).result).toBe(originalCandidateA?.result);
    expect(state.history.filter((item) => item.reason === "candidate_question_asked")).toHaveLength(1);
    expect(state.currentStep).toBe(spec.expectedStep);
  });

  test("Bug 14: 同一轮输入多个 handler 处理", () => {
    const spec = metadata({
      bugId: "Bug 14",
      rawInput: "A",
      flow: ["activeCandidateSet exists", "A"],
      expectedState: "only option_choice_handler consumes input",
      forbiddenTexts: [],
      expectedHandler: "option_choice_handler",
      expectedStep: "result_confirming",
      reason: "router priority must block fallback, retrieval, and intent handlers for option input.",
    });

    const initial = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "" }).state;
    const route = routeInput({ state: initial, userInput: spec.rawInput! });
    const { result, state } = runRcoTurn(initial, spec.rawInput!);

    expect(route.routeType).toBe("option_choice");
    expect(result.consumedBy).toBe(spec.expectedHandler);
    expect(result.meta.handlerCalled).toBe(spec.expectedHandler);
    expect(result.meta.blockedHandlers).toEqual(
      expect.arrayContaining(["unknown_fallback_handler", "result_retrieval_handler", "intent_handler"]),
    );
    expect(state.currentStep).toBe(spec.expectedStep);
    expect(state.history.filter((item) => item.reason === "candidate_question_asked")).toHaveLength(1);
    expect(state.history.map((item) => item.reason)).not.toContain("rco_result_candidates_retrieved");
  });

  test("Bug 15: 已确认 result 后继续生成候选", () => {
    const spec = metadata({
      bugId: "Bug 15",
      rawInput: "任意内容",
      flow: ["activeGoal.result exists", "currentStep=verification", "任意内容"],
      expectedState: "RESULT_ALREADY_CONFIRMED and no new activeCandidateSet",
      forbiddenTexts: [],
      expectedHandler: "result_confirm_handler",
      expectedStep: "verification",
      reason: "confirmed result must not re-enter result selection.",
    });

    const selected = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "A" }).state;
    const verificationState: ConversationState = {
      ...selected,
      currentStep: "verification",
      activeCandidateSet: undefined,
      goals: {
        ...selected.goals,
        [selected.activeGoalId!]: {
          ...activeGoal(selected),
          activeCandidateSet: undefined,
        },
      },
    };
    const { result, state } = runRcoTurn(verificationState, spec.rawInput!);

    expect(result.ok).toBe(false);
    expect(result.consumedBy).toBe(spec.expectedHandler);
    expect(result.error?.code).toBe("RESULT_ALREADY_CONFIRMED");
    expect(state.currentStep).toBe(spec.expectedStep);
    expect(state.activeCandidateSet).toBeUndefined();
    expect(activeGoal(state).activeCandidateSet).toBeUndefined();
    expect(state.currentStep).not.toBe("result_selecting");
  });
});
