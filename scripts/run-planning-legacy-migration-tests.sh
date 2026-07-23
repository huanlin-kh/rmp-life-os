#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ACTUAL="$($ROOT/scripts/run-planning-legacy-migration-swiftc.sh)"
printf '%s\n' "$ACTUAL"
python3 - "$ACTUAL" <<'PY'
import json, sys
actual = json.loads(sys.argv[1])
expected = {"casesPassed": 42, "checksPassed": 172, "failures": []}
if actual != expected:
    raise SystemExit(f"unexpected Swift summary: {actual}")
PY
