import { describe, expect, it } from "vitest";
import { RMPOrchestrator } from "../core/rmp-orchestrator";
import { createRMPState } from "../core/rmp-state";
import { ActionEngine } from "../modules/action-engine";
import { FeedbackEngine } from "../modules/feedback-engine";
import { IntentEngine } from "../modules/intent-engine";
import { ResultEngine } from "../modules/result-engine";
import { VerificationEngine } from "../modules/verification-engine";
import { ErrorAttribution } from "../engine/error-attribution";
import testCases from "../data/test-cases.json";
import { createConversationState } from "../../lib/rmp-conversation-state/conversation-state";

describe("rmp-core complete structure", () => {
  it("converges a money intent into the first stable wealth result and action state", () => {
    const state = createRMPState();

    const next = RMPOrchestrator("我想赚钱", state);

    expect(next.version).toBe(state.version + 1);
    expect(next.domain).toBe("wealth");
    expect(next.result).toBe("获得副业收入");
    expect(next.verificationGoal).toBe("30天副业收入 ≥ 1000元");
    expect(next.stages).toHaveLength(4);
    expect(next.stages[0]).toMatchObject({
      name: "方向验证",
      gates: ["明确目标用户"],
      steps: ["访谈3个用户"],
    });
    expect(next.currentStage).toBe(0);
    expect(next.status).toBe("action");
  });

  it("keeps vision input out of premature result convergence", () => {
    const state = createRMPState();

    const next = RMPOrchestrator("我想成功", state);

    expect(next.domain).toBe("vision");
    expect(next.result).toBeNull();
    expect(next.status).toBe("clarify");
    expect(next.verificationGoal).toBeNull();
    expect(next.version).toBe(state.version + 1);
  });

  it("exposes stable module functions for intent, result, verification, action and feedback", () => {
    expect(IntentEngine({ state: createConversationState(), userInput: "我想变美" })).toMatchObject({
      domain: "appearance",
      confidence: 0.95,
    });
    expect(ResultEngine("health")[0]).toBe("减重5kg");
    expect(VerificationEngine("获得Offer")).toBe("30天获得 ≥ 1次面试 + 1次Offer");
    expect(ActionEngine("访谈3个用户")).toEqual({
      action: "访谈3个用户",
      timeLimit: "15min",
      successCriteria: "产生可验证结果",
      fallback: "拆解为更小动作",
    });
    expect(FeedbackEngine({ note: "已访谈" })).toEqual({
      completed: true,
      evidence: { note: "已访谈" },
      nextStage: "advance",
      confidenceUpdate: 0.1,
    });
  });

  it("ships the required regression cases as data", () => {
    expect(testCases).toEqual(
      expect.arrayContaining([
        expect.objectContaining({
          input: "我想赚钱",
          expectedDomain: "wealth",
          expectedResult: "获得副业收入",
        }),
        expect.objectContaining({
          input: "我想变美",
          expectedDomain: "health",
          expectedResult: "减重5kg",
        }),
        expect.objectContaining({
          input: "我想成功",
          expectedType: "vision",
          mustNotConverge: true,
        }),
      ])
    );
  });

  it("attributes pipeline failures to the missing state-machine guard", () => {
    expect(ErrorAttribution({ type: "cross_domain" })).toBe("Domain Lock missing");
    expect(ErrorAttribution({ type: "premature_convergence" })).toBe("Result threshold too low");
    expect(ErrorAttribution({ type: "loop" })).toBe("State not advancing");
    expect(ErrorAttribution({ type: "unknown" })).toBe("Unknown RMP error");
  });
});
