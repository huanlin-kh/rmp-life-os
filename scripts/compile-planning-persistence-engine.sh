#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-persistence-engine.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT

swiftc \
  -parse-as-library \
  -emit-module \
  -module-name PlanningPersistenceEngine \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/"*.swift \
  -emit-module-path "$BUILD_DIR/PlanningPersistenceEngine.swiftmodule"
