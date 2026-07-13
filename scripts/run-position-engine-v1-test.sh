#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/position-engine-tests"
mkdir -p "$BUILD_DIR"

SOURCES=(
  "$ROOT/scripts/support/position-engine-test-support.swift"
  "$ROOT/mylifeos/mylifeos/Models/PositionEngineModels.swift"
  "$ROOT/mylifeos/mylifeos/Models/PositionStageMapValidator.swift"
  "$ROOT/mylifeos/mylifeos/Models/PositionEvidenceCollector.swift"
  "$ROOT/mylifeos/mylifeos/Models/PositionStageGenerator.swift"
  "$ROOT/mylifeos/mylifeos/Models/PositionAssessmentEngine.swift"
  "$ROOT/mylifeos/mylifeos/Models/PositionEngine.swift"
  "$ROOT/scripts/position-engine-v1-test-main.swift"
)

swiftc "${SOURCES[@]}" -o "$BUILD_DIR/position-engine-v1-test"
"$BUILD_DIR/position-engine-v1-test"
