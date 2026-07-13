import { describe, expect, test } from "vitest";

import {
  applyUnknownFallbackChoice,
  createConversationState,
  createGoal,
  markUnknownFallbackAsked,
  transitionStep,
} from "../../src/core/conversation-state";
import { runResultClarificationPipeline } from "../../src/core/kernel";
import { runUnknownFallbackLayer } from "../../src/core/unknown-fallback-layer";

describe("unknown fallback regression", () => {
  test("study abroad input never defaults to finding life direction", () => {
    const result = runUnknownFallbackLayer({ rawInput: "我想出国留学" });

    expect(result.ok).toBe(true);
    expect(result.candidates[0].label).not.toBe("找到明确人生方向");
    expect(result.candidates.map((candidate) => candidate.label)).not.toEqual(["找到明确人生方向"]);
  });

  test("study abroad input returns study abroad candidates", () => {
    const result = runUnknownFallbackLayer({ rawInput: "我想出国留学" });
    const labels = result.candidates.map((candidate) => candidate.label);

    expect(labels).toEqual([
      "申请学校 / 留学规划",
      "提升语言成绩",
      "准备资金 / 奖学金",
      "为未来职业发展铺路",
      "都不是，我自己说",
    ]);
  });

  test("abstract destiny input returns wealth career execution and life-mainline candidates", () => {
    const result = runUnknownFallbackLayer({ rawInput: "我想改变命运" });
    const labels = result.candidates.map((candidate) => candidate.label);

    expect(labels).toEqual([
      "赚到更多钱",
      "找到更好的职业方向",
      "变得更自律",
      "找到人生主线",
      "都不是，我自己说",
    ]);
  });

  test("grounding input enters abstract emotional fallback", () => {
    const result = runUnknownFallbackLayer({ rawInput: "我想有底气" });

    expect(result.candidates.some((candidate) => candidate.mappedDomain === "abstract_state")).toBe(true);
    expect(result.candidates.some((candidate) => candidate.mappedIntentType === "emotional_need")).toBe(true);
  });

  test("unknown input enters unknown_disambiguation in result clarification pipeline", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想出国留学",
      userChoice: "",
    });

    expect(result.state.currentStep).toBe("unknown_disambiguation");
    expect(result.state.lastQuestionId).toBe("unknown_fallback_study_abroad");
    expect(result.state.activeClarificationTarget).toMatchObject({
      rawInput: "我想出国留学",
      targetType: "fallback",
    });
  });

  test("choosing A maps domain and continues result clarification", () => {
    const pipeline = runResultClarificationPipeline({
      rawInput: "我想出国留学",
      userChoice: "",
    });

    const next = applyUnknownFallbackChoice(pipeline.state, "A");
    const goal = next.goals[next.activeGoalId!];

    expect(goal.domain).toBe("study_abroad");
    expect(goal.intentType).toBe("application_planning");
    expect(next.currentStep).toBe("result_selecting");
    expect(next.activeClarificationTarget).toBeUndefined();
  });

  test("choosing E enters free_text_pending", () => {
    const pipeline = runResultClarificationPipeline({
      rawInput: "我想出国留学",
      userChoice: "",
    });

    const next = applyUnknownFallbackChoice(pipeline.state, "E");

    expect(next.currentStep).toBe("free_text_pending");
    expect(next.activeClarificationTarget).toMatchObject({
      rawInput: "我想出国留学",
      targetType: "fallback",
    });
  });

  test("same fallback questionId cannot be generated twice in a row", () => {
    const state = createGoal(createConversationState(), "我想出国留学");
    const fallback = runUnknownFallbackLayer({ rawInput: "我想出国留学" });
    const asked = markUnknownFallbackAsked(state, fallback);

    const repeated = markUnknownFallbackAsked(asked, fallback);

    expect(repeated.lastError?.code).toBe("REPEATED_QUESTION");
    expect(repeated.history.filter((item) => item.questionId === fallback.questionId)).toHaveLength(1);
  });

  test("fallback candidates include at least four options plus E", () => {
    const result = runUnknownFallbackLayer({ rawInput: "完全没命中的输入" });

    expect(result.candidates).toHaveLength(5);
    expect(result.candidates.at(-1)?.id).toBe("free_text");
  });

  test("fallback does not return only finding life direction as default", () => {
    const result = runUnknownFallbackLayer({ rawInput: "完全没命中的输入" });

    expect(result.candidates).not.toEqual([
      expect.objectContaining({
        label: "找到明确人生方向",
      }),
    ]);
  });
});
