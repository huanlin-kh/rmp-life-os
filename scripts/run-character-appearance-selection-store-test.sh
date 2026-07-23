#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

TEST_BINARY="$(mktemp -t character-appearance-selection-store.XXXXXX)"
trap 'rm -f "$TEST_BINARY"' EXIT

xcrun swiftc -parse-as-library \
  scripts/test-character-appearance-selection-store.swift \
  mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift \
  mylifeos/mylifeos/Views/CharacterWardrobeRig.swift \
  mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift \
  -o "$TEST_BINARY"
"$TEST_BINARY"
