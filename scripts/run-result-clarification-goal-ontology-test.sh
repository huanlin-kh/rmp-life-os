#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

SOURCE_FILES=(
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalSchema.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalOntology.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGapDetector.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalUnderstandingEngine.swift"
  "$ROOT/scripts/result-clarification-goal-ontology-main.swift"
)

swiftc "${SOURCE_FILES[@]}" -o "$BUILD_DIR/test-result-clarification-goal-ontology"
"$BUILD_DIR/test-result-clarification-goal-ontology"
