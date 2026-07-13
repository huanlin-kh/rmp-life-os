#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

source "$ROOT/scripts/result-clarification-test-sources.zsh"

SNAPSHOT_DIR="$BUILD_DIR/multipath-sources-$$"
rm -rf "$SNAPSHOT_DIR"
mkdir -p "$SNAPSHOT_DIR"

SNAPSHOT_SOURCES=()
for source in "${RC_TEST_SOURCES[@]}"; do
  target="$SNAPSHOT_DIR/$(basename "$source")"
  cp "$source" "$target"
  SNAPSHOT_SOURCES+=("$target")
done
MAIN_SOURCE="$SNAPSHOT_DIR/result-clarification-1000-multipath-regression-main.swift"
cp "$ROOT/scripts/result-clarification-1000-multipath-regression-main.swift" "$MAIN_SOURCE"

swiftc "${SNAPSHOT_SOURCES[@]}" \
  "$MAIN_SOURCE" \
  -o "$BUILD_DIR/result-clarification-1000-multipath-regression"

"$BUILD_DIR/result-clarification-1000-multipath-regression" "$ROOT"
