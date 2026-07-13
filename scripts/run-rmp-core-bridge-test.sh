#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/rmp-core-tests"
mkdir -p "$BUILD_DIR" "$ROOT/artifacts/rmp-core-bridge-20"

MODELS="$ROOT/mylifeos/mylifeos/Models"

swiftc \
  "$MODELS/APIConfig.swift" \
  "$MODELS/EvidenceBlueprintModels.swift" \
  "$MODELS/EvidenceBlueprintValidator.swift" \
  "$MODELS/BlueprintPlanAIService.swift" \
  "$MODELS/BlueprintPlanLocalBuilder.swift" \
  "$MODELS/TerritoryPlanningPathPersonalizer.swift" \
  "$MODELS/EvidenceBlueprintEngine.swift" \
  "$MODELS/ResultClarificationResultLibraryV1.swift" \
  "$MODELS/ResultClarificationResultSystemV2.swift" \
  "$MODELS/RMPCore/RMPStateModels.swift" \
  "$MODELS/RMPCore/RMPCoreVerificationGoal.swift" \
  "$MODELS/RMPCore/RMPCorePositionEngine.swift" \
  "$MODELS/RMPCore/RMPCoreBlueprintBuilder.swift" \
  "$MODELS/RMPCore/RMPCoreActionEngine.swift" \
  "$MODELS/RMPCore/RMPCorePipeline.swift" \
  "$ROOT/scripts/rmp-core-bridge-test-main.swift" \
  -o "$BUILD_DIR/rmp-core-bridge-test"

"$BUILD_DIR/rmp-core-bridge-test" | tee "$ROOT/artifacts/rmp-core-bridge-20/latest-summary.json"
