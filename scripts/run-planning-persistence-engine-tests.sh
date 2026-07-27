#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-persistence-engine-tests.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/"*.swift \
  "$ROOT/scripts/test-planning-persistence-engine.swift" \
  -o "$BUILD_DIR/planning-persistence-engine-tests"

set +e
OUTPUT="$("$BUILD_DIR/planning-persistence-engine-tests")"
STATUS=$?
set -e
EXPECTED='{"failures":[],"passed":14}'
if [[ $STATUS -ne 0 || "$OUTPUT" != "$EXPECTED" ]]; then
  echo "$OUTPUT"
  exit 1
fi
echo "$OUTPUT"
