/**
 * Phase 1 · Result Selection
 *
 * 只做一件事：userInput → 20 库之一 或 候选选择
 * 禁止：状态机 / 蓝图 / 验证目标 / 跨模块调用
 */

import type { RMPDomain } from "../shared-types/rmp-state";
import { assertJsonInput, needMoreInput, ok, type ModuleOutput } from "../shared-types/module-contract";
import {
  candidateTextsForDomain,
  detectMethod,
  detectMixedDomains,
  isForbiddenNonResult,
  isStandardResult,
  isVisionExpression,
  matchStandardResult,
  resolveIntentDomain,
  type StandardResult,
} from "./result-library";

export const MODULE_NAME = "result-clarification";

export type ResultSelectionInput = {
  userInput: string;
  /** 上一轮候选（A/B/C/D 选择时需要） */
  candidates?: string[];
  /** 已锁定领域（候选选择时） */
  lockedDomain?: RMPDomain;
  alternateSet?: number;
};

export type ResultSelectionData =
  | {
      outputType: "result_confirmed";
      result: StandardResult;
    }
  | {
      outputType: "candidate_selection";
      domain: RMPDomain;
      questionLead: string;
      candidates: string[];
      labels: ("A" | "B" | "C" | "D")[];
      patternId: string;
    };

type CandidateSelectionData = Extract<
  ResultSelectionData,
  { outputType: "candidate_selection" }
>;

function strip(text: string): string {
  return text.trim().replace(/\s+/g, "");
}

function isChoice(input: string): boolean {
  const t = strip(input).toUpperCase();
  return t === "A" || t === "B" || t === "C" || t === "D";
}

function choiceIndex(input: string): number {
  return strip(input).toUpperCase().charCodeAt(0) - 65;
}

function visionQuestionLead(userInput: string, domain: RMPDomain): string {
  const corpus = strip(userInput).toLowerCase();
  if (corpus.includes("发财") || corpus.includes("有钱")) {
    return "你想通过哪种财富结果来体现？";
  }
  if (corpus.includes("成功")) {
    return "你说的「成功」，更接近哪类现实结果？";
  }
  return `你更想先达成「${domainLabel(domain)}」领域的哪种结果？`;
}

function domainQuestionLead(domain: RMPDomain, userInput: string): string {
  const corpus = strip(userInput).toLowerCase();
  const method = detectMethod(corpus);
  if (method) {
    return `你希望通过「${method.label}」获得哪种结果？`;
  }
  return `根据你的描述，更接近「${domainLabel(domain)}」方向。你想先达成哪种结果？`;
}

function domainLabel(domain: RMPDomain): string {
  const labels: Record<RMPDomain, string> = {
    wealth_income: "财富收入",
    job_hunting: "求职就业",
    startup_career: "创业事业",
    health_management: "健康管理",
    appearance: "形象提升",
    exam_certificate: "考试证书",
    relationship: "关系",
    discipline: "自律执行",
    life_direction: "人生方向",
  };
  return labels[domain];
}

function buildCandidateSelection(
  domain: RMPDomain,
  questionLead: string,
  patternId: string,
  alternateSet = 0
): CandidateSelectionData {
  const candidates = candidateTextsForDomain(domain, alternateSet);
  const labels = candidates.map((_, i) => String.fromCharCode(65 + i) as "A" | "B" | "C" | "D");
  return {
    outputType: "candidate_selection",
    domain,
    questionLead,
    candidates,
    labels,
    patternId,
  };
}

/**
 * 模块入口 — 只接受 JSON，只返回固定 schema。
 */
function runResultSelectionImpl(input: unknown): ModuleOutput<ResultSelectionData> {
  const validation = assertJsonInput(input, ["userInput"]);
  if (validation) {
    return { ...validation, module: MODULE_NAME };
  }

  const { userInput, candidates, lockedDomain, alternateSet = 0 } = input as ResultSelectionInput;
  const trimmed = strip(userInput);

  if (!trimmed) {
    return needMoreInput(MODULE_NAME, "userInput 不能为空", ["userInput"]);
  }

  // A/B/C/D 选择 → 从候选映射到标准结果
  if (isChoice(trimmed) && candidates && candidates.length > 0) {
    const idx = choiceIndex(trimmed);
    if (idx < 0 || idx >= candidates.length) {
      return needMoreInput(MODULE_NAME, "选择超出候选范围", ["userInput"]);
    }
    const selected = matchStandardResult(candidates[idx]);
    if (!selected) {
      return needMoreInput(MODULE_NAME, "候选无法映射到 20 库标准结果", ["candidates"]);
    }
    if (lockedDomain && selected.domain !== lockedDomain) {
      return needMoreInput(MODULE_NAME, "选择结果与锁定领域不一致", ["lockedDomain"]);
    }
    return ok(MODULE_NAME, {
      rawInput: userInput,
      domain: selected.domain,
      result: selected.text,
      resultId: selected.id,
      currentStage: "result_clarification",
    }, {
      outputType: "result_confirmed",
      result: selected,
    });
  }

  // 已是标准结果 → 直接确认
  const direct = matchStandardResult(trimmed);
  if (direct) {
    return ok(MODULE_NAME, {
      rawInput: userInput,
      domain: direct.domain,
      result: direct.text,
      resultId: direct.id,
      currentStage: "result_clarification",
    }, {
      outputType: "result_confirmed",
      result: direct,
    });
  }

  // 禁止非结果直接收敛
  if (isForbiddenNonResult(trimmed) && !isStandardResult(trimmed)) {
    const domain = resolveIntentDomain(trimmed);
    const corpus = trimmed.toLowerCase();
    let data: CandidateSelectionData;

    if (detectMixedDomains(trimmed)) {
      data = buildCandidateSelection(
        domain,
        "你提到了多个不同方向的目标。请先选一个最想先达成的结果：",
        "mixed_goal_split",
        alternateSet
      );
    } else if (isVisionExpression(corpus)) {
      data = buildCandidateSelection(
        domain,
        visionQuestionLead(trimmed, domain),
        "vision_to_domain_results",
        alternateSet
      );
    } else {
      const method = detectMethod(corpus);
      if (method) {
        data = buildCandidateSelection(
          method.domain,
          `你希望通过「${method.label}」获得哪种结果？`,
          "method_to_domain_results",
          alternateSet
        );
      } else {
        data = buildCandidateSelection(
          domain,
          domainQuestionLead(domain, trimmed),
          "domain_result_library_v1",
          alternateSet
        );
      }
    }

    return ok(MODULE_NAME, {
      rawInput: userInput,
      domain: data.domain,
      currentStage: "result_clarification",
    }, data);
  }

  // 未识别 → 领域候选
  const domain = resolveIntentDomain(trimmed);
  const data = buildCandidateSelection(
    domain,
    domainQuestionLead(domain, trimmed),
    "domain_result_library_v1",
    alternateSet
  );

  return ok(MODULE_NAME, {
    rawInput: userInput,
    domain: data.domain,
    currentStage: "result_clarification",
  }, data);
}

export const runResultSelection = runResultSelectionImpl;
