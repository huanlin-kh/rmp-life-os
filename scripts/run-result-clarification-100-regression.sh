#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
SNAPSHOT_DIR="$BUILD_DIR/result-clarification-100-sources"
mkdir -p "$BUILD_DIR"

source "$ROOT/scripts/result-clarification-test-sources.zsh"

rm -rf "$SNAPSHOT_DIR"
mkdir -p "$SNAPSHOT_DIR"
for src in "${RC_TEST_SOURCES[@]}" "$ROOT/scripts/result-clarification-100-regression-main.swift"; do
  cp "$src" "$SNAPSHOT_DIR/$(basename "$src")"
done

swiftc "$SNAPSHOT_DIR"/*.swift \
  -o "$BUILD_DIR/result-clarification-100-regression"

"$BUILD_DIR/result-clarification-100-regression" "$ROOT"
