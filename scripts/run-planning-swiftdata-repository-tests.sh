#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
EXPECTED='{"casesPassed":7,"checksPassed":35,"failures":[]}'
ACTUAL="$($ROOT/scripts/run-planning-swiftdata-repository-swiftc.sh)"
printf '%s\n' "$ACTUAL"
test "$ACTUAL" = "$EXPECTED"
