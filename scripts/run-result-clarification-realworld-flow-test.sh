#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

source "$ROOT/scripts/result-clarification-test-sources.zsh"

swiftc \
  "${RC_TEST_SOURCES[@]}" \
  "$ROOT/scripts/result-clarification-realworld-flow-main.swift" \
  -o "$BUILD_DIR/realworld-flow-test"

"$BUILD_DIR/realworld-flow-test"
