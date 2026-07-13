#!/bin/sh
set -eu

BUILD_DIR="${TMPDIR:-/tmp}/rmp-deep-focus-tests"
mkdir -p "$BUILD_DIR"
xcrun swiftc -parse-as-library scripts/test-deep-focus-flow-integration.swift \
  -o "$BUILD_DIR/deep-focus-flow-integration-test"
"$BUILD_DIR/deep-focus-flow-integration-test"
