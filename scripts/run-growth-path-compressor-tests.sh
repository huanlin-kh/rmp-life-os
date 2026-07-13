#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/growth-path-compressor"
mkdir -p "$BUILD_DIR"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/APIConfig.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalDecompositionModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/SummaryGrowthPathModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GrowthPathCompressorAIService.swift" \
  "$ROOT/scripts/test-growth-path-compressor.swift" \
  -o "$BUILD_DIR/growth-path-compressor-tests"

"$BUILD_DIR/growth-path-compressor-tests"
