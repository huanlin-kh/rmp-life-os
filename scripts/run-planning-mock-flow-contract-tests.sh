#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BINARY="$(mktemp "${TMPDIR:-/tmp}/planning-mock-flow-contract.XXXXXX")"
trap 'rm -f "$BINARY"' EXIT

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowFixtureValidator.swift" \
  "$ROOT/scripts/test-planning-mock-flow-fixtures.swift" \
  -o "$BINARY"

"$BINARY" \
  "$ROOT/mylifeos/mylifeos/Resources/PlanningMockFlow" \
  "$ROOT/tests/fixtures/planning-mock-flow/invalid"
