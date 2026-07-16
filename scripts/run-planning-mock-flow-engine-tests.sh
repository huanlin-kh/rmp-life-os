#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-mock-flow-engine-tests.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift" \
  "$ROOT/scripts/test-planning-mock-flow-engine.swift" \
  -o "$BUILD_DIR/planning-mock-flow-engine-tests"

set +e
OUTPUT="$($BUILD_DIR/planning-mock-flow-engine-tests \
  "$ROOT/tests/fixtures/planning-mock-flow-engine/valid/transitions.json" \
  "$ROOT/tests/fixtures/planning-mock-flow-engine/invalid/transitions.json")"
STATUS=$?
set -e

EXPECTED='{"failures":[],"passed":30}'
if [[ $STATUS -ne 0 || "$OUTPUT" != "$EXPECTED" ]]; then
  echo "$OUTPUT"
  exit 1
fi
echo "$OUTPUT"
