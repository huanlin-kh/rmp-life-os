#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

python3 "$ROOT/scripts/generate-result-clarification-rule-engine-cases.py"
python3 "$ROOT/scripts/test-result-clarification-rule-engine-corpus.py"

source "$ROOT/scripts/result-clarification-test-sources.zsh"
SOURCE_FILES=("${RC_TEST_SOURCES[@]}" "$ROOT/scripts/result-clarification-rule-engine-regression-main.swift")

swiftc "${SOURCE_FILES[@]}" -o "$BUILD_DIR/result-clarification-rule-engine-regression"
"$BUILD_DIR/result-clarification-rule-engine-regression" "$ROOT"
