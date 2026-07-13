#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/goal-decomposition-contract"
mkdir -p "$BUILD_DIR"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/APIConfig.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalDecompositionModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalDecomposerAIService.swift" \
  "$ROOT/scripts/test-goal-decomposition-contract.swift" \
  -o "$BUILD_DIR/goal-decomposition-contract-test"

"$BUILD_DIR/goal-decomposition-contract-test"
