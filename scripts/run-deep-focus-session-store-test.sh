#!/bin/sh
set -eu

BUILD_DIR="${TMPDIR:-/tmp}/rmp-deep-focus-tests"
mkdir -p "$BUILD_DIR"
xcrun swiftc -parse-as-library \
  mylifeos/mylifeos/DeepFocus/Models/DeepFocusSession.swift \
  mylifeos/mylifeos/DeepFocus/Services/DeepFocusSessionStore.swift \
  scripts/test-deep-focus-session-store.swift \
  -o "$BUILD_DIR/deep-focus-session-store-test"
"$BUILD_DIR/deep-focus-session-store-test"
