#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"

python3 "$ROOT/scripts/generate-result-clarification-redteam-cases.py"
python3 "$ROOT/scripts/test-result-clarification-redteam-corpus.py"

SOURCE_FILES=(
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationCaseLibrary.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSemanticEngine.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSemanticAnchor.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationClassifier.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalStructure.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalLadder.swift" \
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationNextStepMap.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationRuleEngine.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationStateMachine.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationDomainTree.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationConvergence.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationFallback.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGlobalRules.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationFollowUpStrategyEngine.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationRefinement.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationCoreEngine.swift"
  "$ROOT/scripts/result-clarification-redteam-regression-main.swift"
)

swiftc "${SOURCE_FILES[@]}" -o "$BUILD_DIR/result-clarification-redteam-regression"
"$BUILD_DIR/result-clarification-redteam-regression" "$ROOT"
