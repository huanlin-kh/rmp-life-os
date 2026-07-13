#!/bin/sh
set -eu

BUILD_DIR="${TMPDIR:-/tmp}/rmp-deep-focus-tests"
mkdir -p "$BUILD_DIR"

xcrun swiftc \
  mylifeos/mylifeos/DeepFocus/Models/DeepFocusRules.swift \
  scripts/test-deep-focus-knowledge-library.swift \
  -o "$BUILD_DIR/deep-focus-knowledge-library-test"

"$BUILD_DIR/deep-focus-knowledge-library-test"
