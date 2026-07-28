#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-swiftdata-store-guard.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT INT TERM
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

xcrun --sdk macosx swiftc \
  -parse-as-library \
  -swift-version 5 \
  -warnings-as-errors \
  -D PLANNING_SWIFTDATA_STORE_GUARD_TESTING \
  -default-isolation MainActor \
  -enable-upcoming-feature DisableOutwardActorInference \
  -enable-upcoming-feature InferSendableFromCaptures \
  -enable-upcoming-feature GlobalActorIsolatedTypesUsability \
  -enable-upcoming-feature MemberImportVisibility \
  -enable-upcoming-feature InferIsolatedConformances \
  -enable-upcoming-feature NonisolatedNonsendingByDefault \
  -sdk "$SDK_PATH" \
  "$ROOT/mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift" \
  "$ROOT/scripts/test-planning-swiftdata-store-guard.swift" \
  -o "$BUILD_DIR/planning-swiftdata-store-guard-tests"

"$BUILD_DIR/planning-swiftdata-store-guard-tests"
