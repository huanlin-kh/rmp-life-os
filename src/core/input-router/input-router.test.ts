import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

import { describe, expect, test } from "vitest";

import { createConversationState, createGoal, type ConversationState } from "../conversation-state";
import { findFixedCandidateSetForInput, getFixedCandidateSet } from "./fixed-candidate-table";
import { routeInput } from "./input-router";
import type { FixedCandidateSet, InputRouteType } from "./types";

const ROUTE_TYPES: InputRouteType[] = [
  "option_choice",
  "free_text_answer",
  "specific_goal",
  "abstract_wish",
  "domain_unknown",
  "goal_switch",
  "continue_current_goal",
  "new_goal",
];

function baseState(rawInput = "我想有选择权") {
  return createGoal(createConversationState(), rawInput);
}

function stateWithActiveCandidateSet(
  candidateSet: FixedCandidateSet = getFixedCandidateSet("abstract_agency")!,
): ConversationState {
  const state = baseState("我想有选择权");

  return {
    ...state,
    activeCandidateSet: {
      ...candidateSet,
      status: "active" as const,
      consumed: false,
      createdAt: Date.now(),
    },
  };
}

function goalSwitchPendingState(): ConversationState {
  return {
    ...baseState("我想赚钱"),
    currentStep: "goal_switch_pending",
    switchPending: {
      oldGoalId: "goal_old",
      newRawInput: "我想换工作",
      newNormalizedGoal: "换工作",
      newGoalIdentity: "career_offer",
      createdAt: Date.now(),
    },
  };
}

function expectRoute(input: string, routeType: InputRouteType, state: ConversationState = createConversationState()) {
  const result = routeInput({ state, userInput: input });

  expect(result.routeType).toBe(routeType);
  return result;
}

describe("input router", () => {
  test("exposes every required routeType through stable routing cases", () => {
    const cases: Array<[string, ConversationState, InputRouteType]> = [
      ["A", stateWithActiveCandidateSet(), "option_choice"],
      ["我想考第一名", { ...baseState(), currentStep: "free_text_pending" }, "free_text_answer"],
      ["我想考研上岸", createConversationState(), "specific_goal"],
      ["我想成功", createConversationState(), "abstract_wish"],
      ["我也不知道", createConversationState(), "domain_unknown"],
      ["B", goalSwitchPendingState(), "goal_switch"],
      ["A", goalSwitchPendingState(), "continue_current_goal"],
      ["C", goalSwitchPendingState(), "new_goal"],
    ];

    expect(new Set(cases.map(([, , routeType]) => routeType))).toEqual(new Set(ROUTE_TYPES));

    for (const [userInput, state, routeType] of cases) {
      expect(routeInput({ state, userInput }).routeType).toBe(routeType);
    }
  });

  test.each(["A", "我想考第一名", "我想收获爱情", "随便吧"])(
    "free_text_pending consumes %s before every other route",
    (userInput) => {
      const state = { ...stateWithActiveCandidateSet(), currentStep: "free_text_pending" as const };

      const result = routeInput({ state, userInput });

      expect(result.routeType).toBe("free_text_answer");
      expect(result.routeType).not.toBe("abstract_wish");
      expect(result.routeType).not.toBe("specific_goal");
      expect(result.routeType).not.toBe("domain_unknown");
      expect(result.routeType).not.toBe("option_choice");
      expect(result.optionChoice).toBeUndefined();
    },
  );

  test.each(["A", "我想成功", "我想有大别墅"])(
    "direct_free_text_pending consumes %s before every other route",
    (userInput) => {
      const state = { ...stateWithActiveCandidateSet(), currentStep: "direct_free_text_pending" as const };

      const result = routeInput({ state, userInput });

      expect(result.routeType).toBe("free_text_answer");
      expect(result.optionChoice).toBeUndefined();
    },
  );

  test.each([
    ["a", "A"],
    ["A", "A"],
    ["选A", "A"],
    ["选择A", "A"],
    ["第一个", "A"],
    ["1", "A"],
    ["b", "B"],
    ["B", "B"],
    ["选B", "B"],
    ["选择B", "B"],
    ["第二个", "B"],
    ["2", "B"],
    ["c", "C"],
    ["C", "C"],
    ["选C", "C"],
    ["选择C", "C"],
    ["第三个", "C"],
    ["3", "C"],
    ["d", "D"],
    ["D", "D"],
    ["选D", "D"],
    ["选择D", "D"],
    ["第四个", "D"],
    ["4", "D"],
    ["e", "E"],
    ["E", "E"],
    ["选E", "E"],
    ["选择E", "E"],
    ["第五个", "E"],
    ["5", "E"],
    ["都不是", "E"],
    ["以上都不是", "E"],
    ["我自己说", "E"],
  ])("%s is routed as option_choice %s when activeCandidateSet is unconsumed", (input, optionChoice) => {
    const result = routeInput({ state: stateWithActiveCandidateSet(), userInput: input });

    expect(result.routeType).toBe("option_choice");
    expect(result.optionChoice).toBe(optionChoice);
  });

  test("without activeCandidateSet a is not confirmed as an option", () => {
    const result = routeInput({ state: baseState("我想赚钱"), userInput: "a" });

    expect(["domain_unknown"]).toContain(result.routeType);
    expect(result.routeType).not.toBe("option_choice");
  });

  test.each([
    ["A", "continue_current_goal"],
    ["B", "goal_switch"],
    ["C", "new_goal"],
  ] as const)("goal_switch_pending maps %s to %s", (input, routeType) => {
    expectRoute(input, routeType, goalSwitchPendingState());
  });

  test.each([
    "我想考研上岸",
    "我想通过教师资格证",
    "我想减重10斤",
    "我想找到工作",
    "我想赚到1000元",
    "我想做自媒体赚到钱",
    "我想出国留学",
    "我想买别墅",
    "我想学会编程",
    "我想考第一名",
  ])("%s is specific_goal", (userInput) => {
    expectRoute(userInput, "specific_goal");
  });

  test.each([
    "我想成功",
    "我想变好",
    "我想改变命运",
    "我想有底气",
    "我想有选择权",
    "我想变优秀",
    "我想活得更好",
    "我想实现梦想",
    "我想不内耗",
    "我想更自由",
    "我想收获爱情",
  ])("%s is abstract_wish", (userInput) => {
    expectRoute(userInput, "abstract_wish");
  });

  test("dream input asks which layer the dream belongs to", () => {
    const result = routeInput({ state: createConversationState(), userInput: "我想实现梦想" });

    expect(result.routeType).toBe("abstract_wish");
    expect(result.candidateSetId).toBe("abstract_dream");
    expect(findFixedCandidateSetForInput("我想实现梦想")?.prompt).toBe("你说的梦想，更接近哪一个层面？");
  });

  test.each(["我也不知道", "随便吧", "不知道怎么说", "就是很乱", "我想要那个东西"])(
    "%s is domain_unknown and does not default to life_direction",
    (userInput) => {
      const result = expectRoute(userInput, "domain_unknown");

      expect(result.candidateSetId).not.toBe("life_direction_explicit");
      expect(result.candidateSetId).toBeUndefined();
      expect(result.normalizedInput).not.toBe("找到明确人生方向");
    },
  );

  test.each(["我想找到人生方向", "我不知道未来做什么", "我没有人生主线", "我想明确人生方向"])(
    "%s is allowed to enter life_direction",
    (userInput) => {
      expect(findFixedCandidateSetForInput(userInput)?.candidateSetId).toBe("life_direction_explicit");
    },
  );

  test.each(["我想成功", "我想赚钱但不知道做什么", "我想有底气", "我想买别墅", "我想出国留学", "我想收获爱情"])(
    "%s must not enter life_direction",
    (userInput) => {
      const result = routeInput({ state: createConversationState(), userInput });

      expect(result.candidateSetId).not.toBe("life_direction_explicit");
      expect(findFixedCandidateSetForInput(userInput)?.candidateSetId).not.toBe("life_direction_explicit");
    },
  );

  test("free_text_pending outranks option_choice even for a", () => {
    const state = { ...stateWithActiveCandidateSet(), currentStep: "free_text_pending" as const };

    expectRoute("a", "free_text_answer", state);
  });

  test("goal_switch_pending outranks active option_choice when a candidate set exists", () => {
    const state = {
      ...goalSwitchPendingState(),
      activeCandidateSet: stateWithActiveCandidateSet().activeCandidateSet,
    };

    const result = routeInput({ state, userInput: "A" });

    expect(result.routeType).toBe("continue_current_goal");
  });

  test("goal_switch_pending outranks option, specific, and abstract routes", () => {
    expectRoute("B", "goal_switch", goalSwitchPendingState());
    expectRoute("C", "new_goal", goalSwitchPendingState());
  });

  test("routeInput is pure and does not mutate conversation state", () => {
    const state = stateWithActiveCandidateSet();
    const before = structuredClone(state);

    routeInput({ state, userInput: "A" });

    expect(state).toEqual(before);
  });

  test("input router source does not import downstream engines or state transition modules", () => {
    const sourcePath = join(dirname(fileURLToPath(import.meta.url)), "input-router.ts");
    const source = readFileSync(sourcePath, "utf8");

    expect(source).not.toMatch(/intent-engine|result-retrieval-engine|result-confirm-engine|unknown-fallback-layer/i);
    expect(source).not.toMatch(/llm|openai|anthropic|ai-result/i);
    expect(source).not.toMatch(/cse|mergeEngineResult|ConversationStateEngine|applyEnginePatch/i);
    expect(source).not.toMatch(/state-transition|transitions|transitionStep/i);
    expect(source).not.toMatch(/runIntentEngine|runResultRetrievalEngine|runResultConfirmEngine|runUnknownFallbackLayer/i);
  });
});
