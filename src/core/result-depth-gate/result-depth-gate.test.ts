import { describe, expect, test } from "vitest";

import { getResultDepthFollowUpCandidateSet, runResultDepthGate } from "./result-depth-gate";

describe("result depth gate", () => {
  test.each(["我想成为伟人", "我想实现梦想", "我想成功"])("%s is too abstract and asks greatness follow-up", (rawInput) => {
    const result = runResultDepthGate({ rawInput });

    expect(result).toMatchObject({
      ok: true,
      depth: "too_abstract",
      shouldConfirm: false,
      shouldAskFollowUp: true,
      followUpCandidateSetId: "greatness_followup",
    });
  });

  test.each([
    ["我想做自媒体", "creator_followup"],
    ["我想学编程", "learning_followup"],
    ["我想赚钱", "wealth_followup"],
    ["我想有很多钱", "wealth_followup"],
    ["我想有钱", "wealth_followup"],
    ["我想变有钱", "wealth_followup"],
    ["我想赚大钱", "wealth_followup"],
    ["我想财务自由", "wealth_followup"],
    ["我想财富自由", "wealth_followup"],
    ["我想暴富", "wealth_followup"],
    ["我想成为有钱人", "wealth_followup"],
    ["我想资产很多", "wealth_followup"],
    ["我想经济自由", "wealth_followup"],
  ] as const)("%s is direction only and asks fixed follow-up", (rawInput, followUpCandidateSetId) => {
    const result = runResultDepthGate({ rawInput });

    expect(result.depth).toBe("direction_only");
    expect(result.shouldConfirm).toBe(false);
    expect(result.shouldAskFollowUp).toBe(true);
    expect(result.followUpCandidateSetId).toBe(followUpCandidateSetId);
  });

  test.each([
    "30天内发布10条短视频",
    "考研上岸",
    "减重10斤",
    "获得第一笔副业收入",
    "每月增加3000元收入",
    "存下1万元",
    "还清一笔具体债务",
    "买到一套目标房产",
    "拿到一份高薪Offer",
    "完成一个可验证商业项目",
  ])(
    "%s is actionable",
    (rawInput) => {
      const result = runResultDepthGate({ rawInput });

      expect(result.depth).toBe("actionable_result");
      expect(result.shouldConfirm).toBe(true);
      expect(result.shouldAskFollowUp).toBe(false);
    },
  );

  test("greatness follow-up is fixed and candidate A binds to project result", () => {
    const candidateSet = getResultDepthFollowUpCandidateSet("greatness_followup");

    expect(candidateSet?.prompt).toContain("这个目标还太大");
    expect(candidateSet?.candidates.find((candidate) => candidate.option === "A")).toMatchObject({
      candidateId: "greatness_followup_a",
      result: "完成一个具体作品或项目",
    });
  });

  test("project work direction asks second-level project follow-up", () => {
    const result = runResultDepthGate({ rawInput: "完成一个具体作品或项目" });
    const candidateSet = getResultDepthFollowUpCandidateSet("project_work_followup");

    expect(result).toMatchObject({
      depth: "direction_only",
      shouldConfirm: false,
      shouldAskFollowUp: true,
      followUpCandidateSetId: "project_work_followup",
    });
    expect(candidateSet?.candidates.find((candidate) => candidate.option === "A")).toMatchObject({
      candidateId: "project_work_followup_a",
      result: "完成一个可上线 App 或产品",
    });
  });

  test("wealth follow-up is fixed and concrete", () => {
    const candidateSet = getResultDepthFollowUpCandidateSet("wealth_followup");

    expect(candidateSet?.prompt).toContain("有很多钱");
    expect(candidateSet?.candidates.find((candidate) => candidate.option === "A")).toMatchObject({
      candidateId: "wealth_followup_a",
      result: "获得第一笔副业收入",
    });
    expect(candidateSet?.candidates.find((candidate) => candidate.option === "D")).toMatchObject({
      candidateId: "wealth_followup_d",
      result: "找到一个可执行赚钱方向",
    });
  });
});
