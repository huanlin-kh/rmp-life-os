#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/blueprint-v2-1000-regression"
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

CASES="${1:-$ROOT/scripts/result-clarification-1000-cases.json}"
LIMIT="${2:-1000}"

swiftc "${MODELS[@]}" "$ROOT/scripts/blueprint-v2-1000-regression-main.swift" -o "$BUILD_DIR/blueprint-v2-1000-regression"
cd "$ROOT"
"$BUILD_DIR/blueprint-v2-1000-regression" "$CASES" "$LIMIT"
