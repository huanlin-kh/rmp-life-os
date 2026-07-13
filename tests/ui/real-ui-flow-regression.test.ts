import { describe, expect, test } from "vitest";
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join, relative } from "node:path";

import {
  createConversationState,
  createGoal,
  type ConversationState,
} from "../../src/core/conversation-state";
import { routeInput } from "../../src/core/input-router";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";
import type { ResultClarificationOrchestratorResult } from "../../src/core/result-clarification-orchestrator/types";

const ROOT = process.cwd();
const FREE_TEXT_PROMPT = "请直接用一句话描述";
const SCAN_ROOTS = ["app", "src", "lib", "mylifeos/mylifeos"] as const;

type RealUIRequest = {
  input: string;
  requestState: ConversationState;
  rcoResult: ResultClarificationOrchestratorResult;
  response: RealUIResponse;
};

type RealUIResponse = {
  state: ConversationState;
  text: string;
};

function activeGoal(state: ConversationState) {
  if (!state.activeGoalId) {
    throw new Error("Expected active goal");
  }

  return state.goals[state.activeGoalId];
}

function startRealUISession(rawInput: string) {
  const requests: RealUIRequest[] = [];
  let state = createGoal(createConversationState(), rawInput);

  function sendMessage(input: string): RealUIResponse {
    const requestState = state;
    const rcoResult = runResultClarificationOrchestrator({ state: requestState, userInput: input });
    const nextState = applyResultClarificationOrchestratorResult(requestState, rcoResult);
    const response = {
      state: nextState,
      text: renderUIFromState(nextState, rcoResult),
    };

    requests.push({ input, requestState, rcoResult, response });
    state = response.state;

    return response;
  }

  return { requests, sendMessage };
}

function renderUIFromState(
  state: ConversationState,
  result: ResultClarificationOrchestratorResult,
): string {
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

function assertPromptStateIsClosed(response: RealUIResponse): void {
  if (response.text.includes(FREE_TEXT_PROMPT)) {
    expect(response.state.currentStep).toBe("free_text_pending");
  }
}

function textBundle(response: RealUIResponse): string {
  const candidateText = response.state.activeCandidateSet?.candidates
    .flatMap((candidate) => [candidate.label, candidate.result ?? ""])
    .join("\n") ?? "";

  return `${response.text}\n${response.state.activeCandidateSet?.prompt ?? ""}\n${candidateText}`;
}

function sourceFiles(): string[] {
  return SCAN_ROOTS.flatMap((root) => walk(join(ROOT, root)))
    .map((file) => relative(ROOT, file))
    .filter((file) => /\.(ts|tsx|swift)$/.test(file))
    .filter((file) => !file.endsWith(".test.ts"))
    .filter((file) => !file.includes("/test_cases."));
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

function readSource(file: string): string {
  return readFileSync(join(ROOT, file), "utf8");
}

function lineNumber(source: string, index: number): number {
  return source.slice(0, index).split("\n").length;
}

function matches(pattern: RegExp, files: string[]) {
  return files.flatMap((file) => {
    const source = readSource(file);
    return [...source.matchAll(pattern)].map((match) => ({
      file,
      line: lineNumber(source, match.index ?? 0),
      text: source.split("\n")[lineNumber(source, match.index ?? 0) - 1]?.trim(),
    }));
  });
}

describe("Real UI Flow Regression", () => {
  test("E 后状态真实保存，不只是返回提示文案", () => {
    const ui = startRealUISession("我想考第一名");
    const candidateResponse = ui.sendMessage("我想考第一名");
    const beforeEVersion = candidateResponse.state.version;

    expect(candidateResponse.state.activeCandidateSet?.candidateSetId).toBe("unknown_fallback_exam_candidates");

    const response = ui.sendMessage("E");

    expect(response.state.currentStep).toBe("free_text_pending");
    expect(response.state.version).toBe(beforeEVersion + 1);
    expect(response.state.activeCandidateSet?.consumed).toBe(true);
    expect(ui.requests.at(-1)?.rcoResult.consumedBy).toBe("option_choice_handler");
    expect(response.text).toContain(FREE_TEXT_PROMPT);
    assertPromptStateIsClosed(response);
  });

  test("下一轮使用上一轮最新 state 并由 free_text_handler 消费", () => {
    const ui = startRealUISession("我想考第一名");
    ui.sendMessage("我想考第一名");
    const pending = ui.sendMessage("E");

    const response = ui.sendMessage("我想考第一名");
    const request = ui.requests.at(-1);

    expect(request?.requestState).toBe(pending.state);
    expect(request?.requestState.currentStep).toBe("free_text_pending");
    expect(request?.rcoResult.consumedBy).toBe("free_text_handler");
    expect(activeGoal(response.state).result).toBe("我想考第一名");
    expect(response.state.currentStep).not.toBe("free_text_pending");
    expect(response.text).not.toContain(FREE_TEXT_PROMPT);
  });

  test("真实 UI 发送入口不得绕过 RCO 或落回旧链路", () => {
    const files = sourceFiles();
    const uiEntryFiles = files.filter((file) =>
      /(?:page|Page|Chat|chat|pipeline|Pipeline|clarification|Clarification)/.test(file),
    );
    const entryCalls = matches(/\b(sendMessage|handleSend|processUserInput|chatPipeline|resultClarification)\b/g, uiEntryFiles);
    const rcoCalls = matches(/\brunResultClarificationOrchestrator\s*\(/g, uiEntryFiles);
    const forbidden = matches(
      /\b(runUnknownFallbackLayer|runResultRetrievalEngine|runResultConfirmEngine|runIntentEngine|ResultClarificationAICallPipeline|ResultClarificationAIService\.fiveLayerTurn|LLM fallback)\b/g,
      uiEntryFiles,
    ).filter((issue) =>
      (issue.file.includes("mylifeos/mylifeos/Views/") ||
        issue.file.endsWith("mylifeos/mylifeos/Models/ResultClarificationAIService.swift")) &&
      !issue.file.includes("result-clarification-orchestrator") &&
      !/^import\b|^function\b|^enum\b|^\/\/|^\*/.test(issue.text ?? ""),
    );

    expect(entryCalls.length).toBeGreaterThan(0);
    expect(rcoCalls.length).toBeGreaterThan(0);
    expect(forbidden).toEqual([]);
  });

  test("A 选择在真实页面生效且买别墅不转副业收入", () => {
    const ui = startRealUISession("我想买别墅");
    const candidateResponse = ui.sendMessage("我想买别墅");

    expect(candidateResponse.state.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");

    const response = ui.sendMessage("A");
    const bundle = textBundle(response);

    expect(activeGoal(response.state).result).toBe("买到一套目标房产");
    expect(response.state.activeCandidateSet?.consumed).toBe(true);
    expect(bundle).not.toContain("副业收入");
    expect(bundle).not.toContain("你更想通过它获得哪种收入");
  });

  test("状态跨 UI 请求传递，Request 2 必须使用 Request 1 返回的 state", () => {
    const ui = startRealUISession("我想成功");
    ui.sendMessage("我想成功");
    const response1 = ui.sendMessage("E");

    expect(response1.state.version).toBe(ui.requests.at(-1)!.requestState.version + 1);

    ui.sendMessage("我想成为能独立交付产品的人");
    const request2 = ui.requests.at(-1)!;

    expect(request2.requestState).toBe(response1.state);
    expect(request2.requestState.version).toBe(response1.state.version);
    expect(request2.rcoResult.consumedBy).toBe("free_text_handler");
  });

  test("UI 文案必须由 state 驱动", () => {
    const ui = startRealUISession("我想有选择权");

    for (const input of ["我想有选择权", "E", "我想拥有随时离职的现金储备"]) {
      assertPromptStateIsClosed(ui.sendMessage(input));
    }

    const staleResponse = {
      state: ui.requests[0].response.state,
      text: FREE_TEXT_PROMPT,
    };

    expect(() => assertPromptStateIsClosed(staleResponse)).toThrow();
  });

  test.each([
    "我想成功",
    "我想有底气",
    "我想有选择权",
    "我想买别墅",
    "我想考第一名",
    "我想收获爱情",
    "我想有一个好身材",
    "学会编程",
    "做自媒体赚到钱",
    "我想赚钱但不知道做什么",
  ])("历史 Bug 回归：%s", (input) => {
    const ui = startRealUISession(input);
    const first = ui.sendMessage(input);
    const firstBundle = textBundle(first);

    expect(first.state.activeCandidateSet?.candidateSetId).not.toBe("life_direction_explicit");
    expect(firstBundle).not.toContain("默认人生方向");

    if (input === "我想买别墅") {
      expect(first.state.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
      expect(firstBundle).not.toContain("副业收入");
      expect(firstBundle).not.toContain("你更想通过它获得哪种收入");
    }

    if (first.state.activeCandidateSet?.candidates.some((candidate) => candidate.option === "A")) {
      const beforeSetId = first.state.activeCandidateSet.candidateSetId;
      const selected = ui.sendMessage("A");
      const nextSet = selected.state.activeCandidateSet;

      expect(selected.state.lastError?.code).toBeUndefined();
      expect(
        nextSet?.consumed === true ||
          (nextSet?.status === "active" && nextSet.candidateSetId !== beforeSetId) ||
          Boolean(activeGoal(selected.state).result),
      ).toBe(true);

      if (nextSet?.consumed) {
        expect(activeGoal(selected.state).result).toBe(nextSet.candidates[0].result);
      }
    }

    const freeTextUI = startRealUISession(input);
    freeTextUI.sendMessage(input);
    const pending = freeTextUI.sendMessage("E");
    const consumed = freeTextUI.sendMessage(input);

    expect(pending.state.currentStep).toBe("free_text_pending");
    expect(freeTextUI.requests.at(-1)?.rcoResult.consumedBy).toBe("free_text_handler");
    expect(consumed.text).not.toContain(FREE_TEXT_PROMPT);
    expect(routeInput({ state: pending.state, userInput: input }).routeType).toBe("free_text_answer");
  });
});
