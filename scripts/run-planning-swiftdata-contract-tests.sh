#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUTPUT="$("$ROOT/scripts/run-planning-swiftdata-swiftc.sh" "$ROOT/tests/fixtures/planning-swiftdata")"
EXPECTED='{"criticalPassed":21,"failures":[],"invalidRejected":3,"validPassed":4}'
if [[ "$OUTPUT" != "$EXPECTED" ]]; then
  echo "$OUTPUT" >&2
  exit 1
fi
echo "$OUTPUT"
