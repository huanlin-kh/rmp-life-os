#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

swiftc -typecheck \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift"
