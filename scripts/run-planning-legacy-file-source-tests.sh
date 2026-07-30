#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyFileSource.swift"
EXPECTED='{"casesPassed":15,"checksPassed":28,"failures":[]}'

if rg -n 'FileManager|commitDirectory|aggregateHash|commitHash|eventDeltaHash|\.save\s*\(|\.recover\s*\(' "$SOURCE"; then
  echo "Legacy File source must use only the injected repository list/load boundary" >&2
  exit 1
fi

ACTUAL="$($ROOT/scripts/run-planning-legacy-file-source-swiftc.sh)"
printf '%s\n' "$ACTUAL"
test "$ACTUAL" = "$EXPECTED"
