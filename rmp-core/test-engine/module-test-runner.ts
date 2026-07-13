/**
 * Test Engine — 每个模块独立 test_cases.json，防止 Codex 乱联想。
 */

import { readFileSync } from "node:fs";
import { join } from "node:path";
import type { ModuleOutput } from "../shared-types/module-contract";

export type ModuleTestCase = {
  id: string;
  description: string;
  input: unknown;
  expect: {
    status: "ok" | "NEED_MORE_INPUT" | "NOT_IMPLEMENTED";
    outputType?: string;
    resultId?: string;
    domain?: string;
    isDuplicate?: boolean;
    currentStage?: string;
    missing?: string[];
  };
};

export type ModuleTestResult = {
  module: string;
  caseId: string;
  passed: boolean;
  error?: string;
};

export type ModuleTestReport = {
  module: string;
  total: number;
  passed: number;
  failed: number;
  results: ModuleTestResult[];
};

export function loadModuleTestCases(moduleDir: string): ModuleTestCase[] {
  const path = join(moduleDir, "test_cases.json");
  const raw = readFileSync(path, "utf-8");
  return JSON.parse(raw) as ModuleTestCase[];
}

function assertCase(output: ModuleOutput, expect: ModuleTestCase["expect"]): string | null {
  if (output.status !== expect.status) {
    return `status: expected ${expect.status}, got ${output.status}`;
  }

  if (output.status !== "ok") {
    if (expect.missing && output.status === "NEED_MORE_INPUT") {
      const missing = output.missing;
      for (const field of expect.missing) {
        if (!missing.includes(field)) {
          return `missing: expected to include ${field}`;
        }
      }
    }
    return null;
  }

  const data = output.data as Record<string, unknown>;

  if (expect.outputType && data.outputType !== expect.outputType) {
    return `outputType: expected ${expect.outputType}, got ${data.outputType}`;
  }

  if (expect.resultId) {
    const result = data.result as { id?: string } | undefined;
    if (result?.id !== expect.resultId) {
      return `resultId: expected ${expect.resultId}, got ${result?.id}`;
    }
  }

  if (expect.domain) {
    const result = data.result as { domain?: string } | undefined;
    const domainValue =
      data.domain ?? result?.domain ?? (output.patch.domain as string | undefined);
    if (domainValue !== expect.domain) {
      return `domain: expected ${expect.domain}, got ${domainValue}`;
    }
  }

  if (expect.isDuplicate !== undefined && data.isDuplicate !== expect.isDuplicate) {
    return `isDuplicate: expected ${expect.isDuplicate}, got ${data.isDuplicate}`;
  }

  if (expect.currentStage && output.patch.currentStage !== expect.currentStage) {
    return `currentStage patch: expected ${expect.currentStage}, got ${output.patch.currentStage}`;
  }

  return null;
}

export function runModuleTests(
  moduleName: string,
  moduleDir: string,
  runner: (input: unknown) => ModuleOutput
): ModuleTestReport {
  const cases = loadModuleTestCases(moduleDir);
  const results: ModuleTestResult[] = [];

  for (const testCase of cases) {
    const output = runner(testCase.input);
    const error = assertCase(output, testCase.expect);
    results.push({
      module: moduleName,
      caseId: testCase.id,
      passed: error === null,
      error: error ?? undefined,
    });
  }

  const passed = results.filter((r) => r.passed).length;

  return {
    module: moduleName,
    total: results.length,
    passed,
    failed: results.length - passed,
    results,
  };
}
