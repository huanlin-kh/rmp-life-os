#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
REPORT="$ROOT/artifacts/result-clarification-content-audit/latest-report.json"
FIRST="$BUILD_DIR/content-audit-first.json"
mkdir -p "$BUILD_DIR"

source "$ROOT/scripts/result-clarification-test-sources.zsh"

swiftc "${RC_TEST_SOURCES[@]}" \
  "$ROOT/scripts/result-clarification-content-audit-main.swift" \
  -o "$BUILD_DIR/content-audit"

"$BUILD_DIR/content-audit"
cp "$REPORT" "$FIRST"
"$BUILD_DIR/content-audit"
cmp "$FIRST" "$REPORT"
