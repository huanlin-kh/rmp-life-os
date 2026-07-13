#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

source "$ROOT/scripts/result-clarification-test-sources.zsh"

SNAPSHOT_DIR="$BUILD_DIR/rmp-extreme-100-sources-$$"
mkdir -p "$SNAPSHOT_DIR"

SNAPSHOT_SOURCES=()
for source in "${RC_TEST_SOURCES[@]}"; do
  target="$SNAPSHOT_DIR/$(basename "$source")"
  cp "$source" "$target"
  SNAPSHOT_SOURCES+=("$target")
done

TEST_MAIN="$SNAPSHOT_DIR/result-clarification-rmp-extreme-100-main.swift"
cp "$ROOT/scripts/result-clarification-rmp-extreme-100-main.swift" "$TEST_MAIN"

swiftc "${SNAPSHOT_SOURCES[@]}" "$TEST_MAIN" -o "$BUILD_DIR/rmp-extreme-100-test"
"$BUILD_DIR/rmp-extreme-100-test"
