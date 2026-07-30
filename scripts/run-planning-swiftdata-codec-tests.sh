#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUTPUT="$("$ROOT/scripts/run-planning-swiftdata-codec-swiftc.sh")"
EXPECTED='{"checksPassed":25,"failures":[],"mappedKinds":13}'
[[ "$OUTPUT" == "$EXPECTED" ]] || { echo "$OUTPUT" >&2; exit 1; }
echo "$OUTPUT"
