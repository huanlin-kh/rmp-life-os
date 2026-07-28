#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$ROOT/scripts/run-planning-legacy-migration-tests.sh" >/dev/null
"$ROOT/scripts/run-planning-swiftdata-repository-tests.sh" >/dev/null
ACTUAL="$($ROOT/scripts/run-planning-swiftdata-bootstrap-swiftc.sh)"
printf '%s\n' "$ACTUAL"
python3 - "$ACTUAL" <<'PY'
import json, sys
actual = json.loads(sys.argv[1])
expected = {"casesPassed": 19, "checksPassed": 49, "failures": []}
if actual != expected:
    raise SystemExit(f"unexpected Swift summary: {actual}")
PY
