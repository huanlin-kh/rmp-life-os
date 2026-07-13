#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

python3 "$ROOT/scripts/merge-result-clarification-1000-cases.py"

# Export firstOptions from local engine (first turn only)
swiftc \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationCaseLibrary.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalStructure.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalLadder.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationClassifier.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationRefinement.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift" \
  "$ROOT/scripts/export-result-clarification-first-options.swift" \
  -o "$BUILD_DIR/export-first-options"

"$BUILD_DIR/export-first-options" "$ROOT"

# Export engine second-turn candidates as optional seed (post-processed by Python generator)
swiftc \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationCaseLibrary.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalStructure.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalLadder.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationNextStepMap.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationClassifier.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationRefinement.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift" \
  "$ROOT/scripts/export-result-clarification-next-step-map.swift" \
  -o "$BUILD_DIR/export-next-step-map"

"$BUILD_DIR/export-next-step-map" "$ROOT"
python3 "$ROOT/scripts/generate-result-clarification-next-step-map.py"
