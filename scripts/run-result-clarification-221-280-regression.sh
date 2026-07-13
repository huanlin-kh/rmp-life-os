#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationCaseLibrary.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationClassifier.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationRefinement.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift" \
  "$ROOT/scripts/result-clarification-221-280-regression-main.swift" \
  -o "$BUILD_DIR/result-clarification-221-280-regression"

"$BUILD_DIR/result-clarification-221-280-regression" "$ROOT"
