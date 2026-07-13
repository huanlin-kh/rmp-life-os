#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
CASES_REL="scripts/result-clarification-random-reality-1000-cases.json"
REPORT_REL="artifacts/result-clarification-random-reality-1000-regression"
REPORT_DIR="$ROOT/$REPORT_REL"

mkdir -p "$BUILD_DIR" "$REPORT_DIR"

python3 "$ROOT/scripts/generate-result-clarification-random-reality-1000-cases.py"
python3 "$ROOT/scripts/test-result-clarification-random-reality-1000-corpus.py"

source "$ROOT/scripts/result-clarification-test-sources.zsh"

COMPILE_EXIT=1
for attempt in 1 2 3; do
  set +e
  swiftc "${RC_TEST_SOURCES[@]}" \
    "$ROOT/scripts/result-clarification-1000-regression-main.swift" \
    -o "$BUILD_DIR/result-clarification-random-reality-1000-regression"
  COMPILE_EXIT=$?
  set -e
  if [[ "$COMPILE_EXIT" -eq 0 ]]; then
    break
  fi
  echo "swiftc failed on attempt $attempt; retrying after timestamp settle..." >&2
  sleep 1
done

if [[ "$COMPILE_EXIT" -ne 0 ]]; then
  exit "$COMPILE_EXIT"
fi

set +e
"$BUILD_DIR/result-clarification-random-reality-1000-regression" \
  "$ROOT" \
  "$CASES_REL" \
  "$REPORT_REL"
REGRESSION_EXIT=$?
set -e

python3 "$ROOT/scripts/summarize-result-clarification-attribution.py" \
  "$ROOT/$CASES_REL" \
  "$REPORT_DIR/latest-details.json" \
  "$REPORT_DIR"

exit "$REGRESSION_EXIT"
