/**
 * CLI · 20 标准结果 pipeline 回归
 * node scripts/run-rmp-core-pipeline.mjs
 */

import { mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { STANDARD_RESULTS } from "../rmp-core/result-clarification/result-library.ts";
import { runStandardPipeline } from "../rmp-core/orchestrator/pipeline.ts";

const root = join(import.meta.dirname, "..");
const failures = [];

for (const result of STANDARD_RESULTS) {
  const { state, turns } = runStandardPipeline(result.text, result.id);
  const expectedTurns = [
    "result-clarification",
    "verification-goal",
    "position-engine",
    "blueprint-engine",
    "action-engine",
  ];
  if (JSON.stringify(turns) !== JSON.stringify(expectedTurns)) {
    failures.push({ id: result.id, text: result.text, error: `turns: ${turns.join("→")}` });
    continue;
  }
  if (state.result !== result.text) {
    failures.push({ id: result.id, text: result.text, error: `result mismatch` });
    continue;
  }
  if (!state.verificationGoal || !state.blueprint?.firstFlag || !state.action?.title) {
    failures.push({ id: result.id, text: result.text, error: "missing downstream fields" });
  }
}

const report = {
  total: STANDARD_RESULTS.length,
  passed: STANDARD_RESULTS.length - failures.length,
  failed: failures.length,
  failures,
};

mkdirSync(join(root, "artifacts/rmp-core-pipeline-20"), { recursive: true });
const outPath = join(root, "artifacts/rmp-core-pipeline-20/latest-summary.json");
writeFileSync(outPath, JSON.stringify(report, null, 2) + "\n");

console.log(JSON.stringify(report, null, 2));

if (failures.length > 0) {
  process.exit(1);
}
