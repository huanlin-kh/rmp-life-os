#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BINARY="$(mktemp "${TMPDIR:-/tmp}/planning-persistence-contract-fixtures.XXXXXX")"
trap 'rm -f "$BINARY"' EXIT

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceKnowledge.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceContract.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceStructureValidator.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceFixtureValidator.swift" \
  "$ROOT/scripts/test-planning-persistence-contract-fixtures.swift" \
  -o "$BINARY"

OUTPUT="$($BINARY "$ROOT/tests/fixtures/planning-persistence")"
EXPECTED='{"failures":[],"invalidRejected":10,"validPassed":5}'
if [[ "$OUTPUT" != "$EXPECTED" ]]; then
  echo "$OUTPUT"
  exit 1
fi
echo "$OUTPUT"
