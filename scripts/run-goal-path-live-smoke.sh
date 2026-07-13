#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/goal-path-live-smoke"
mkdir -p "$BUILD_DIR"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/APIConfig.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalProfileAnalysisAIService.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathCriticAIService.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathQualityGate.swift" \
  "$ROOT/scripts/goal-path-live-smoke.swift" \
  -o "$BUILD_DIR/goal-path-live-smoke"

"$BUILD_DIR/goal-path-live-smoke"
