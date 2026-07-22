#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
EXPECTED='{"casesPassed":16,"checksPassed":102,"failures":[]}'
ACTUAL="$($ROOT/scripts/run-planning-swiftdata-history-swiftc.sh)"
printf '%s\n' "$ACTUAL"
test "$ACTUAL" = "$EXPECTED"
