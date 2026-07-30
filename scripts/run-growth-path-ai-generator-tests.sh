#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/growth-path-ai-generator-build.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT

swiftc -swift-version 6 -strict-concurrency=complete \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift" \
  "$ROOT/scripts/test-growth-path-ai-generator.swift" \
  -o "$BUILD_DIR/growth-path-ai-generator-tests"

OUTPUT="$(GROWTH_PATH_AI_CANDIDATE_FIXTURE="$ROOT/tests/fixtures/planning/valid/ai-candidates.json" "$BUILD_DIR/growth-path-ai-generator-tests")"
EXPECTED='{"failures":[],"passed":14}'
if [[ "$OUTPUT" != "$EXPECTED" ]]; then
  echo "$OUTPUT"
  exit 1
fi
echo "$OUTPUT"
