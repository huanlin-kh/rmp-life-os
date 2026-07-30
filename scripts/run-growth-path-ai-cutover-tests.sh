#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/growth-path-ai-cutover-build.XXXXXX")"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/growth-path-ai-cutover-fs.XXXXXX")"
MOCK_SERVER_PID=""
cleanup() {
  if [[ -n "$MOCK_SERVER_PID" ]]; then
    kill "$MOCK_SERVER_PID" 2>/dev/null || true
    wait "$MOCK_SERVER_PID" 2>/dev/null || true
  fi
  rm -rf "$BUILD_DIR" "$TEST_ROOT"
}
trap cleanup EXIT

swiftc -swift-version 6 -strict-concurrency=complete \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/APIConfig.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift" \
  "$ROOT/scripts/test-growth-path-ai-cutover.swift" \
  -o "$BUILD_DIR/growth-path-ai-cutover-tests"

MOCK_PORT_FILE="$BUILD_DIR/mock-port"
REQUEST_COUNT_FILE="$BUILD_DIR/mock-request-count"
node -e '
const fs = require("node:fs");
const http = require("node:http");
let requestCount = 0;
fs.writeFileSync(process.argv[2], "0");
const content = JSON.stringify({
  goalUnderstanding: { originalGoal: "上架 RMP Life OS", normalizedGoal: "在 180 天内完成 RMP Life OS 并通过 App Store 上架", successDefinition: "RMP Life OS 可从 App Store 下载并完成规划主链", deadline: "2027-01-11" },
  pathArchitecture: { pathType: "iterative", reason: "产品交付需要实现、验证和反馈闭环", confidence: 0.94 },
  stages: [
    { id: "stage-1", title: "产品范围锁定", summary: "锁定主链和验收边界", stateBefore: "需求分散", stateAfter: "主链规格可执行", goalContribution: "避免范围漂移", entryEvidence: [{ id: "entry-1", text: "已有产品方向" }], completionEvidence: [{ id: "completion-1", text: "规格和验收测试已确认" }], coveredSuccessEvidence: [], dependsOn: [], canRunInParallelWith: [] },
    { id: "stage-2", title: "核心开发", summary: "完成规划主链的本地闭环", stateBefore: "协议已建立", stateAfter: "核心流程已经跑通", goalContribution: "形成可测试产品", entryEvidence: [{ id: "entry-2", text: "数据协议已冻结" }], completionEvidence: [{ id: "completion-2", text: "完整主链可重复运行" }], coveredSuccessEvidence: [], dependsOn: ["stage-1"], canRunInParallelWith: [] },
    { id: "stage-3", title: "上架验证", summary: "完成 Beta 验证与商店审核", stateBefore: "核心闭环可运行", stateAfter: "App Store 可下载", goalContribution: "达成上架目标", entryEvidence: [{ id: "entry-3", text: "关键质量门通过" }], completionEvidence: [{ id: "completion-3", text: "审核通过并可下载" }], coveredSuccessEvidence: [], dependsOn: ["stage-2"], canRunInParallelWith: [] }
  ],
  tracks: [],
  loopRules: { enabled: true, loopStartStageId: "stage-1", feedbackStageId: "stage-3", replanCondition: "Beta 反馈未满足上架验收标准" },
  summaryPath: [
    { id: "summary-1", title: "锁定范围", summary: "确认产品与验收边界", sourceStageIds: ["stage-1"], evidenceIds: ["completion-1"] },
    { id: "summary-2", title: "核心开发", summary: "交付本地规划主链", sourceStageIds: ["stage-2"], evidenceIds: ["completion-2"] },
    { id: "summary-3", title: "上架验证", summary: "通过验证和审核", sourceStageIds: ["stage-3"], evidenceIds: ["completion-3"] }
  ],
  positioningSeeds: [{ stageId: "stage-1", questionIntent: "确认当前产品范围证据", evidenceDimensions: ["验收边界"] }],
  warnings: []
});
const body = JSON.stringify({ choices: [{ message: { content } }] });
const server = http.createServer((request, response) => {
  if (request.method !== "POST" || request.url !== "/v1/chat/completions") { response.writeHead(404); response.end(); return; }
  requestCount += 1;
  fs.writeFileSync(process.argv[2], String(requestCount));
  response.writeHead(200, { "content-type": "application/json", "x-request-id": "provider-e2e-1" });
  response.end(body);
});
server.listen(0, "127.0.0.1", () => fs.writeFileSync(process.argv[1], String(server.address().port)));
' "$MOCK_PORT_FILE" "$REQUEST_COUNT_FILE" &
MOCK_SERVER_PID=$!
for _ in {1..100}; do
  [[ -s "$MOCK_PORT_FILE" ]] && break
  sleep 0.05
done
[[ -s "$MOCK_PORT_FILE" ]]
MOCK_PORT="$(<"$MOCK_PORT_FILE")"

OPENAI_BASE_URL="http://127.0.0.1:$MOCK_PORT" \
NANPOWAN_API_KEY="local-cutover-test-key" \
OPENAI_GROWTH_PATH_MODEL="local-cutover-model" \
"$BUILD_DIR/growth-path-ai-cutover-tests" \
  "$TEST_ROOT" \
  "$ROOT/mylifeos/mylifeos/Resources/PlanningMockFlow" \
  "$REQUEST_COUNT_FILE"
