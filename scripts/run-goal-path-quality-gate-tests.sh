#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/goal-path-quality-gate"
mkdir -p "$BUILD_DIR"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/APIConfig.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathCriticAIService.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathQualityGate.swift" \
  "$ROOT/scripts/test-goal-path-quality-gate.swift" \
  -o "$BUILD_DIR/goal-path-quality-gate-tests"

"$BUILD_DIR/goal-path-quality-gate-tests"
