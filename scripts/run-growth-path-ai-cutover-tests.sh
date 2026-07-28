#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/growth-path-ai-cutover-build.XXXXXX")"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/growth-path-ai-cutover-fs.XXXXXX")"
trap 'rm -rf "$BUILD_DIR" "$TEST_ROOT"' EXIT

swiftc -swift-version 6 -strict-concurrency=complete \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/"*.swift \
  "$ROOT/scripts/test-growth-path-ai-cutover.swift" \
  -o "$BUILD_DIR/growth-path-ai-cutover-tests"

"$BUILD_DIR/growth-path-ai-cutover-tests" \
  "$TEST_ROOT" \
  "$ROOT/mylifeos/mylifeos/Resources/PlanningMockFlow"
