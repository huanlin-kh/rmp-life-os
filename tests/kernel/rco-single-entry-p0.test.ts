import { describe, expect, test } from "vitest";
import { readFileSync } from "node:fs";

import { createConversationState, createGoal } from "../../src/core/conversation-state";
import {
  handleResultClarificationInput,
  runResultClarificationPipeline,
} from "../../src/core/kernel";

const PIPELINE_SOURCE = readFileSync("src/core/kernel/pipeline.ts", "utf8");

describe("RCO single entry P0", () => {
  test("result clarification pipeline user input enters RCO", () => {
    const result = runResultClarificationPipeline({ rawInput: "完全没命中的输入", userChoice: "" });

    expect(result.state.history.at(-1)?.patch).toMatchObject({
      historyReason: "candidate_question_asked",
    });
    expect(result.state.history.at(-1)?.reason).toBe("candidate_question_asked");
    expect(result.turns.map((turn) => turn.engine)).not.toContain("result_retrieval");
    expect(result.turns.map((turn) => turn.engine)).not.toContain("intent");
  });

  test("handleResultClarificationInput enters RCO for all follow-up input", () => {
    const state = createGoal(createConversationState(), "我想成功");

    const next = handleResultClarificationInput(state, "我想成功");

    expect(next.history.at(-1)?.patch).toMatchObject({
      historyReason: "result_depth_followup_asked",
    });
  });

  test("pipeline has no direct UnknownFallback calls in result clarification entry", () => {
    const resultClarificationSection = PIPELINE_SOURCE.slice(
      PIPELINE_SOURCE.indexOf("export function runResultClarificationPipeline"),
      PIPELINE_SOURCE.indexOf("function runResultRetrievalTurn"),
    );

    expect(resultClarificationSection).toContain("runResultClarificationOrchestrator");
    expect(resultClarificationSection).not.toContain("runUnknownFallbackLayer");
    expect(resultClarificationSection).not.toContain("markUnknownFallbackAsked");
    expect(resultClarificationSection).not.toContain("applyUnknownFallbackChoice");
    expect(resultClarificationSection).not.toContain("runResultRetrievalEngine(");
    expect(resultClarificationSection).not.toContain("runIntentEngine(");
    expect(resultClarificationSection).not.toContain("runResultConfirmChoiceEngine(");
  });
});
