#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

source "$ROOT/scripts/result-clarification-test-sources.zsh"

swiftc "${RC_TEST_SOURCES[@]}" "$ROOT/scripts/result-clarification-rmp-test-engine-v1-main.swift" -o "$BUILD_DIR/rmp-test-engine-v1"
"$BUILD_DIR/rmp-test-engine-v1"
