#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="$(mktemp -t focus-round-day-view-rules)"
xcrun swiftc -parse-as-library \
  scripts/test-focus-round-day-view-rules.swift \
  mylifeos/mylifeos/Models/FocusRoundDayViewRules.swift \
  -o "$OUT"
"$OUT"
rm -f "$OUT"
