#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MODELS_DIR="$ROOT_DIR/mylifeos/mylifeos/Models"

run_swift_main() {
  local name="$1"
  local script="$2"
  shift 2
  local tmpdir
  tmpdir="$(mktemp -d "/tmp/${name}.XXXXXX")"
  cp "$ROOT_DIR/$script" "$tmpdir/main.swift"
  swiftc "$@" "$tmpdir/main.swift" -o "$tmpdir/test"
  "$tmpdir/test"
}

run_swift_main \
  task-complexity-knowledge \
  scripts/test-task-complexity-knowledge-library.swift \
  "$MODELS_DIR/TaskComplexityKnowledgeLibrary.swift"

run_swift_main \
  task-complexity-contract \
  scripts/test-task-complexity-contract.swift \
  "$MODELS_DIR/TaskComplexityKnowledgeLibrary.swift" \
  "$MODELS_DIR/TaskComplexityContract.swift"

run_swift_main \
  task-complexity-engine \
  scripts/test-task-complexity-engine.swift \
  "$MODELS_DIR/TaskComplexityKnowledgeLibrary.swift" \
  "$MODELS_DIR/TaskComplexityContract.swift" \
  "$MODELS_DIR/TaskComplexityEngine.swift"

run_swift_main \
  task-complexity-integration \
  scripts/test-task-complexity-integration.swift \
  "$MODELS_DIR/TaskComplexityKnowledgeLibrary.swift" \
  "$MODELS_DIR/TaskComplexityContract.swift" \
  "$MODELS_DIR/TaskComplexityEngine.swift"

swift "$ROOT_DIR/scripts/test-task-complexity-architecture.swift"

echo "PASS task complexity test suite"
