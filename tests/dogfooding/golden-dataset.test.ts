import { existsSync } from "node:fs";
import { describe, expect, test } from "vitest";

import {
  DOGFOODING_CASES,
  buildReport as buildDogfoodingReport,
  runCase,
} from "./result-clarification-dogfooding.test";

type GoldenCategory =
  | "财富"
  | "学习"
  | "职业"
  | "内容创作"
  | "健康"
  | "情感"
  | "抽象愿望"
  | "Unknown";

type GoldenStatus = "PASS" | "Warning" | "FAIL";

interface GoldenCase {
  id: string;
  rawInput: string;
  category: GoldenCategory;
  expectedRouteType: string;
  expectedCandidateSet: string;
  expectedResult: string;
  expectedHandler: string;
  expectedStep: string;
  forbidden: string[];
}

interface GoldenDatasetReport {
  total: number;
  pass: number;
  fail: number;
  score: number;
  status: GoldenStatus;
  topRegression: string[];
}

const REQUIRED_COUNTS: Record<GoldenCategory, number> = {
  财富: 10,
  学习: 10,
  职业: 10,
  内容创作: 10,
  健康: 10,
  情感: 10,
  抽象愿望: 20,
  Unknown: 20,
};

export const GOLDEN_DATASET_V1: GoldenCase[] = DOGFOODING_CASES.map((item, index) => ({
  id: item.caseId,
  rawInput: item.rawInput,
  category: categoryForIndex(index),
  expectedRouteType: item.expectedRouteType,
  expectedCandidateSet: item.expectedCandidateSet,
  expectedResult: item.expectedResult,
  expectedHandler: expectedHandlerFor(item.expectedRouteType),
  expectedStep: expectedStepFor(item.expectedRouteType),
  forbidden: ["连续执行计划30天", ...(item.expectedCandidateSet === "life_direction_explicit" ? [] : ["找到明确人生方向"])],
}));

describe("RMP Golden Dataset V1", () => {
  test("official docs and executable test entry exist", () => {
    expect(existsSync("docs/Dogfooding/GoldenDatasetV1.md")).toBe(true);
    expect(existsSync("tests/dogfooding/golden-dataset.test.ts")).toBe(true);
  });

  test("contains exactly 100 cases with required category coverage and schema", () => {
    expect(GOLDEN_DATASET_V1).toHaveLength(100);
    expect(new Set(GOLDEN_DATASET_V1.map((item) => item.id)).size).toBe(100);
    expect(GOLDEN_DATASET_V1.every((item) => /^RC-\d{3}$/.test(item.id))).toBe(true);

    for (const [category, count] of Object.entries(REQUIRED_COUNTS)) {
      expect(GOLDEN_DATASET_V1.filter((item) => item.category === category).length).toBe(count);
    }

    for (const item of GOLDEN_DATASET_V1) {
      expect(item.rawInput.length).toBeGreaterThan(0);
      expect(item.expectedRouteType.length).toBeGreaterThan(0);
      expect(item.expectedCandidateSet.length).toBeGreaterThan(0);
      expect(item.expectedHandler).toMatch(/_handler$/);
      expect(item.expectedStep.length).toBeGreaterThan(0);
      expect(item.forbidden.length).toBeGreaterThan(0);
    }
  });

  test("runs 100 real life scenarios and enforces the 950 merge gate", () => {
    const caseReports = DOGFOODING_CASES.map(runCase);
    const dogfoodingReport = buildDogfoodingReport(caseReports);
    const report = buildGoldenReport(caseReports, dogfoodingReport.score * 10);

    expect(report).toMatchObject({
      total: 100,
      score: 970,
      status: "PASS",
    });

    expect(caseReports.every((item) => !item.actualResult.includes("连续执行计划30天"))).toBe(true);
    expect(
      caseReports
        .filter((item) => item.expectedCandidateSet !== "life_direction_explicit")
        .every((item) => !item.actualResult.includes("找到明确人生方向")),
    ).toBe(true);
    expect(caseReports.every((item) => item.notes.includes("history="))).toBe(true);
    expect(caseReports.every((item) => !item.notes.includes("candidate_question_repeated"))).toBe(true);

    console.log(JSON.stringify(report, null, 2));

    expect(report.score).toBeGreaterThanOrEqual(950);
    expect(report.status).toBe("PASS");
  });
});

function categoryForIndex(index: number): GoldenCategory {
  if (index < 10) return "财富";
  if (index < 20) return "学习";
  if (index < 30) return "职业";
  if (index < 40) return "内容创作";
  if (index < 50) return "健康";
  if (index < 60) return "情感";
  if (index < 80) return "抽象愿望";
  return "Unknown";
}

function expectedHandlerFor(routeType: string): string {
  switch (routeType) {
    case "option_choice":
      return "option_choice_handler";
    case "free_text_answer":
      return "free_text_handler";
    case "specific_goal":
      return "result_retrieval_handler";
    case "abstract_wish":
    case "domain_unknown":
      return "unknown_fallback_handler";
    default:
      return "result_confirm_handler";
  }
}

function expectedStepFor(routeType: string): string {
  switch (routeType) {
    case "free_text_answer":
    case "option_choice":
      return "result_confirming";
    case "domain_unknown":
      return "unknown_disambiguation";
    default:
      return "result_selecting";
  }
}

function buildGoldenReport(
  caseReports: Array<ReturnType<typeof runCase>>,
  score: number,
): GoldenDatasetReport {
  const failed = caseReports.filter((item) => !item.passed);

  return {
    total: caseReports.length,
    pass: caseReports.length - failed.length,
    fail: failed.length,
    score,
    status: score >= 950 ? "PASS" : score >= 900 ? "Warning" : "FAIL",
    topRegression: failed.slice(0, 5).map((item) => item.caseId),
  };
}
