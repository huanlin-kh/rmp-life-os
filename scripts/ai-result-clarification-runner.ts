import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";

import {
  type RegressionCase,
  runClarificationRegression,
} from "../lib/result-clarification/state-machine";

const root = process.cwd();
const casesPath = resolve(root, "docs/testing/ai-result-clarification-100-cases.json");
const outputPath = resolve(root, "docs/testing/ai-result-clarification-error-report.json");
const cases = JSON.parse(readFileSync(casesPath, "utf8")) as RegressionCase[];
const report = runClarificationRegression(cases);

mkdirSync(dirname(outputPath), { recursive: true });
writeFileSync(outputPath, `${JSON.stringify(report, null, 2)}\n`);

console.log("AI Result Clarification Regression");
console.log(`Total: ${report.total}`);
console.log(`Passed: ${report.passed}`);
console.log(`Failed: ${report.failed}`);
console.log(`Pass rate: ${(report.passRate * 100).toFixed(2)}%`);
console.log(`Error attribution: ${JSON.stringify(report.attribution)}`);
console.log(`Report: ${outputPath}`);

if (report.passRate < 0.85) {
  process.exitCode = 1;
}
