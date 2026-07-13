#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/goal-path-architecture"
mkdir -p "$BUILD_DIR"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/APIConfig.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalDecompositionModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/SummaryGrowthPathModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/LegacyGoalDecompositionAdapter.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift" \
  "$ROOT/scripts/test-goal-path-architecture.swift" \
  -o "$BUILD_DIR/goal-path-architecture-tests"

"$BUILD_DIR/goal-path-architecture-tests"
