#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PBX="$ROOT/mylifeos/mylifeos.xcodeproj/project.pbxproj"
SCHEME="$ROOT/mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeos Personal.xcscheme"

grep -q 'mylifeosPersonal' "$PBX"
grep -q 'PRODUCT_BUNDLE_IDENTIFIER = com.hl.mylifeos.personal;' "$PBX"
grep -q 'SWIFT_ACTIVE_COMPILATION_CONDITIONS = "PERSONAL_TEAM \$(inherited)";' "$PBX"
test -f "$SCHEME"
grep -q 'BlueprintName = "mylifeosPersonal"' "$SCHEME"
if grep -q 'DeepFocusMonitor' "$SCHEME"; then
  echo 'FAIL: Personal scheme must not reference DeepFocusMonitor' >&2
  exit 1
fi

echo 'PASS Personal Team Xcode configuration'
