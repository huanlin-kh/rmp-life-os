#!/usr/bin/env bash
# 生成 ios/App/Pods（修复 Pods-App.debug.xcconfig 缺失）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
if [[ -f /etc/ssl/cert.pem ]]; then
  export SSL_CERT_FILE=/etc/ssl/cert.pem
elif [[ -f /opt/homebrew/etc/openssl@3/cert.pem ]]; then
  export SSL_CERT_FILE=/opt/homebrew/etc/openssl@3/cert.pem
fi

cd "$ROOT/ios/App"
pod install
echo ""
echo "✓ 请用 Xcode 打开 Workspace（不要单独开 .xcodeproj）："
echo "  $ROOT/ios/App/App.xcworkspace"
echo "  或运行: ./scripts/open-ios-xcode.sh"
