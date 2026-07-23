#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-swiftdata-insight-goal-entry.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT INT TERM
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

xcrun --sdk macosx swiftc \
  -parse-as-library \
  -swift-version 5 \
  -warnings-as-errors \
  -default-isolation MainActor \
  -enable-upcoming-feature DisableOutwardActorInference \
  -enable-upcoming-feature InferSendableFromCaptures \
  -enable-upcoming-feature GlobalActorIsolatedTypesUsability \
  -enable-upcoming-feature MemberImportVisibility \
  -enable-upcoming-feature InferIsolatedConformances \
  -enable-upcoming-feature NonisolatedNonsendingByDefault \
  -sdk "$SDK_PATH" \
  "$ROOT/scripts/test-planning-swiftdata-insight-goal-entry.swift" \
  "$ROOT/mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift" \
  -o "$BUILD_DIR/planning-swiftdata-insight-goal-entry-tests"

"$BUILD_DIR/planning-swiftdata-insight-goal-entry-tests"
