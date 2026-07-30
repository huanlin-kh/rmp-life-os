#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUTPUT="$("$ROOT/scripts/run-planning-swiftdata-record-swiftc.sh")"
EXPECTED='{"checksPassed":16,"failures":[],"recordKinds":13}'
if [[ "$OUTPUT" != "$EXPECTED" ]]; then
  echo "$OUTPUT" >&2
  exit 1
fi
echo "$OUTPUT"
