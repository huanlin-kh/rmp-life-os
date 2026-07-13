#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

source "$ROOT/scripts/result-clarification-test-sources.zsh"

swiftc "${RC_TEST_SOURCES[@]}" \
  "$ROOT/scripts/result-clarification-1000-regression-main.swift" \
  -o "$BUILD_DIR/result-clarification-300-regression"

"$BUILD_DIR/result-clarification-300-regression" \
  "$ROOT" \
  scripts/result-clarification-300-cases.json \
  artifacts/result-clarification-300-regression
