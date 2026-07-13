import { describe, expect, it } from "vitest";

import { createConversationState } from "../../lib/rmp-conversation-state/conversation-state";
import {
  ResultRetrievalEngine,
  retrieveFromResultLibrary,
  type ResultLibrary,
} from "./result-retrieval-engine";

const conversationState = createConversationState();

describe("RMP Result Retrieval Engine V1", () => {
  it("retrieves the first 4 wealth_income results from the fixed library", () => {
    const output = ResultRetrievalEngine({
      conversationState,
      intentOutput: {
        domain: "wealth_income",
        confidence: 0.95,
        normalizedKeywords: ["收入"],
      },
    });

    expect(output).toMatchObject({
      status: "ok",
      domain: "wealth_income",
      confidence: 0.95,
      reason: "RESULT_LIBRARY_RETRIEVED",
    });
    expect(output.status).toBe("ok");
    if (output.status !== "ok") {
      throw new Error("expected ok output");
    }
    expect(output.candidates.map((candidate) => candidate.title)).toEqual([
      "获得副业收入",
      "增加月收入",
      "获得第一桶金",
      "获得稳定现金流",
    ]);
  });

  it("retrieves appearance results without sorting or rewriting titles", () => {
    const output = ResultRetrievalEngine({
      conversationState,
      intentOutput: {
        domain: "appearance",
        confidence: 0.95,
        normalizedKeywords: ["形象"],
      },
    });

    expect(output.status).toBe("ok");
    if (output.status !== "ok") {
      throw new Error("expected ok output");
    }
    expect(output.candidates.map((candidate) => candidate.title)).toEqual([
      "改善皮肤状态",
      "减脂塑形",
      "提升穿搭",
      "改善整体形象",
    ]);
  });

  it("retrieves exam_certificate results from only the exam library", () => {
    const output = ResultRetrievalEngine({
      conversationState,
      intentOutput: {
        domain: "exam_certificate",
        confidence: 0.95,
        normalizedKeywords: ["证书"],
      },
    });

    expect(output.status).toBe("ok");
    if (output.status !== "ok") {
      throw new Error("expected ok output");
    }
    expect(output.candidates.map((candidate) => candidate.title)).toEqual([
      "通过考试",
      "获得证书",
      "达到分数要求",
      "满足职业资格",
    ]);
  });

  it("retrieves relationship results from only the relationship library", () => {
    const output = ResultRetrievalEngine({
      conversationState,
      intentOutput: {
        domain: "relationship",
        confidence: 0.95,
        normalizedKeywords: ["恋爱"],
      },
    });

    expect(output.status).toBe("ok");
    if (output.status !== "ok") {
      throw new Error("expected ok output");
    }
    expect(output.candidates.map((candidate) => candidate.title)).toEqual([
      "脱单",
      "建立稳定关系",
      "完成第一次约会",
      "建立长期关系",
    ]);
  });

  it("falls back for unknown domain without guessing", () => {
    expect(
      ResultRetrievalEngine({
        conversationState,
        intentOutput: {
          domain: "unknown",
          confidence: 0.3,
          normalizedKeywords: [],
        },
      }),
    ).toEqual({
      status: "fallback",
      message: "请进一步说明",
    });
  });

  it("returns NO_RESULT_FOUND when the fixed domain library is empty", () => {
    const library: ResultLibrary = {
      wealth_income: [],
      appearance: [],
      exam_certificate: [],
      relationship: [],
    };

    expect(
      retrieveFromResultLibrary(
        {
          conversationState,
          intentOutput: {
            domain: "exam_certificate",
            confidence: 0.95,
            normalizedKeywords: ["证书"],
          },
        },
        library,
      ),
    ).toEqual({
      status: "no_result",
      domain: "exam_certificate",
      candidates: [],
      confidence: 0,
      reason: "NO_RESULT_FOUND",
    });
  });

  it("returns NO_RESULT_FOUND when a domain library cannot provide exactly 4 candidates", () => {
    const library: ResultLibrary = {
      wealth_income: [
        { id: "wealth_001", title: "获得副业收入" },
        { id: "wealth_002", title: "增加月收入" },
        { id: "wealth_003", title: "获得第一桶金" },
      ],
      appearance: [
        { id: "appearance_001", title: "改善皮肤状态" },
        { id: "appearance_002", title: "减脂塑形" },
        { id: "appearance_003", title: "提升穿搭" },
        { id: "appearance_004", title: "改善整体形象" },
      ],
      exam_certificate: [
        { id: "exam_001", title: "通过考试" },
        { id: "exam_002", title: "获得证书" },
        { id: "exam_003", title: "达到分数要求" },
        { id: "exam_004", title: "满足职业资格" },
      ],
      relationship: [
        { id: "relationship_001", title: "脱单" },
        { id: "relationship_002", title: "建立稳定关系" },
        { id: "relationship_003", title: "完成第一次约会" },
        { id: "relationship_004", title: "建立长期关系" },
      ],
    };

    expect(
      retrieveFromResultLibrary(
        {
          conversationState,
          intentOutput: {
            domain: "wealth_income",
            confidence: 0.95,
            normalizedKeywords: ["收入"],
          },
        },
        library,
      ),
    ).toEqual({
      status: "no_result",
      domain: "wealth_income",
      candidates: [],
      confidence: 0,
      reason: "NO_RESULT_FOUND",
    });
  });

  it("errors on candidate leakage from another domain", () => {
    const library: ResultLibrary = {
      wealth_income: [
        { id: "wealth_001", title: "获得副业收入" },
        { id: "wealth_002", title: "增加月收入" },
        { id: "wealth_003", title: "获得第一桶金" },
        { id: "relationship_001", title: "脱单" },
      ],
      appearance: [
        { id: "appearance_001", title: "改善皮肤状态" },
        { id: "appearance_002", title: "减脂塑形" },
        { id: "appearance_003", title: "提升穿搭" },
        { id: "appearance_004", title: "改善整体形象" },
      ],
      exam_certificate: [
        { id: "exam_001", title: "通过考试" },
        { id: "exam_002", title: "获得证书" },
        { id: "exam_003", title: "达到分数要求" },
        { id: "exam_004", title: "满足职业资格" },
      ],
      relationship: [
        { id: "relationship_001", title: "脱单" },
        { id: "relationship_002", title: "建立稳定关系" },
        { id: "relationship_003", title: "完成第一次约会" },
        { id: "relationship_004", title: "建立长期关系" },
      ],
    };

    expect(
      retrieveFromResultLibrary(
        {
          conversationState,
          intentOutput: {
            domain: "wealth_income",
            confidence: 0.95,
            normalizedKeywords: ["收入"],
          },
        },
        library,
      ),
    ).toEqual({
      status: "error",
      domain: "wealth_income",
      candidates: [],
      confidence: 0,
      reason: "Candidate Leakage",
    });
  });

  it("errors when wealth_income candidates leak career or appearance results", () => {
    const library: ResultLibrary = {
      wealth_income: [
        { id: "wealth_001", title: "获得副业收入" },
        { id: "wealth_002", title: "增加月收入" },
        { id: "wealth_003", title: "获得第一桶金" },
        { id: "wealth_004", title: "获得Offer" },
      ],
      appearance: [
        { id: "appearance_001", title: "改善皮肤状态" },
        { id: "appearance_002", title: "减脂塑形" },
        { id: "appearance_003", title: "提升穿搭" },
        { id: "appearance_004", title: "改善整体形象" },
      ],
      exam_certificate: [
        { id: "exam_001", title: "通过考试" },
        { id: "exam_002", title: "获得证书" },
        { id: "exam_003", title: "达到分数要求" },
        { id: "exam_004", title: "满足职业资格" },
      ],
      relationship: [
        { id: "relationship_001", title: "脱单" },
        { id: "relationship_002", title: "建立稳定关系" },
        { id: "relationship_003", title: "完成第一次约会" },
        { id: "relationship_004", title: "建立长期关系" },
      ],
    };

    expect(
      retrieveFromResultLibrary(
        {
          conversationState,
          intentOutput: {
            domain: "wealth_income",
            confidence: 0.95,
            normalizedKeywords: ["收入"],
          },
        },
        library,
      ),
    ).toEqual({
      status: "error",
      domain: "wealth_income",
      candidates: [],
      confidence: 0,
      reason: "Candidate Leakage",
    });
  });

  it("errors when exam_certificate candidates leak wealth results", () => {
    const library: ResultLibrary = {
      wealth_income: [
        { id: "wealth_001", title: "获得副业收入" },
        { id: "wealth_002", title: "增加月收入" },
        { id: "wealth_003", title: "获得第一桶金" },
        { id: "wealth_004", title: "获得稳定现金流" },
      ],
      appearance: [
        { id: "appearance_001", title: "改善皮肤状态" },
        { id: "appearance_002", title: "减脂塑形" },
        { id: "appearance_003", title: "提升穿搭" },
        { id: "appearance_004", title: "改善整体形象" },
      ],
      exam_certificate: [
        { id: "exam_001", title: "通过考试" },
        { id: "exam_002", title: "获得证书" },
        { id: "exam_003", title: "达到分数要求" },
        { id: "exam_004", title: "获得副业收入" },
      ],
      relationship: [
        { id: "relationship_001", title: "脱单" },
        { id: "relationship_002", title: "建立稳定关系" },
        { id: "relationship_003", title: "完成第一次约会" },
        { id: "relationship_004", title: "建立长期关系" },
      ],
    };

    expect(
      retrieveFromResultLibrary(
        {
          conversationState,
          intentOutput: {
            domain: "exam_certificate",
            confidence: 0.95,
            normalizedKeywords: ["证书"],
          },
        },
        library,
      ),
    ).toEqual({
      status: "error",
      domain: "exam_certificate",
      candidates: [],
      confidence: 0,
      reason: "Candidate Leakage",
    });
  });
});
