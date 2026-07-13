#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/goal-readiness"
mkdir -p "$BUILD_DIR"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/APIConfig.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalProfileAnalysisAIService.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalClarificationAIService.swift" \
  "$ROOT/scripts/test-goal-readiness.swift" \
  -o "$BUILD_DIR/goal-readiness-tests"

"$BUILD_DIR/goal-readiness-tests"
