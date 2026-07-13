#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

source "$ROOT/scripts/result-clarification-test-sources.zsh"

swiftc "${RC_TEST_SOURCES[@]}" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationConstitution.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift" \
  "$ROOT/scripts/result-clarification-structure-detector-v2-test-main.swift" \
  -o "$BUILD_DIR/structure-detector-v2-test"
"$BUILD_DIR/structure-detector-v2-test"
