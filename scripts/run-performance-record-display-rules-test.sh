#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="$(mktemp -t performance-record-display-rules)"
trap 'rm -f "$OUT"' EXIT
xcrun swiftc -parse-as-library \
  scripts/test-performance-record-display-rules.swift \
  mylifeos/mylifeos/Models/ActionWinRateRules.swift \
  mylifeos/mylifeos/Models/CommittedActionStore.swift \
  mylifeos/mylifeos/Models/FocusRoundStatsRules.swift \
  mylifeos/mylifeos/Models/GrowthWinRateSummary.swift \
  mylifeos/mylifeos/Models/TodayActionRecommendationRules.swift \
  mylifeos/mylifeos/Models/PerformanceRecordDisplayModel.swift \
  -o "$OUT"
"$OUT"
