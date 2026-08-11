#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/action-expedition-semantic-state.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT

xcrun swiftc -parse-as-library \
  "$ROOT/mylifeos/mylifeos/Models/ActionExpeditionSemanticStateStore.swift" \
  "$ROOT/mylifeos/mylifeos/Application/Action/ActionExpeditionSemanticStateAuthority.swift" \
  "$ROOT/scripts/test-action-expedition-semantic-state.swift" \
  -o "$BUILD_DIR/action-expedition-semantic-state-test"

"$BUILD_DIR/action-expedition-semantic-state-test"
