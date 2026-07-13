#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/goal-path-golden-dataset"
mkdir -p "$BUILD_DIR"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift" \
  "$ROOT/scripts/test-goal-path-golden-dataset.swift" \
  -o "$BUILD_DIR/goal-path-golden-dataset-tests"

"$BUILD_DIR/goal-path-golden-dataset-tests" "$ROOT/scripts/goal-path-golden-dataset.json"
