#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BINARY="${TMPDIR:-/tmp}/planning-contract-fixtures"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift" \
  "$ROOT/scripts/test-planning-contract-fixtures.swift" \
  -o "$BINARY"

"$BINARY" "$ROOT/tests/fixtures/planning"
