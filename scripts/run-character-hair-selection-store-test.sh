#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="$(mktemp -t character-hair-selection-store.XXXXXX)"
trap 'rm -f "$OUT"' EXIT

xcrun swiftc -parse-as-library \
  scripts/test-character-hair-selection-store.swift \
  mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift \
  -o "$OUT"
"$OUT"
