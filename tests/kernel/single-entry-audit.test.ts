import { describe, expect, test } from "vitest";
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join, relative } from "node:path";

import { createConversationState, createGoal } from "../../src/core/conversation-state";
import {
  handleResultClarificationInput,
  runResultClarificationPipeline,
} from "../../src/core/kernel";
import { runResultClarificationOrchestrator } from "../../src/core/result-clarification-orchestrator";

type AuditIssue = {
  file: string;
  line: number;
  type: string;
  fix: string;
};

const ROOT = process.cwd();
const SCAN_ROOTS = ["src", "lib", "rmp-core", "app", "mylifeos/mylifeos"] as const;
const ALLOWED_RCO_FILE = "src/core/result-clarification-orchestrator/result-clarification-orchestrator.ts";
const ALLOWED_INPUT_ROUTER_FILE = "src/core/input-router/input-router.ts";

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

function collectMatches(
  pattern: RegExp,
  type: string,
  fix: string,
  files = sourceFiles(),
): AuditIssue[] {
  const issues: AuditIssue[] = [];

  for (const file of files) {
    const source = readSource(file);
    for (const match of source.matchAll(pattern)) {
      if (match.index === undefined) {
        continue;
      }
      issues.push({ file, line: lineNumber(source, match.index), type, fix });
    }
  }

  return issues;
}

function expectNoIssues(issues: AuditIssue[]): void {
  expect(issues).toEqual([]);
}

describe("Single Entry Audit: Result Clarification", () => {
  test("any Result Clarification user input is consumed by exactly one RCO handler", () => {
    const state = createGoal(createConversationState(), "我想买别墅");
    const result = runResultClarificationOrchestrator({ state, userInput: "我想买别墅" });

    expect(result.meta.handlerCalled).toBe(result.consumedBy);
    expect(result.meta.blockedHandlers).not.toContain(result.meta.handlerCalled);
    expect(new Set([result.meta.handlerCalled, ...result.meta.blockedHandlers]).size).toBe(7);

    const pipeline = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "" });
    expect(pipeline.turns).toEqual([]);

    const next = handleResultClarificationInput(state, "我想买别墅");
    expect(next.history.at(-1)?.engine).toBe("conversation_state");
  });

  test("no userInput bypasses RCO into Intent, UnknownFallback, Result Retrieval, Result Confirm, or Goal Switch", () => {
    const files = sourceFiles().filter((file) => file !== ALLOWED_RCO_FILE);
    const issues = [
      ...collectMatches(/\brunIntentEngine\s*\(/g, "Direct Engine Call", "Route userInput through runResultClarificationOrchestrator().", files),
      ...collectMatches(/\brunUnknownFallbackLayer\s*\(/g, "Direct UnknownFallback Call", "UnknownFallback must be selected only by RCO after Input Router.", files),
      ...collectMatches(/\brunResultRetrievalEngine\s*\(/g, "Direct Result Retrieval Call", "Result Retrieval must be selected only by RCO for Result Clarification input.", files),
      ...collectMatches(/\brunResultConfirmEngine\s*\(/g, "Direct Result Confirm Call", "Result Confirm must not consume Result Clarification userInput directly.", files),
      ...collectMatches(/\bhandleUserInputForGoalSwitch\s*\(/g, "Direct Goal Switch Call", "Goal switch must be an RCO route, not a second userInput entry.", files),
    ].filter((issue) => !/\b(?:export\s+)?function (runIntentEngine|runUnknownFallbackLayer|runResultRetrievalEngine|runResultConfirmEngine|handleUserInputForGoalSwitch)\b/.test(
      readSource(issue.file).split("\n")[issue.line - 1] ?? "",
    ));

    expectNoIssues(issues);
  });

  test("legacy chat and kernel pipelines are not exposed as Result Clarification entries", () => {
    const issues = [
      ...collectMatches(/\bexport function runKernelPipeline\s*\(/g, "Legacy Entry", "Remove or quarantine legacy rawInput pipeline behind RCO-only entry."),
      ...collectMatches(/\bexport function runRMPMVP\s*\(/g, "Legacy Entry", "Do not expose MVP rawInput pipeline as a Result Clarification entry."),
      ...collectMatches(/\bResultClarificationAICallPipeline\.(?:localOrchestratedTurn|orchestratedTurn)\s*\(/g, "Legacy Entry", "Swift UI must call Native RCO only, without AI pipeline fallback."),
      ...collectMatches(/\bResultClarificationAIService\.fiveLayerTurn\s*\(/g, "Legacy Entry", "Swift UI sendMessage must call Native RCO only."),
    ];

    expectNoIssues(issues);
  });

  test("Input Router is the only router that selects Result Clarification handlers", () => {
    const files = sourceFiles().filter((file) => ![
      ALLOWED_RCO_FILE,
      ALLOWED_INPUT_ROUTER_FILE,
      "src/core/clarification-strategy/types.ts",
      "src/core/input-router/types.ts",
      "src/core/result-clarification-orchestrator/types.ts",
    ].includes(file));
    const issues = collectMatches(
      /\b(routeType|handlerCalled|option_choice_handler|free_text_handler|goal_switch_handler|unknown_fallback_handler|result_retrieval_handler|result_confirm_handler)\b/g,
      "Multiple Handler",
      "Handler routing belongs in Input Router and RCO only.",
      files,
    );

    expectNoIssues(issues);
  });

  test("handlers do not call each other after one userInput is routed", () => {
    const source = readSource(ALLOWED_RCO_FILE);
    const handlerNames = [
      "optionChoiceHandler",
      "freeTextHandler",
      "goalSwitchHandler",
      "fixedCandidateHandler",
      "resultRetrievalHandler",
      "unknownFallbackCandidateSet",
    ];
    const issues: AuditIssue[] = [];

    for (const handler of handlerNames) {
      const start = source.indexOf(`function ${handler}`);
      const nextStarts = handlerNames
        .filter((name) => name !== handler)
        .map((name) => source.indexOf(`function ${name}`, start + 1))
        .filter((index) => index > start);
      const end = nextStarts.length > 0 ? Math.min(...nextStarts) : source.length;
      const body = source.slice(start, end);

      for (const callee of handlerNames.filter((name) => name !== handler)) {
        const match = new RegExp(`\\b${callee}\\s*\\(`).exec(body);
        if (match) {
          issues.push({
            file: ALLOWED_RCO_FILE,
            line: lineNumber(source, start + match.index),
            type: "Multiple Handler",
            fix: `${handler} must return Patch directly instead of calling ${callee}.`,
          });
        }
      }
    }

    expectNoIssues(issues);
  });

  test("ConversationState changes are merged only by CSE/RCO apply functions", () => {
    const source = readSource(ALLOWED_RCO_FILE);
    const issues = collectMatches(
      /\bstate\.(?:currentStep|status|activeCandidateSet|activeClarificationTarget|lastQuestionId|lastCandidateSetId|lastAskedAt|goals|activeGoalId)\s*(?<![=!<>])=(?!=)/g,
      "ConversationState Mutation",
      "Handlers must return Patch; ConversationStateEngine/RCO apply layer performs merge.",
      [ALLOWED_RCO_FILE],
    ).filter((issue) => {
      const line = source.split("\n")[issue.line - 1] ?? "";
      return !line.includes("input.state");
    });

    expectNoIssues(issues);
  });

  test("SwiftUI sendMessage goes through Native RCO without AI prompt or legacy fallback", () => {
    const files = sourceFiles().filter((file) => file.endsWith(".swift"));
    const resultClarificationUiFiles = files.filter((file) =>
      file.includes("TerritoryPlanningAIChatPage.swift") ||
      file.includes("TerritoryPlanningResultClarificationDeepPage.swift")
    );
    const issues = [
      ...collectMatches(/\bprivate func sendMessage\b/g, "UI Entry", "Result Clarification sendMessage must delegate to a Native RCO bridge.", resultClarificationUiFiles),
      ...collectMatches(/\bResultClarificationAIService\.(?:fiveLayerTurn|completionMessages|extractClarifiedResult)\b/g, "AI Prompt Entry", "Result Clarification UI must not use AI prompt helpers as input entry.", resultClarificationUiFiles),
      ...collectMatches(/\bResultClarificationAICallPipeline\b/g, "Legacy Entry", "Remove AI call pipeline from the Result Clarification userInput path.", files),
    ];

    expectNoIssues(issues);
  });

  test("Result Clarification has no second entry besides ResultClarificationOrchestrator", () => {
    const files = sourceFiles().filter((file) => file !== ALLOWED_RCO_FILE);
    const issues = collectMatches(
      /\b(?:enum|class|struct)\s+(?:ResultClarificationFiveLayerOrchestrator|ResultClarificationSessionFacade|ResultClarificationClarificationPipeline|ResultClarificationDecisionEngine|ResultClarificationAICallPipeline)\b|\b(?:ResultClarificationFiveLayerOrchestrator\.turn|ResultClarificationClarificationPipeline\.plan|ResultClarificationAICallPipeline\.(?:localOrchestratedTurn|orchestratedTurn)|runResultSelection\s*\()/g,
      "Legacy Entry",
      "All Result Clarification entries must collapse into ResultClarificationOrchestrator.",
      files,
    );

    expectNoIssues(issues);
  });
});
