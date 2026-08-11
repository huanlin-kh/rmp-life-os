#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEST_BINARY="$(mktemp -t problem-solver-action-home-state)"
trap 'rm -f "$TEST_BINARY"' EXIT

cd "$PROJECT_ROOT"
xcrun swiftc \
  mylifeos/mylifeos/Models/ProblemSolverActionHomeState.swift \
  mylifeos/mylifeos/Models/ProblemArchiveWorkspace.swift \
  mylifeos/mylifeos/Models/InsightInitialEntry.swift \
  scripts/test-problem-solver-action-home-state.swift \
  -o "$TEST_BINARY"
"$TEST_BINARY"
