#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-mock-flow-integration-build.XXXXXX")"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/planning-mock-flow-integration-fs.XXXXXX")"
trap 'rm -rf "$BUILD_DIR" "$TEST_ROOT"' EXIT

swiftc -swift-version 6 -strict-concurrency=complete \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/"*.swift \
  "$ROOT/scripts/test-planning-mock-flow-integration.swift" \
  -o "$BUILD_DIR/planning-mock-flow-integration-tests"

set +e
OUTPUT="$($BUILD_DIR/planning-mock-flow-integration-tests \
  "$TEST_ROOT" \
  "$ROOT/mylifeos/mylifeos/Resources/PlanningMockFlow")"
STATUS=$?
set -e
EXPECTED='{"failures":[],"passed":16}'
if [[ $STATUS -ne 0 || "$OUTPUT" != "$EXPECTED" ]]; then
  echo "$OUTPUT"
  exit 1
fi
echo "$OUTPUT"
