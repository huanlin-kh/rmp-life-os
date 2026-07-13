#!/usr/bin/env bash
# 用正确方式打开 Capacitor iOS（Workspace，含 Pods）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORKSPACE="$ROOT/ios/App/App.xcworkspace"
PODS_XCCONFIG="$ROOT/ios/App/Pods/Target Support Files/Pods-App/Pods-App.debug.xcconfig"

if [[ ! -f "$PODS_XCCONFIG" ]]; then
  echo "→ 未找到 Pods，先执行 pod install…"
  "$ROOT/scripts/ios-pod-install.sh"
fi

if [[ ! -d "$WORKSPACE" ]]; then
  echo "✗ 找不到 $WORKSPACE"
  exit 1
fi

echo "→ 打开 App.xcworkspace（含 Capacitor Pods）"
open "$WORKSPACE"
