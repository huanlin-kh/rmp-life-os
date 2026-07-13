#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-state-machine"
mkdir -p "$BUILD_DIR"
source "$ROOT/scripts/result-clarification-state-machine-test-sources.zsh"
swiftc "${RC_STATE_MACHINE_SOURCES[@]}" \
  "$ROOT/scripts/result-clarification-session-reducer-test-main.swift" \
  -o "$BUILD_DIR/session-reducer-test"
"$BUILD_DIR/session-reducer-test"
