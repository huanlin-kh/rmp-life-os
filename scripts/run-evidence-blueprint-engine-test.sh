#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/evidence-blueprint-tests"
mkdir -p "$BUILD_DIR"

MODELS=(
  "$ROOT/mylifeos/mylifeos/Models/APIConfig.swift"
  "$ROOT/mylifeos/mylifeos/Models/BlueprintPlanAIService.swift"
  "$ROOT/mylifeos/mylifeos/Models/EvidenceBlueprintModels.swift"
  "$ROOT/mylifeos/mylifeos/Models/EvidenceBlueprintValidator.swift"
  "$ROOT/mylifeos/mylifeos/Models/EvidenceBlueprintEngine.swift"
  "$ROOT/mylifeos/mylifeos/Models/BlueprintPlanLocalBuilder.swift"
  "$ROOT/mylifeos/mylifeos/Models/TerritoryPlanningPathPersonalizer.swift"
)

swiftc "${MODELS[@]}" "$ROOT/scripts/test-evidence-blueprint-engine-main.swift" -o "$BUILD_DIR/evidence-blueprint-test"
"$BUILD_DIR/evidence-blueprint-test"
